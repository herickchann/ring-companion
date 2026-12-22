import 'dart:math' as math;

import 'package:ring_companion/domain/models/daily_metrics.dart';

/// One reading across a run of consecutive days, oldest first.
///
/// A day without a reading stays in the run as null, so the days keep their
/// places when drawn and an average is never taken over days nobody measured.
class MetricSeries {
  const MetricSeries(this.values);

  /// Reads [days] days out of [history], which is newest first as
  /// `historyProvider` returns it. [skip] steps back past the latest days, to
  /// read the stretch before them.
  factory MetricSeries.from(
    List<DailyMetrics> history, {
    required double? Function(DailyMetrics day) read,
    required int days,
    int skip = 0,
  }) => MetricSeries([
    for (final day in history.skip(skip).take(days).toList().reversed)
      read(day),
  ]);

  /// Days an average needs before it describes the stretch rather than one
  /// or two of its days.
  static const minimumDays = 3;

  final List<double?> values;

  Iterable<double> get _recorded => values.whereType<double>();

  int get recordedDays => _recorded.length;

  /// Null until [minimumDays] days have a reading.
  double? get average => recordedDays < minimumDays
      ? null
      : _recorded.reduce((a, b) => a + b) / recordedDays;

  double? get low => recordedDays == 0 ? null : _recorded.reduce(math.min);

  double? get high => recordedDays == 0 ? null : _recorded.reduce(math.max);

  /// This stretch's average less [earlier]'s, when both have one.
  double? changeFrom(MetricSeries earlier) {
    final now = average;
    final before = earlier.average;
    return now == null || before == null ? null : now - before;
  }
}
