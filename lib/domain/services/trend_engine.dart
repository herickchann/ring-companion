import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/services/robust_stats.dart';

/// How far back Trends looks, and which stretch it compares with which.
enum TrendPeriod {
  week(days: 7, recentDays: 7, referenceDays: 28),
  month(days: 30, recentDays: 30, referenceDays: 30),
  quarter(days: 90, recentDays: 30, referenceDays: 60);

  const TrendPeriod({
    required this.days,
    required this.recentDays,
    required this.referenceDays,
  });

  /// Days charted.
  final int days;

  /// The latest days, and the ones before them they are compared with.
  final int recentDays;
  final int referenceDays;

  /// Days of history both of those need.
  int get historyDays => recentDays + referenceDays;

  String get label => switch (this) {
    week => 'Week',
    month => 'Month',
    quarter => '3 months',
  };

  String get referenceLabel => switch (this) {
    week => 'the 4 weeks before',
    month => 'the 30 days before',
    quarter => 'the 60 days before',
  };
}

/// One metric over a period: where it is now, and whether it has moved.
class MetricTrend {
  const MetricTrend({
    required this.metric,
    required this.values,
    required this.latest,
    required this.latestDay,
    required this.typical,
    required this.usual,
    required this.separation,
  });

  final String metric;

  /// The charted days, oldest first. Null for a day without a reading.
  final List<double?> values;
  final double latest;
  final DateTime latestDay;

  /// Median of the recent days, or of the charted days while too few of them
  /// are recent.
  final double typical;

  /// Median of the days before. Null when either side has too few readings.
  final double? usual;

  /// The change in standard errors. See [RobustStats.separation].
  final double separation;

  double? get change => usual == null ? null : typical - usual!;

  /// Ten metrics are read at once, so the bar is above the customary two.
  static const _clearSeparation = 2.5;

  /// Whether the change is both large enough to matter and larger than
  /// ordinary day-to-day variation would produce.
  bool get isClear =>
      change != null &&
      change!.abs() >= _minimumChange(metric) &&
      separation.abs() >= _clearSeparation;

  /// Whether a clear change is welcome. Null when neither direction is.
  bool? get isWelcome {
    final higherIsBetter = BaselineMetric.higherIsBetter(metric);
    return higherIsBetter == null || change == null
        ? null
        : (change! > 0) == higherIsBetter;
  }

  /// Finger temperature follows the bedroom by a tenth or two, so a season
  /// alone would otherwise count as a change.
  static double _minimumChange(String metric) => switch (metric) {
    BaselineMetric.skinTemperature => 0.2,
    _ => BaselineMetric.minimumSpreadOf(metric),
  };
}

/// Reads each metric's recent days against the ones before them.
class TrendEngine {
  const TrendEngine();

  /// A line needs a shape to show; two points is not a trend.
  static const minimumReadings = 3;

  /// Fewer reference days than this do not describe a usual.
  static const _minimumReference = 7;

  /// Null when the charted days hold too few readings to draw.
  ///
  /// [unwellDays] stay on the chart but out of the reference, as they do in
  /// every other personal baseline.
  MetricTrend? read(
    String metric,
    List<DailyMetrics> history, {
    required TrendPeriod period,
    required DateTime today,
    Set<DateTime> unwellDays = const {},
  }) {
    final byDay = <DateTime, double>{};
    for (final day in history) {
      final value = day.settledMetric(metric, today: today);
      if (value != null && value.isFinite) byDay[startOfDay(day.date)] = value;
    }
    DateTime daysAgo(int count) =>
        DateTime(today.year, today.month, today.day - count);

    final charted = [
      for (var ago = period.days - 1; ago >= 0; ago--) daysAgo(ago),
    ];
    final values = [for (final day in charted) byDay[day]];
    final present = values.whereType<double>().toList();
    if (present.length < minimumReadings) return null;

    final recent = [
      for (var ago = 0; ago < period.recentDays; ago++) ?byDay[daysAgo(ago)],
    ];
    final reference = [
      for (var ago = period.recentDays; ago < period.historyDays; ago++)
        if (!unwellDays.contains(daysAgo(ago))) ?byDay[daysAgo(ago)],
    ];
    final minimumRecent = period.recentDays <= 7 ? 4 : 7;
    final comparable =
        recent.length >= minimumRecent && reference.length >= _minimumReference;

    return MetricTrend(
      metric: metric,
      values: values,
      latest: present.last,
      latestDay: charted.lastWhere(byDay.containsKey),
      typical: RobustStats.median(
        recent.length >= minimumReadings ? recent : present,
      )!,
      usual: comparable ? RobustStats.median(reference) : null,
      separation: comparable
          ? RobustStats.separation(
              recent,
              reference,
              floor: BaselineMetric.minimumSpreadOf(metric),
            )
          : 0,
    );
  }
}
