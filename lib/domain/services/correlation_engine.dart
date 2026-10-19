import 'dart:math' as math;

import 'package:ring_companion/domain/models/daily_metrics.dart';

class MetricPair {
  const MetricPair({
    required this.xMetric,
    required this.yMetric,
    required this.coefficient,
    required this.sampleCount,
    required this.points,
  });

  final String xMetric;
  final String yMetric;

  /// Pearson r, from −1 to 1.
  final double coefficient;
  final int sampleCount;
  final List<({double x, double y})> points;

  bool get isMeaningful => sampleCount >= 14 && coefficient.abs() >= 0.35;

  String get strength => switch (coefficient.abs()) {
    >= 0.7 => 'strong',
    >= 0.5 => 'clear',
    >= 0.35 => 'mild',
    _ => 'no meaningful',
  };

  String get direction => coefficient >= 0 ? 'higher' : 'lower';
}

/// Effect of a tag on a metric — the difference between days carrying the tag
/// and days that don't.
class TagImpact {
  const TagImpact({
    required this.tag,
    required this.metric,
    required this.withTagMean,
    required this.withoutTagMean,
    required this.taggedDays,
    required this.untaggedDays,
  });

  final String tag;
  final String metric;
  final double withTagMean;
  final double withoutTagMean;
  final int taggedDays;
  final int untaggedDays;

  double get delta => withTagMean - withoutTagMean;

  /// Below three tagged days there isn't enough to say anything.
  bool get isMeaningful => taggedDays >= 5 && untaggedDays >= 5;

  double get percentChange =>
      withoutTagMean == 0 ? 0 : (delta / withoutTagMean) * 100;
}

/// Relates one metric to another across days, and measures what a tag does.
class CorrelationEngine {
  const CorrelationEngine();

  /// Correlates [yMetric] on each day against [xMetric] on the *previous*
  /// day when [lagDays] is 1 — which is how "late bedtime hurts tomorrow's
  /// HRV" is actually asked.
  MetricPair correlate(
    List<DailyMetrics> history,
    String xMetric,
    String yMetric, {
    int lagDays = 0,
  }) {
    if (lagDays < 0) throw ArgumentError.value(lagDays, 'lagDays');
    DateTime dayKey(DateTime d) => DateTime(d.year, d.month, d.day);
    final byDay = {for (final day in history) dayKey(day.date): day};
    final sorted = byDay.keys.toList()..sort();
    final points = <({double x, double y})>[];
    for (final date in sorted) {
      final previous = DateTime(date.year, date.month, date.day - lagDays);
      final x = byDay[previous]?.metric(xMetric);
      final y = byDay[date]?.metric(yMetric);
      if (x == null || y == null || !x.isFinite || !y.isFinite) continue;
      points.add((x: x, y: y));
    }

    return MetricPair(
      xMetric: xMetric,
      yMetric: yMetric,
      coefficient: _pearson(points),
      sampleCount: points.length,
      points: points,
    );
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

  /// Compares days carrying [tag] against days that don't.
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
      withTagMean: withTag.reduce((a, b) => a + b) / withTag.length,
      withoutTagMean: withoutTag.reduce((a, b) => a + b) / withoutTag.length,
      taggedDays: withTag.length,
      untaggedDays: withoutTag.length,
    );
  }
}
