import 'dart:math' as math;

import 'package:colmi_portal/domain/models/daily_metrics.dart';
import 'package:colmi_portal/domain/models/scores.dart';

/// Builds the rolling personal reference every contributor is scored against.
///
/// Nothing in this app is scored in absolute terms — a resting heart rate of
/// 58 is only meaningful next to *your* usual 54. That makes the baseline
/// window the single most important input, and it's why scores stay hidden
/// until enough of it exists.
class BaselineEngine {
  const BaselineEngine({
    this.windowDays = 14,
    this.minimumSamples = 3,
  });

  /// How far back a baseline looks.
  final int windowDays;

  /// Below this, a baseline is reported but marked unusable.
  final int minimumSamples;

  /// Nights of history required before a composite score is shown at all.
  static const requiredNights = 7;

  /// Computes one baseline from history, excluding [excluding] so today's
  /// value is compared against the days around it rather than itself.
  MetricBaseline compute(
    String metric,
    List<DailyMetrics> history, {
    DateTime? excluding,
  }) {
    final values = <double>[];
    for (final day in history) {
      if (excluding != null &&
          day.date.year == excluding.year &&
          day.date.month == excluding.month &&
          day.date.day == excluding.day) {
        continue;
      }
      final value = day.metric(metric);
      if (value != null) values.add(value);
    }

    if (values.isEmpty) {
      return MetricBaseline(
        metric: metric,
        mean: 0,
        standardDeviation: 0,
        sampleCount: 0,
      );
    }

    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance = values.length < 2
        ? 0.0
        : values
                .map((v) => (v - mean) * (v - mean))
                .reduce((a, b) => a + b) /
            (values.length - 1);

    return MetricBaseline(
      metric: metric,
      mean: mean,
      // Floored so an unusually steady metric cannot make every small
      // fluctuation look like a huge deviation.
      standardDeviation: math.max(
        math.sqrt(variance),
        BaselineMetric.minimumSpreadOf(metric),
      ),
      sampleCount: values.length,
    );
  }

  /// Computes every baseline in one pass over the same history.
  Map<String, MetricBaseline> computeAll(
    List<DailyMetrics> history, {
    DateTime? excluding,
  }) {
    return {
      for (final metric in BaselineMetric.all)
        metric: compute(metric, history, excluding: excluding),
    };
  }

  /// How many nights of usable sleep history exist — the gate on showing a
  /// sleep or readiness score.
  int nightsRecorded(List<DailyMetrics> history) =>
      history.where((day) => day.hasSleep).length;
}
