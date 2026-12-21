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

  bool get hasSleep => sleep != null && sleep!.asleepMinutes > 0;
  bool get hasAnyData =>
      hasSleep ||
      activityIntervals.isNotEmpty ||
      heartRateSamples.isNotEmpty ||
      hrvSamples.isNotEmpty ||
      spO2Samples.isNotEmpty ||
      stressSamples.isNotEmpty ||
      temperatureSamples.isNotEmpty;

  /// Value lookup by baseline metric key.
  double? metric(String key) => switch (key) {
    BaselineMetric.restingHeartRate => restingHeartRate,
    BaselineMetric.hrv => averageHrv,
    BaselineMetric.skinTemperature => skinTemperature,
    BaselineMetric.temperatureRange => temperatureRange,
    BaselineMetric.heartRateDip => heartRateDip,
    BaselineMetric.spO2 => averageSpO2,
    BaselineMetric.spO2Dips => spO2Dips?.toDouble(),
    BaselineMetric.stress => averageStress,
    BaselineMetric.sleepDuration =>
      hasSleep ? sleep!.asleepMinutes.toDouble() : null,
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

  /// Bedtime expressed as minutes from 18:00, so times either side of midnight
  /// stay on a continuous scale and averaging them means something.
  double? get _bedtimeMinutes {
    final session = sleep;
    if (session == null) return null;
    final minutesFromMidnight = session.start.hour * 60 + session.start.minute;
    final shifted = minutesFromMidnight - 18 * 60;
    return shifted < -12 * 60 ? shifted + 24 * 60 : shifted.toDouble();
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
    hrv => 'Ring HRV',
    skinTemperature => 'Skin temperature',
    temperatureRange => 'Night temperature swing',
    heartRateDip => 'Heart rate dip',
    spO2 => 'Oxygen range midpoint',
    spO2Dips => 'Low-range hours',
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
