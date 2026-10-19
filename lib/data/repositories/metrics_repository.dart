import 'dart:math' as math;

import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/services/heart_rate_quality.dart';
import 'package:ring_companion/domain/services/robust_stats.dart';

/// Rolls raw samples up into one [DailyMetrics] per day.
///
/// Physiological metrics are read from the *night* window rather than the
/// calendar day — resting heart rate, HRV and skin temperature are only
/// comparable when measured during sleep. Activity is read from the calendar
/// day, because that is what a step goal means.
class MetricsRepository {
  const MetricsRepository(this._database);

  final AppDatabase _database;

  /// A bucket averaging fewer steps a minute than this is fidgeting, not
  /// movement.
  static const _activeStepsPerMinute = 10;

  /// The cadence at which walking becomes moderate effort, about 3 METs
  /// (CADENCE-Adults, Tudor-Locke et al. 2019).
  static const _moderateCadence = 100;

  /// Hours of the day a person is expected to be up and about.
  static const _wakingStartHour = 8;
  static const _wakingEndHour = 22;

  /// How far before bed the waking heart rate is read from, for the dip.
  static const _wakingWindow = Duration(hours: 12);

  /// An hour whose oxygen floor sits this many points under the night's own
  /// typical level counts as a dip. Three is the clinical desaturation mark,
  /// but that is for a fingertip oximeter sampling every second; an hourly
  /// minimum from a ring is noisier, and one point of headroom keeps a loose
  /// fit from reading as a breathing problem.
  static const _spO2DipPoints = 4;

  /// Below this many readings a night's spread or dip count is two numbers
  /// pretending to be a shape.
  static const _minimumNightReadings = 3;

  Future<DailyMetrics> metricsFor(DateTime date) async {
    final day = startOfDay(date);
    final nextDay = endOfDay(day);

    final session = await _database.sleepSessionForNight(day);

    // Without a recorded session, fall back to the conventional overnight
    // window so a night of heart-rate data is not simply discarded.
    final nightStart = session?.start ?? day.subtract(const Duration(hours: 2));
    final nightEnd = session?.end ?? day.add(const Duration(hours: 8));

    // Cleaned once, here, so the chart, the day average and anything mirrored
    // into Apple Health all see the same readings. A rejected sample leaves a
    // gap rather than an interpolated line: a gap is what actually happened.
    final dayHeartRate = HeartRateQuality.clean(
      await _database.heartRateBetween(day, nextDay),
    );
    final nightHeartRate = await _database.heartRateBetween(
      nightStart,
      nightEnd,
    );
    final nightHrv = await _database.hrvBetween(nightStart, nightEnd);
    final nightSpO2 = await _database.spO2Between(nightStart, nightEnd);
    final nightTemperature = await _database.temperatureBetween(
      nightStart,
      nightEnd,
    );
    final dayStress = await _database.stressBetween(day, nextDay);
    final intervals = await _database.activityBetween(day, nextDay);

    // Only against a recorded session: the dip is the difference between
    // asleep and awake, and the fallback window is a guess at where that
    // line falls.
    final beforeBed = session == null
        ? const <HeartRateSample>[]
        : await _database.heartRateBetween(
            session.start.subtract(_wakingWindow),
            session.start,
          );

    final steps = intervals.fold<int>(0, (sum, i) => sum + i.steps);
    // Summed in the ring's units and converted once, so no bucket loses its
    // fraction of a kilocalorie to rounding 96 times a day.
    final calories = intervals
        .fold<double>(0, (sum, i) => sum + i.kilocalories)
        .round();
    final distance = intervals.fold<int>(0, (sum, i) => sum + i.distanceMeters);

    return DailyMetrics(
      date: day,
      sleep: session,
      restingHeartRate: restingHeartRateFrom(nightHeartRate),
      nightHeartRateSamples: nightHeartRate
          .where((s) => s.source == HeartRateSource.log)
          .length,
      averageHeartRate: _mean(dayHeartRate.map((s) => s.bpm.toDouble())),
      averageHrv: _mean(nightHrv.map((s) => s.milliseconds.toDouble())),
      averageStress: _mean(dayStress.map((s) => s.value.toDouble())),
      averageSpO2: _mean(nightSpO2.map((s) => s.average)),
      lowestSpO2: nightSpO2.isEmpty
          ? null
          : nightSpO2.map((s) => s.min).reduce(math.min),
      spO2Dips: _spO2Dips(nightSpO2),
      skinTemperature: _mean(nightTemperature.map((s) => s.celsius)),
      temperatureRange: _temperatureRange(nightTemperature),
      heartRateDip: _heartRateDip(awake: beforeBed, asleep: nightHeartRate),
      steps: steps,
      calories: calories,
      distanceMeters: distance,
      activeMinutes: _activeMinutes(intervals),
      inactiveHours: _inactiveHours(intervals),
      heartRateSamples: dayHeartRate,
      hrvSamples: nightHrv,
      spO2Samples: nightSpO2,
      stressSamples: dayStress,
      temperatureSamples: nightTemperature,
      activityIntervals: intervals,
    );
  }

  /// Loads [days] of history ending at [endingAt], newest first.
  Future<List<DailyMetrics>> history({
    required int days,
    DateTime? endingAt,
  }) async {
    final anchor = startOfDay(endingAt ?? DateTime.now());
    final result = <DailyMetrics>[];
    for (var offset = 0; offset < days; offset++) {
      result.add(await metricsFor(anchor.subtract(Duration(days: offset))));
    }
    return result;
  }

  /// The night's resting heart rate, or null when the night was not measured
  /// well enough to have one.
  ///
  /// See [HeartRateQuality.resting] for the method. Two things changed here,
  /// and both mattered. It used to fall back to live and manual readings when
  /// the ring's own log was empty, so a night with no log took its "resting"
  /// figure from whatever spot checks the wearer had taken while awake. And it
  /// was a bare tenth percentile of every value in the window, which will
  /// happily report 150 if that is what the window contains — a percentile
  /// rejects outliers, it does not rescue a window full of them.
  static double? restingHeartRateFrom(List<HeartRateSample> samples) =>
      HeartRateQuality.resting(samples)?.bpm;

  /// The percentage by which the sleeping heart rate sat below the waking rate
  /// before bed, or null when either side has too few clean readings.
  ///
  /// Both sides are the ring's own periodic log, cleaned the same way, so a
  /// spot check taken mid-workout cannot inflate the waking side.
  static double? _heartRateDip({
    required List<HeartRateSample> awake,
    required List<HeartRateSample> asleep,
  }) {
    List<double> logged(List<HeartRateSample> samples) =>
        HeartRateQuality.clean(
          samples.where((s) => s.source == HeartRateSource.log),
        ).map((s) => s.bpm.toDouble()).toList();

    final waking = logged(awake);
    final sleeping = logged(asleep);
    if (waking.length < HeartRateQuality.minimumRestingSamples ||
        sleeping.length < HeartRateQuality.minimumRestingSamples) {
      return null;
    }
    return (1 - _mean(sleeping)! / _mean(waking)!) * 100;
  }

  static int? _spO2Dips(List<SpO2Sample> night) {
    if (night.length < _minimumNightReadings) return null;
    final typical = RobustStats.median(night.map((s) => s.average))!;
    return night.where((s) => s.min <= typical - _spO2DipPoints).length;
  }

  static double? _temperatureRange(List<TemperatureSample> night) {
    if (night.length < _minimumNightReadings) return null;
    final readings = night.map((s) => s.celsius);
    return readings.reduce(math.max) - readings.reduce(math.min);
  }

  static double? _mean(Iterable<double> values) {
    final list = values.toList();
    if (list.isEmpty) return null;
    return list.reduce((a, b) => a + b) / list.length;
  }

  /// Minutes of moderate movement: each busy bucket's steps at a moderate
  /// cadence, never more than the bucket lasted.
  ///
  /// This used to count every bucket over 150 steps as a whole fifteen
  /// minutes. The R09 logs hours, not quarter-hours, so a 1,200-step hour
  /// scored fifteen active minutes — and an hour of 160 steps scored the same.
  /// Steps at a known cadence say how long the movement actually took,
  /// whatever the bucket length.
  static int _activeMinutes(List<ActivityInterval> intervals) {
    if (intervals.isEmpty) return 0;
    final span = intervals.bucketSpan.inMinutes;
    var minutes = 0;
    for (final interval in intervals) {
      if (interval.steps < _activeStepsPerMinute * span) continue;
      minutes += math.min(span, interval.steps ~/ _moderateCadence);
    }
    return minutes;
  }

  /// Waking hours that saw essentially no movement.
  static int _inactiveHours(List<ActivityInterval> intervals) {
    if (intervals.isEmpty) return 0;
    final byHour = <int, int>{};
    for (final interval in intervals) {
      final hour = interval.timestamp.hour;
      if (hour < _wakingStartHour || hour >= _wakingEndHour) continue;
      byHour[hour] = (byHour[hour] ?? 0) + interval.steps;
    }
    if (byHour.isEmpty) return 0;

    // The ring only logs buckets that saw movement, so an hour spent
    // completely still produces no packet and no row. Counting only the
    // hours present in the data therefore skipped exactly the hours this is
    // trying to find, and the "Staying active" contributor read as though
    // you had been moving through them. Walk the range instead and treat a
    // missing hour as what it is: zero steps.
    //
    // Bounded by the last hour actually recorded rather than by the clock —
    // hours that have not happened yet are not inactive, and a day synced
    // mid-afternoon must not be judged on its evening.
    final lastRecordedHour = intervals
        .map((i) => i.timestamp.hour)
        .reduce(math.max);
    final end = math.min(lastRecordedHour + 1, _wakingEndHour);

    var inactive = 0;
    for (var hour = _wakingStartHour; hour < end; hour++) {
      if ((byHour[hour] ?? 0) < 50) inactive++;
    }
    return inactive;
  }
}

/// Convenience view of a night's sleep alongside the vitals recorded during
/// it, which is what the sleep screen actually renders.
class SleepDetail {
  const SleepDetail({
    required this.session,
    required this.heartRate,
    required this.hrv,
    required this.spO2,
    required this.temperature,
    this.restingHeartRate,
  });

  final SleepSession session;
  final List<HeartRateSample> heartRate;
  final List<HrvSample> hrv;
  final List<SpO2Sample> spO2;
  final List<TemperatureSample> temperature;
  final double? restingHeartRate;
}
