import 'dart:math' as math;

import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/sleep.dart';

/// Everything known about one calendar day, rolled up once and then reused by
/// the baseline engine, the score engine and the trends screen.
class DailyMetrics {
  const DailyMetrics({
    required this.date,
    this.sleep,
    this.naps = const [],
    this.overnightHeartRateSamples = const [],
    this.restingHeartRate,
    this.nightHeartRateSamples = 0,
    this.nightHeartRateSummary,
    this.overnightCoverage = const {},
    this.restingHeartRateUnavailableReason,
    this.averageHeartRate,
    this.averageHrv,
    this.averageStress,
    this.averageSpO2,
    this.lowestSpO2,
    this.spO2Dips,
    this.skinTemperature,
    this.temperatureRange,
    this.heartRateDip,
    this.steps = 0,
    this.calories = 0,
    this.distanceMeters = 0,
    this.activeMinutes = 0,
    this.confirmedWorkoutMinutes = 0,
    this.confirmedWorkouts = 0,
    this.inactiveHours,
    this.heartRateSamples = const [],
    this.hrvSamples = const [],
    this.spO2Samples = const [],
    this.stressSamples = const [],
    this.temperatureSamples = const [],
    this.activityIntervals = const [],
  });

  final DateTime date;
  final SleepSession? sleep;
  final List<SleepSession> naps;
  final List<HeartRateSample> overnightHeartRateSamples;

  /// Lowest supported sampled sleeping rate, using periodic logs only.
  /// Sparse observations are not a continuous ten-minute measurement.
  final double? restingHeartRate;

  /// Readings the ring logged overnight, before any were rejected.
  ///
  /// Counts and a specific eligibility explanation distinguish absent data,
  /// source mismatches, sparse coverage and insufficient sleep observations.
  final int nightHeartRateSamples;
  final String? nightHeartRateSummary;
  final Map<String, String> overnightCoverage;
  final String? restingHeartRateUnavailableReason;
  final double? averageHeartRate;
  final double? averageHrv;
  final double? averageStress;

  /// Mean of hourly range midpoints, not time-weighted saturation.
  final double? averageSpO2;
  final int? lowestSpO2;

  /// Hours with a low reported range minimum; not desaturation events.
  final int? spO2Dips;

  final double? skinTemperature;

  /// The warmest overnight reading less the coolest, in °C. How much the
  /// night's temperature moved, which a single average cannot show.
  final double? temperatureRange;

  /// Sleeping mean versus the low-movement waking mean before bed. Activity
  /// buckets are a proxy for rest; missing activity leaves this unavailable.
  final double? heartRateDip;

  final int steps;
  final int calories;
  final int distanceMeters;
  final int activeMinutes;
  final int confirmedWorkoutMinutes;
  final int confirmedWorkouts;

  /// Waking hours with essentially no movement, used for the inactivity
  /// penalty and the move reminders.
  final int? inactiveHours;

  final List<HeartRateSample> heartRateSamples;
  final List<HrvSample> hrvSamples;
  final List<SpO2Sample> spO2Samples;
  final List<StressSample> stressSamples;
  final List<TemperatureSample> temperatureSamples;
  final List<ActivityInterval> activityIntervals;

  /// The lowest and highest saturation the ring reported across the day.
  ({int low, int high})? get spO2Range => spO2Samples.isEmpty
      ? null
      : (
          low: spO2Samples.map((s) => s.min).reduce(math.min),
          high: spO2Samples.map((s) => s.max).reduce(math.max),
        );

  bool get hasSleep => sleep != null && sleep!.asleepMinutes > 0;
  bool get hasAnyData =>
      hasSleep ||
      activityIntervals.isNotEmpty ||
      heartRateSamples.isNotEmpty ||
      hrvSamples.isNotEmpty ||
      spO2Samples.isNotEmpty ||
      stressSamples.isNotEmpty ||
      temperatureSamples.isNotEmpty;

  /// Hours of the day with a heart-rate reading before its totals describe the
  /// day rather than the part of it the ring was worn for.
  static const _wornHours = 16;

  /// Whether the ring was on for most of the day. A ring worn only to bed logs
  /// a few dozen steps, which says nothing about how much its wearer moved.
  /// Without any heart-rate record there is no evidence either way.
  bool get wasWornThroughDay =>
      heartRateSamples.isEmpty ||
      heartRateSamples.map((s) => s.timestamp.hour).toSet().length >=
          _wornHours;

  /// Value lookup by baseline metric key, for comparing one day with another.
  /// Whole-day figures are unknown when the ring was off for much of the day.
  double? metric(String key) =>
      BaselineMetric.accumulatesOverDay(key) && !wasWornThroughDay
      ? null
      : _valueOf(key);

  double? _valueOf(String key) => switch (key) {
    BaselineMetric.restingHeartRate => restingHeartRate,
    BaselineMetric.hrv => averageHrv,
    BaselineMetric.skinTemperature => skinTemperature,
    BaselineMetric.temperatureRange => temperatureRange,
    BaselineMetric.heartRateDip => heartRateDip,
    BaselineMetric.spO2 => averageSpO2,
    BaselineMetric.spO2Dips => spO2Dips?.toDouble(),
    BaselineMetric.stress => averageStress,
    BaselineMetric.sleepDuration =>
      hasSleep && sleep!.isUsable ? sleep!.asleepMinutes.toDouble() : null,
    BaselineMetric.sleepEfficiency =>
      sleep?.hasUsableStages == true ? sleep!.efficiency * 100 : null,
    BaselineMetric.remShare =>
      sleep?.hasUsableStages == true
          ? sleep!.stageShare(SleepStage.rem) * 100
          : null,
    BaselineMetric.deepShare =>
      sleep?.hasUsableStages == true
          ? sleep!.stageShare(SleepStage.deep) * 100
          : null,
    BaselineMetric.bedtimeMinutes => _bedtimeMinutes,
    BaselineMetric.steps => activityIntervals.isEmpty ? null : steps.toDouble(),
    BaselineMetric.calories =>
      activityIntervals.isEmpty ? null : calories.toDouble(),
    BaselineMetric.activeMinutes =>
      activityIntervals.isEmpty ? null : activeMinutes.toDouble(),
    _ => null,
  };

  /// [metric], except that a figure still accumulating on [today] is unknown.
  ///
  /// Half a day of steps is not a low-step day, so comparisons between days
  /// must wait for the day to finish.
  double? settledMetric(String key, {required DateTime today}) =>
      BaselineMetric.accumulatesOverDay(key) &&
          date.year == today.year &&
          date.month == today.month &&
          date.day == today.day
      ? null
      : metric(key);

  /// Bedtime expressed as minutes from 18:00, so times either side of midnight
  /// stay on a continuous scale and averaging them means something.
  double? get _bedtimeMinutes {
    final session = sleep;
    if (session == null) return null;
    final minutesFromMidnight =
        session.bedtime.hour * 60 + session.bedtime.minute;
    final shifted = minutesFromMidnight - 18 * 60;
    // The day turns over at noon, so a bedtime near dawn is late, not early.
    return (shifted < -6 * 60 ? shifted + 24 * 60 : shifted).toDouble();
  }
}

/// Keys for every metric that carries a rolling personal baseline.
class BaselineMetric {
  BaselineMetric._();

  static const restingHeartRate = 'restingHeartRate';
  static const hrv = 'hrv';
  static const skinTemperature = 'skinTemperature';
  static const temperatureRange = 'temperatureRange';
  static const heartRateDip = 'heartRateDip';
  static const spO2 = 'spO2';
  static const spO2Dips = 'spO2Dips';
  static const stress = 'stress';
  static const sleepDuration = 'sleepDuration';
  static const sleepEfficiency = 'sleepEfficiency';
  static const remShare = 'remShare';
  static const deepShare = 'deepShare';
  static const bedtimeMinutes = 'bedtimeMinutes';

  /// A [bedtimeMinutes] value as minutes past midnight.
  static int bedtimeClockMinutes(double value) =>
      (value.round() + 18 * 60) % (24 * 60);
  static const steps = 'steps';
  static const calories = 'calories';
  static const activeMinutes = 'activeMinutes';

  static const all = [
    restingHeartRate,
    hrv,
    skinTemperature,
    temperatureRange,
    heartRateDip,
    spO2,
    spO2Dips,
    stress,
    sleepDuration,
    sleepEfficiency,
    remShare,
    deepShare,
    bedtimeMinutes,
    steps,
    calories,
    activeMinutes,
  ];

  /// Whether a metric covers the calendar day, and so keeps changing until
  /// midnight, rather than the night that ended that morning.
  static bool accumulatesOverDay(String key) => switch (key) {
    steps || calories || activeMinutes || stress => true,
    _ => false,
  };

  /// Whether a rise is usually welcome. Null where neither direction is, such
  /// as temperature, or where the reading is too coarse to judge.
  static bool? higherIsBetter(String key) => switch (key) {
    hrv || heartRateDip || sleepDuration || sleepEfficiency => true,
    steps || activeMinutes => true,
    restingHeartRate || stress => false,
    _ => null,
  };

  /// Smallest spread a baseline is allowed to report, per metric.
  ///
  /// Without a floor, a very consistent sleeper divides by a near-zero
  /// standard deviation and a 2 ms HRV dip reads as a four-sigma event. These
  /// are the smallest day-to-day differences worth reacting to at all.
  static double minimumSpreadOf(String key) => switch (key) {
    restingHeartRate => 1.5,
    hrv => 3,
    skinTemperature => 0.08,
    temperatureRange => 0.1,
    heartRateDip => 2,
    spO2 => 0.5,
    spO2Dips => 1,
    stress => 2,
    sleepDuration => 15,
    sleepEfficiency => 2,
    remShare => 2,
    deepShare => 2,
    bedtimeMinutes => 15,
    steps => 500,
    calories => 100,
    activeMinutes => 5,
    _ => 1,
  };

  static String labelOf(String key) => switch (key) {
    restingHeartRate => 'Resting heart rate',
    hrv => 'HRV',
    skinTemperature => 'Skin temperature',
    temperatureRange => 'Night temperature swing',
    heartRateDip => 'Heart rate dip',
    spO2 => 'Oxygen',
    spO2Dips => 'Hours with oxygen dips',
    stress => 'Stress',
    sleepDuration => 'Sleep duration',
    sleepEfficiency => 'Sleep efficiency',
    remShare => 'REM share',
    deepShare => 'Deep share',
    bedtimeMinutes => 'Bedtime',
    steps => 'Steps',
    calories => 'Calories',
    activeMinutes => 'Active minutes',
    _ => key,
  };
}
