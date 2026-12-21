import 'dart:math' as math;

import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/services/robust_stats.dart';

/// Builds the rolling personal reference every contributor is scored against.
///
/// Nothing in this app is scored in absolute terms — a resting heart rate of
/// 58 is only meaningful next to *your* usual 54. That makes the baseline
/// window the single most important input, and it's why scores stay hidden
/// until enough of it exists.
///
/// The reference is the median of the window and its spread the median
/// absolute deviation. It used to be a mean and standard deviation over two
/// weeks, which is the wrong tool for the one job a baseline has to do well:
/// stay put while you are ill. Five feverish nights are a third of a 14-day
/// window, enough to drag a mean halfway toward them and widen the spread
/// until, by the sixth night, the fever reads as normal. Four weeks and a
/// median hold their ground until the bad nights are close to half the
/// window, and days tagged "Feeling unwell" are left out altogether.
class BaselineEngine {
  const BaselineEngine({this.windowDays = 28, this.minimumSamples = 7});

  /// How far back a baseline looks.
  final int windowDays;

  /// Below this, a baseline is reported but marked unusable.
  final int minimumSamples;

  /// Nights of history required before a composite score is shown at all.
  static const requiredNights = 7;

  /// Computes one baseline from the [windowDays] days before [before], so a
  /// day is always compared against the days leading up to it and never
  /// against itself. Days in [skipping] are left out.
  MetricBaseline compute(
    String metric,
    List<DailyMetrics> history, {
    required DateTime before,
    Set<DateTime> skipping = const {},
  }) {
    final end = startOfDay(before);
    // Built from calendar fields rather than by subtracting a Duration, which
    // lands an hour off midnight across a daylight-saving change.
    final start = DateTime(end.year, end.month, end.day - windowDays);

    final byDay = <DateTime, double>{};
    for (final day in history) {
      final date = startOfDay(day.date);
      final value = day.metric(metric);
      if (!date.isBefore(start) &&
          date.isBefore(end) &&
          !skipping.contains(date) &&
          value != null &&
          value.isFinite) {
        byDay.putIfAbsent(date, () => value);
      }
    }
    final values = byDay.values.toList();

    if (values.isEmpty) return MetricBaseline.none(metric);

    return MetricBaseline(
      metric: metric,
      typical: RobustStats.median(values)!,
      // Floored so an unusually steady metric cannot make every small
      // fluctuation look like a huge deviation.
      standardDeviation: math.max(
        RobustStats.robustSpread(values),
        BaselineMetric.minimumSpreadOf(metric),
      ),
      sampleCount: values.length,
    );
  }

  /// Computes every baseline in one pass over the same history.
  Map<String, MetricBaseline> computeAll(
    List<DailyMetrics> history, {
    required DateTime before,
    Set<DateTime> skipping = const {},
  }) {
    return {
      for (final metric in BaselineMetric.all)
        metric: compute(metric, history, before: before, skipping: skipping),
    };
  }

  /// How many nights of usable sleep history exist — the gate on showing a
  /// sleep or readiness score.
  int nightsRecorded(List<DailyMetrics> history) {
    if (history.isEmpty) return 0;
    final latest = history
        .map((d) => d.date)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final start = DateTime(latest.year, latest.month, latest.day - 13);
    return history
        .where((d) => !d.date.isBefore(start) && d.sleep?.isUsable == true)
        .map((d) => startOfDay(d.date))
        .toSet()
        .length;
  }
}
