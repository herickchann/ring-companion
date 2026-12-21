import 'dart:math' as math;

import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/services/robust_stats.dart';

class MetricPair {
  const MetricPair({
    required this.xMetric,
    required this.yMetric,
    required this.coefficient,
    required this.rankCoefficient,
    required this.sampleCount,
    required this.points,
  });

  final String xMetric;
  final String yMetric;

  /// Pearson r, from −1 to 1.
  final double coefficient;

  /// Spearman's rho: the same question asked of the order of the days rather
  /// than their size, so one extreme day cannot carry the answer.
  final double rankCoefficient;
  final int sampleCount;
  final List<({double x, double y})> points;

  static const minimumDays = 14;
  static const _minimumCoefficient = 0.35;

  /// Large enough to matter, and larger than unrelated metrics would reach by
  /// luck about one time in a hundred at this many days. Several questions are
  /// asked at once, so a looser test would routinely "find" something.
  bool get isMeaningful {
    if (sampleCount < minimumDays) return false;
    final needed = math.max(_minimumCoefficient, _chanceLimit(sampleCount));
    return coefficient.abs() >= needed &&
        rankCoefficient.abs() >= needed &&
        coefficient.sign == rankCoefficient.sign;
  }

  /// The correlation that is significant at the two-sided 1% level.
  static double _chanceLimit(int count) {
    const z = 2.576;
    final freedom = count - 2;
    // Student's t from the normal quantile (Cornish-Fisher, first two terms).
    final t =
        z +
        (math.pow(z, 3) + z) / (4 * freedom) +
        (5 * math.pow(z, 5) + 16 * math.pow(z, 3) + 3 * z) /
            (96 * freedom * freedom);
    return t / math.sqrt(freedom + t * t);
  }

  String get strength => switch (coefficient.abs()) {
    >= 0.7 => 'strong',
    >= 0.5 => 'clear',
    >= 0.35 => 'mild',
    _ => 'no meaningful',
  };

  String get direction => coefficient >= 0 ? 'higher' : 'lower';
}

/// Effect of a tag on a metric — the difference between the typical day it
/// applies to and the typical day it doesn't.
class TagImpact {
  const TagImpact({
    required this.tag,
    required this.metric,
    required this.withTag,
    required this.withoutTag,
    required this.separation,
    required this.taggedDays,
    required this.untaggedDays,
  });

  final String tag;
  final String metric;

  /// Medians of the two groups.
  final double withTag;
  final double withoutTag;

  /// The difference in standard errors. See [RobustStats.separation].
  final double separation;
  final int taggedDays;
  final int untaggedDays;

  static const minimumDays = 5;

  /// Stricter than usual because the groups are small and each tag is tried
  /// against several metrics.
  static const _clearSeparation = 3.0;

  double get delta => withTag - withoutTag;

  /// Enough days in both groups to compare at all.
  bool get isMeaningful =>
      taggedDays >= minimumDays && untaggedDays >= minimumDays;

  /// Whether the difference stands clear of ordinary day-to-day variation.
  bool get isClear =>
      isMeaningful &&
      separation.abs() >= _clearSeparation &&
      delta.abs() >= BaselineMetric.minimumSpreadOf(metric);
}

/// Relates one metric to another across days, and measures what a tag does.
class CorrelationEngine {
  const CorrelationEngine();

  /// Correlates [yMetric] on each day against [xMetric] on the *previous*
  /// day when [lagDays] is 1 — which is how "late bedtime hurts tomorrow's
  /// HRV" is actually asked. Pass [today] to leave out its unfinished totals.
  MetricPair correlate(
    List<DailyMetrics> history,
    String xMetric,
    String yMetric, {
    int lagDays = 0,
    DateTime? today,
  }) {
    if (lagDays < 0) throw ArgumentError.value(lagDays, 'lagDays');
    DateTime dayKey(DateTime d) => DateTime(d.year, d.month, d.day);
    final byDay = {for (final day in history) dayKey(day.date): day};
    final sorted = byDay.keys.toList()..sort();
    final points = <({double x, double y})>[];
    for (final date in sorted) {
      final previous = DateTime(date.year, date.month, date.day - lagDays);
      double? valueOn(DateTime day, String metric) => today == null
          ? byDay[day]?.metric(metric)
          : byDay[day]?.settledMetric(metric, today: today);
      final x = valueOn(previous, xMetric);
      final y = valueOn(date, yMetric);
      if (x == null || y == null || !x.isFinite || !y.isFinite) continue;
      points.add((x: x, y: y));
    }

    return MetricPair(
      xMetric: xMetric,
      yMetric: yMetric,
      coefficient: _pearson(points),
      rankCoefficient: _pearson(_ranked(points)),
      sampleCount: points.length,
      points: points,
    );
  }

  /// [points] with each coordinate replaced by its rank, ties sharing one.
  static List<({double x, double y})> _ranked(
    List<({double x, double y})> points,
  ) {
    List<double> ranks(List<double> values) {
      final order = List.generate(values.length, (i) => i)
        ..sort((a, b) => values[a].compareTo(values[b]));
      final result = List.filled(values.length, 0.0);
      for (var from = 0; from < order.length;) {
        var to = from;
        while (to + 1 < order.length &&
            values[order[to + 1]] == values[order[from]]) {
          to++;
        }
        for (var i = from; i <= to; i++) {
          result[order[i]] = (from + to) / 2;
        }
        from = to + 1;
      }
      return result;
    }

    final x = ranks([for (final point in points) point.x]);
    final y = ranks([for (final point in points) point.y]);
    return [for (var i = 0; i < points.length; i++) (x: x[i], y: y[i])];
  }

  double _pearson(List<({double x, double y})> points) {
    if (points.length < 3) return 0;
    final n = points.length;
    final meanX = points.map((p) => p.x).reduce((a, b) => a + b) / n;
    final meanY = points.map((p) => p.y).reduce((a, b) => a + b) / n;

    var covariance = 0.0;
    var varianceX = 0.0;
    var varianceY = 0.0;
    for (final point in points) {
      final dx = point.x - meanX;
      final dy = point.y - meanY;
      covariance += dx * dy;
      varianceX += dx * dx;
      varianceY += dy * dy;
    }
    if (varianceX <= 0 || varianceY <= 0) return 0;
    return covariance / math.sqrt(varianceX * varianceY);
  }

  /// Compares the days in [taggedDays] against the rest. Those are the days
  /// whose record [tag] could have affected, which for anything done in the
  /// evening is the next one: a night is filed under the morning it ends.
  TagImpact? tagImpact({
    required List<DailyMetrics> history,
    required String metric,
    required String tag,
    required Set<DateTime> taggedDays,
  }) {
    final withTag = <double>[];
    final withoutTag = <double>[];

    for (final day in history) {
      final value = day.metric(metric);
      if (value == null || !value.isFinite) continue;
      final key = DateTime(day.date.year, day.date.month, day.date.day);
      if (taggedDays.contains(key)) {
        withTag.add(value);
      } else {
        withoutTag.add(value);
      }
    }

    if (withTag.isEmpty || withoutTag.isEmpty) return null;

    return TagImpact(
      tag: tag,
      metric: metric,
      withTag: RobustStats.median(withTag)!,
      withoutTag: RobustStats.median(withoutTag)!,
      separation: RobustStats.separation(
        withTag,
        withoutTag,
        floor: BaselineMetric.minimumSpreadOf(metric),
      ),
      taggedDays: withTag.length,
      untaggedDays: withoutTag.length,
    );
  }
}
