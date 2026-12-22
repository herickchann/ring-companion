import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/metric_tile.dart';
import 'package:ring_companion/core/widgets/mini_bars.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/services/period_summary.dart';

/// The last seven days as three averages, each beside the week before it.
///
/// Today's cards answer "how am I today". This answers the question that
/// follows it, "and is that normal lately", without a trip to Trends. It is
/// left out altogether until at least one of the three has a week to average.
class WeekCard extends ConsumerWidget {
  const WeekCard({super.key});

  static const _days = 7;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final today = ref.watch(todayDateProvider);
    final history = ref.watch(historyProvider(_days * 2)).value;
    if (history == null) return const SizedBox.shrink();

    // A day still being counted is left out of an average of whole days.
    ({MetricSeries week, MetricSeries before}) read(String metric) {
      double? value(DailyMetrics day) =>
          day.settledMetric(metric, today: today);
      return (
        week: MetricSeries.from(history, read: value, days: _days),
        before: MetricSeries.from(
          history,
          read: value,
          days: _days,
          skip: _days,
        ),
      );
    }

    final sleep = read(BaselineMetric.sleepDuration);
    final resting = read(BaselineMetric.restingHeartRate);
    final steps = read(BaselineMetric.steps);
    if (sleep.week.average == null &&
        resting.week.average == null &&
        steps.week.average == null) {
      return const SizedBox.shrink();
    }

    void openTrends() {
      Haptics.tap();
      context.go(AppRoutes.trends);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Gap.section(),
        SectionHeader(
          'This week',
          subtitle: 'Daily averages, against the week before',
          onTap: openTrends,
        ),
        Semantics(
          button: true,
          child: DashboardPanel(
            padding: EdgeInsets.zero,
            child: InkWell(
              onTap: openTrends,
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              child: Padding(
                padding: AppTheme.cardPadding,
                child: StatGrid(
                  columns: 3,
                  children: [
                    _WeekFigure(
                      label: 'Asleep',
                      color: colors.sleep,
                      series: sleep.week,
                      before: sleep.before,
                      format: (value) => Format.duration(value.round()),
                    ),
                    _WeekFigure(
                      label: 'Resting rate',
                      color: colors.alert,
                      series: resting.week,
                      before: resting.before,
                      format: (value) => value.round().toString(),
                      unit: 'bpm',
                    ),
                    _WeekFigure(
                      label: 'Steps',
                      color: colors.activity,
                      series: steps.week,
                      before: steps.before,
                      format: (value) => Format.count(value.round()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WeekFigure extends StatelessWidget {
  const _WeekFigure({
    required this.label,
    required this.color,
    required this.series,
    required this.before,
    required this.format,
    this.unit,
  });

  final String label;
  final Color color;
  final MetricSeries series;
  final MetricSeries before;
  final String Function(double value) format;
  final String? unit;

  /// The change in the figure's own terms: `+12m`, `−2 bpm`, or that there
  /// was none once it is rounded the way the figure is.
  String? get _change {
    final change = series.changeFrom(before);
    if (change == null) return null;
    final size = format(change.abs());
    if (size == format(0)) return 'No change';
    return '${change > 0 ? '+' : '−'}$size${unit == null ? '' : ' $unit'}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final average = series.average;
    final change = _change;

    return Semantics(
      label:
          '$label, ${average == null ? 'not enough days yet' : '${format(average)}${unit == null ? '' : ' $unit'} a day'}'
          '${change == null ? '' : ', $change on the week before'}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: average == null ? '—' : format(average),
                    style: AppTheme.numeral(theme.textTheme.titleLarge)
                        ?.copyWith(
                          color: average == null ? colors.inkFaint : colors.ink,
                        ),
                  ),
                  if (average != null && unit != null)
                    TextSpan(text: ' $unit', style: theme.textTheme.bodySmall),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            MiniBars(values: series.values, color: color),
            const SizedBox(height: 8),
            Text(
              change ?? (average == null ? 'Too few days' : 'First week'),
              style: AppTheme.numeral(
                theme.textTheme.bodySmall,
              )?.copyWith(color: colors.inkFaint),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
