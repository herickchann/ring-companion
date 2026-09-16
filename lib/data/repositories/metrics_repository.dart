import 'dart:math' as math;

import 'package:colmi_portal/data/local/app_database.dart';
import 'package:colmi_portal/domain/models/daily_metrics.dart';
import 'package:colmi_portal/domain/models/samples.dart';
import 'package:colmi_portal/domain/models/sleep.dart';

/// Rolls raw samples up into one [DailyMetrics] per day.
///
/// Physiological metrics are read from the *night* window rather than the
/// calendar day — resting heart rate, HRV and skin temperature are only
/// comparable when measured during sleep. Activity is read from the calendar
/// day, because that is what a step goal means.
class MetricsRepository {
  const MetricsRepository(this._database);

  final AppDatabase _database;

  /// An interval this busy counts as active movement rather than fidgeting.
  static const _activeStepsPerInterval = 150;

  /// Hours of the day a person is expected to be up and about.
  static const _wakingStartHour = 8;
  static const _wakingEndHour = 22;

  Future<DailyMetrics> metricsFor(DateTime date) async {
    final day = startOfDay(date);
    final nextDay = endOfDay(day);

    final session = await _database.sleepSessionForNight(day);

    // Without a recorded session, fall back to the conventional overnight
    // window so a night of heart-rate data is not simply discarded.
    final nightStart = session?.start ??
        day.subtract(const Duration(hours: 2));
    final nightEnd = session?.end ?? day.add(const Duration(hours: 8));

    final dayHeartRate = await _database.heartRateBetween(day, nextDay);
    final nightHeartRate =
        await _database.heartRateBetween(nightStart, nightEnd);
    final nightHrv = await _database.hrvBetween(nightStart, nightEnd);
    final nightSpO2 = await _database.spO2Between(nightStart, nightEnd);
    final nightTemperature =
        await _database.temperatureBetween(nightStart, nightEnd);
    final dayStress = await _database.stressBetween(day, nextDay);
    final intervals = await _database.activityBetween(day, nextDay);

    final steps = intervals.fold<int>(0, (sum, i) => sum + i.steps);
    // Summed in the ring's units and converted once, so no bucket loses its
    // fraction of a kilocalorie to rounding 96 times a day.
    final calories = intervals
        .fold<double>(0, (sum, i) => sum + i.kilocalories)
        .round();
    final distance =
        intervals.fold<int>(0, (sum, i) => sum + i.distanceMeters);

    return DailyMetrics(
      date: day,
      sleep: session,
      restingHeartRate: restingHeartRateFrom(nightHeartRate),
      averageHeartRate: _mean(dayHeartRate.map((s) => s.bpm.toDouble())),
      averageHrv: _mean(nightHrv.map((s) => s.milliseconds.toDouble())),
      averageStress: _mean(dayStress.map((s) => s.value.toDouble())),
      averageSpO2: _mean(nightSpO2.map((s) => s.average)),
      lowestSpO2: nightSpO2.isEmpty
          ? null
          : nightSpO2.map((s) => s.min).reduce(math.min),
      skinTemperature: _mean(nightTemperature.map((s) => s.celsius)),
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
      result.add(
        await metricsFor(anchor.subtract(Duration(days: offset))),
      );
    }
    return result;
  }

  /// Tenth percentile of the night's logged heart rate. A nightly minimum
  /// would track single artefacts; the tenth percentile does not.
  static double? restingHeartRateFrom(List<HeartRateSample> samples) {
    final logged = samples
        .where((s) => s.source == HeartRateSource.log)
        .map((s) => s.bpm)
        .toList();
    final values = logged.isNotEmpty
        ? logged
        : samples.map((s) => s.bpm).toList();
    if (values.isEmpty) return null;
    values.sort();
    final index = math.max(0, ((values.length - 1) * 0.1).round());
    return values[index].toDouble();
  }

  static double? _mean(Iterable<double> values) {
    final list = values.toList();
    if (list.isEmpty) return null;
    return list.reduce((a, b) => a + b) / list.length;
  }

  static int _activeMinutes(List<ActivityInterval> intervals) {
    return intervals
        .where((i) => i.steps >= _activeStepsPerInterval)
        .length *
        15;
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
    final lastRecordedHour =
        intervals.map((i) => i.timestamp.hour).reduce(math.max);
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
