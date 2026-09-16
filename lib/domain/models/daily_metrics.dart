import 'package:colmi_portal/domain/models/samples.dart';
import 'package:colmi_portal/domain/models/sleep.dart';

/// Everything known about one calendar day, rolled up once and then reused by
/// the baseline engine, the score engine and the trends screen.
class DailyMetrics {
  const DailyMetrics({
    required this.date,
    this.sleep,
    this.restingHeartRate,
    this.averageHeartRate,
    this.averageHrv,
    this.averageStress,
    this.averageSpO2,
    this.lowestSpO2,
    this.skinTemperature,
    this.steps = 0,
    this.calories = 0,
    this.distanceMeters = 0,
    this.activeMinutes = 0,
    this.inactiveHours = 0,
    this.heartRateSamples = const [],
    this.hrvSamples = const [],
    this.spO2Samples = const [],
    this.stressSamples = const [],
    this.temperatureSamples = const [],
    this.activityIntervals = const [],
  });

  final DateTime date;
  final SleepSession? sleep;

  /// Tenth percentile of the night's logged heart rate — resilient to the
  /// single-sample artefacts a nightly minimum would pick up.
  final double? restingHeartRate;
  final double? averageHeartRate;
  final double? averageHrv;
  final double? averageStress;
  final double? averageSpO2;
  final int? lowestSpO2;
  final double? skinTemperature;

  final int steps;
  final int calories;
  final int distanceMeters;
  final int activeMinutes;

  /// Waking hours with essentially no movement, used for the inactivity
  /// penalty and the move reminders.
  final int inactiveHours;

  final List<HeartRateSample> heartRateSamples;
  final List<HrvSample> hrvSamples;
  final List<SpO2Sample> spO2Samples;
  final List<StressSample> stressSamples;
  final List<TemperatureSample> temperatureSamples;
  final List<ActivityInterval> activityIntervals;

  bool get hasSleep => sleep != null && sleep!.asleepMinutes > 0;
  bool get hasAnyData =>
      hasSleep || steps > 0 || heartRateSamples.isNotEmpty;

  /// Value lookup by baseline metric key.
  double? metric(String key) => switch (key) {
        BaselineMetric.restingHeartRate => restingHeartRate,
        BaselineMetric.hrv => averageHrv,
        BaselineMetric.skinTemperature => skinTemperature,
        BaselineMetric.spO2 => averageSpO2,
        BaselineMetric.stress => averageStress,
        BaselineMetric.sleepDuration =>
          hasSleep ? sleep!.asleepMinutes.toDouble() : null,
        BaselineMetric.sleepEfficiency =>
          hasSleep ? sleep!.efficiency * 100 : null,
        BaselineMetric.remShare =>
          hasSleep ? sleep!.stageShare(SleepStage.rem) * 100 : null,
        BaselineMetric.deepShare =>
          hasSleep ? sleep!.stageShare(SleepStage.deep) * 100 : null,
        BaselineMetric.bedtimeMinutes => _bedtimeMinutes,
        BaselineMetric.steps => steps.toDouble(),
        BaselineMetric.calories => calories.toDouble(),
        BaselineMetric.activeMinutes => activeMinutes.toDouble(),
        _ => null,
      };

  /// Bedtime expressed as minutes from 18:00, so times either side of midnight
  /// stay on a continuous scale and averaging them means something.
  double? get _bedtimeMinutes {
    final session = sleep;
    if (session == null) return null;
    final minutesFromMidnight =
        session.start.hour * 60 + session.start.minute;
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
  static const spO2 = 'spO2';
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
    spO2,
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
        spO2 => 0.5,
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
        spO2 => 'Blood oxygen',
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
