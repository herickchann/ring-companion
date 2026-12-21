import 'package:ring_companion/domain/services/data_quality_service.dart';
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

  /// Descriptive low-range hour threshold; not an event detector.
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
    final wakingStart = nightStart.subtract(_wakingWindow);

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
    final activeFirmware =
        (await _database.getActiveDevice())?.firmwareRevision;
    final evidence = activeFirmware == null
        ? const <SampleEvidenceRow>[]
        : await _database.evidenceBetween(wakingStart, nightEnd);
    final origin = await _database.document('calibration-origin');
    final since = DateTime.tryParse(origin?['since'] as String? ?? '');
    bool compatible(MetricStream stream, DateTime t) =>
        (since == null || !t.isBefore(since)) &&
        (activeFirmware == null ||
            evidence.any(
              (e) =>
                  e.stream == stream.name &&
                  e.timestamp == t &&
                  e.firmware == activeFirmware,
            ));
    final loggedHeart = nightHeartRate
        .where((s) => s.source == HeartRateSource.log)
        .toList();
    final verifiedHeart = loggedHeart
        .where((s) => compatible(MetricStream.heartRate, s.timestamp))
        .toList();
    final qualifyingHeart = HeartRateQuality.clean(
      verifiedHeart.where((s) => session?.isAsleepAt(s.timestamp) == true),
      rejectIsolatedOutliers: true,
    );
    final qualifyingHrv = nightHrv
        .where((s) => compatible(MetricStream.hrv, s.timestamp))
        .toList();
    final nightSpO2 = await _database.spO2Between(nightStart, nightEnd);
    final nightTemperature = await _database.temperatureBetween(
      nightStart,
      nightEnd,
    );
    final qualifyingTemperature = nightTemperature
        .where((s) => compatible(MetricStream.temperature, s.timestamp))
        .toList();
    final dayStress = await _database.stressBetween(day, nextDay);
    final intervals = await _database.activityBetween(day, nextDay);

    // Only against a recorded session: the dip is the difference between
    // asleep and awake, and the fallback window is a guess at where that
    // line falls.
    final beforeBed = <HeartRateSample>[];
    if (session != null) {
      final wakingHeart = await _database.heartRateBetween(
        wakingStart,
        session.start,
      );
      final wakingActivity = await _database.activityBetween(
        wakingStart.subtract(const Duration(hours: 1)),
        session.start,
      );
      final wakingWorkouts = await _database.workoutsBetween(
        wakingStart,
        session.start,
      );
      final otherSleeps = await _database.sleepSessionsBetween(
        startOfDay(wakingStart),
        endOfDay(session.start),
      );
      final bucketSpan = wakingActivity.bucketSpan;
      for (final sample in wakingHeart) {
        if (sample.source != HeartRateSource.log ||
            !compatible(MetricStream.heartRate, sample.timestamp) ||
            otherSleeps.any((s) => s.isAsleepAt(sample.timestamp)) ||
            wakingWorkouts.any(
              (w) =>
                  w.confirmed &&
                  !sample.timestamp.isBefore(w.start) &&
                  sample.timestamp.isBefore(w.end),
            )) {
          continue;
        }
        final bucket = wakingActivity
            .where(
              (a) =>
                  !sample.timestamp.isBefore(a.timestamp) &&
                  sample.timestamp.isBefore(a.timestamp.add(bucketSpan)),
            )
            .firstOrNull;
        // Low movement is only a proxy for awake rest. A missing activity
        // bucket is unknown, and an exercise period is never the reference.
        if (bucket != null && bucket.steps / bucketSpan.inMinutes <= 2) {
          beforeBed.add(sample);
        }
      }
    }

    bool covered(Iterable<DateTime> times, int minutes) =>
        session != null &&
        const DataQualityService()
            .coverage(
              times,
              nightStart,
              nightEnd,
              cadence: Duration(minutes: minutes),
            )
            .isSufficient;
    // This is hourly presence coverage, not the percentage of scheduled
    // sensor measurements. It supports the ring's 5–60 minute log settings
    // without letting a dense burst replace an entire night.
    final hrCoverage = const DataQualityService().coverage(
      qualifyingHeart.map((s) => s.timestamp),
      nightStart,
      nightEnd,
      cadence: const Duration(hours: 1),
    );
    final resting = HeartRateQuality.resting(qualifyingHeart);
    String? restingUnavailableReason;
    if (session == null) {
      restingUnavailableReason =
          'A recorded sleep window is needed for an overnight resting estimate. '
          'Sync your ring after sleeping.';
    } else if (loggedHeart.isEmpty) {
      restingUnavailableReason =
          'No periodic heart-rate readings were recorded during this sleep. '
          'Check automatic heart-rate tracking and sync your ring.';
    } else if (verifiedHeart.length < HeartRateQuality.minimumRestingSamples &&
        verifiedHeart.length < loggedHeart.length) {
      restingUnavailableReason =
          'Too few overnight readings could be matched to the current ring '
          'and firmware reference. Raw readings remain available; sync your '
          'ring to collect matching data.';
    } else if (qualifyingHeart.length <
        HeartRateQuality.minimumRestingSamples) {
      restingUnavailableReason =
          'Only ${qualifyingHeart.length} usable periodic readings fell within '
          'recorded sleep. At least ${HeartRateQuality.minimumRestingSamples} '
          'are needed; awake readings and spot checks are kept separate.';
    } else if (hrCoverage.largestGapMinutes > 120) {
      restingUnavailableReason =
          'The sleep window has a ${hrCoverage.largestGapMinutes}-minute gap '
          'between usable readings or at its edges. The limit for this '
          'estimate is 120 minutes.';
    } else if (!hrCoverage.isSufficient) {
      restingUnavailableReason =
          'Usable readings cover ${hrCoverage.observed} of '
          '${hrCoverage.expected} hourly sleep windows. At least 70% and '
          'three covered windows are needed for an overnight estimate.';
    } else if (resting == null) {
      restingUnavailableReason =
          'No group of three usable readings spans at least ten minutes '
          'with gaps of an hour or less. Sparse readings cannot establish '
          'an overnight resting estimate.';
    }
    String coverageSummary(
      String label,
      Iterable<DateTime> times,
      int cadence,
    ) {
      if (session == null) return '$label: no recorded sleep window';
      final coverage = const DataQualityService().coverage(
        times,
        nightStart,
        nightEnd,
        cadence: Duration(minutes: cadence),
      );
      return '$label: ${coverage.observed}/${coverage.expected} time slots covered; '
          'largest gap ${coverage.largestGapMinutes} min. '
          '${coverage.isSufficient ? 'Coverage sufficient' : 'Insufficient coverage'}; sensor accuracy unvalidated.';
    }

    final confirmed = (await _database.workoutsForDay(
      day,
    )).where((w) => w.confirmed);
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
      naps: await _database.napSessionsForNight(day),
      overnightHeartRateSamples: qualifyingHeart,
      restingHeartRate: restingUnavailableReason == null ? resting?.bpm : null,
      nightHeartRateSamples: loggedHeart.length,
      nightHeartRateSummary: session == null
          ? null
          : '${qualifyingHeart.length} of ${loggedHeart.length} overnight log '
                'readings usable; ${hrCoverage.observed} of '
                '${hrCoverage.expected} hourly sleep windows covered.',
      restingHeartRateUnavailableReason: restingUnavailableReason,
      averageHeartRate: _mean(dayHeartRate.map((s) => s.bpm.toDouble())),
      overnightCoverage: {
        'hrv': coverageSummary(
          'Ring HRV',
          qualifyingHrv.map((s) => s.timestamp),
          60,
        ),
        'temperature': coverageSummary(
          'Skin temperature',
          qualifyingTemperature.map((s) => s.timestamp),
          30,
        ),
      },
      averageHrv: covered(qualifyingHrv.map((s) => s.timestamp), 60)
          ? _mean(qualifyingHrv.map((s) => s.vendorValue.toDouble()))
          : null,
      averageStress: _mean(dayStress.map((s) => s.value.toDouble())),
      averageSpO2: _mean(nightSpO2.map((s) => s.average)),
      lowestSpO2: nightSpO2.isEmpty
          ? null
          : nightSpO2.map((s) => s.min).reduce(math.min),
      spO2Dips: _spO2Dips(nightSpO2),
      skinTemperature:
          covered(qualifyingTemperature.map((s) => s.timestamp), 30)
          ? _mean(qualifyingTemperature.map((s) => s.celsius))
          : null,
      temperatureRange: _temperatureRange(nightTemperature),
      heartRateDip: restingUnavailableReason == null
          ? _heartRateDip(awake: beforeBed, asleep: qualifyingHeart)
          : null,
      steps: steps,
      calories: calories,
      distanceMeters: distance,
      activeMinutes: _activeMinutes(intervals),
      confirmedWorkoutMinutes: confirmed.fold(
        0,
        (sum, w) => sum + w.duration.inMinutes,
      ),
      confirmedWorkouts: confirmed.length,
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
      result.add(
        await metricsFor(
          DateTime(anchor.year, anchor.month, anchor.day - offset),
        ),
      );
    }
    return result;
  }

  /// The night's resting heart rate, or null when the night was not measured
  /// well enough to have one.
  ///
  /// Caller supplies the sleep context; [HeartRateQuality.resting] uses
  /// periodic logs only. Whole BPM values cannot diagnose an optical artifact
  /// or establish that an unusually high rate was physiologically impossible.
  static double? restingHeartRateFrom(List<HeartRateSample> samples) =>
      HeartRateQuality.resting(samples)?.bpm;

  /// Sleeping mean versus low-movement waking mean before bed. Movement is a
  /// coarse proxy for awake rest, not a controlled resting measurement.
  ///
  /// Both sides are the ring's own periodic log, cleaned the same way, so a
  /// spot check taken mid-workout cannot inflate the waking side.
  static double? _heartRateDip({
    required List<HeartRateSample> awake,
    required List<HeartRateSample> asleep,
  }) {
    final waking = HeartRateQuality.resting(awake);
    final sleeping = HeartRateQuality.resting(asleep);
    if (waking == null || sleeping == null) {
      return null;
    }
    return (1 - sleeping.averageBpm / waking.averageBpm) * 100;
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
  /// Missing buckets do not establish inactivity or wear. Count only explicitly
  /// observed low-step hours; return unknown unless the entire window exists.
  static int? _inactiveHours(List<ActivityInterval> intervals) {
    final byHour = <int, int>{};
    for (final interval in intervals) {
      final h = interval.timestamp.hour;
      if (h >= _wakingStartHour && h < _wakingEndHour) {
        byHour[h] = (byHour[h] ?? 0) + interval.steps;
      }
    }
    if (byHour.length != _wakingEndHour - _wakingStartHour) return null;
    return byHour.values.where((steps) => steps < 50).length;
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
