import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/app_segmented_control.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/widgets/metric_tile.dart';
import 'package:ring_companion/core/widgets/page_heading.dart';
import 'package:ring_companion/core/widgets/ring_connection_banner.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/services/period_summary.dart';
import 'package:ring_companion/domain/services/trend_engine.dart';

/// What the figures on Vitals stand for: today's readings, or a daily
/// average over the days leading up to today.
enum VitalsPeriod {
  today('Today', 7),
  week('Week', 7),
  month('Month', 30);

  const VitalsPeriod(this.label, this.days);

  final String label;

  /// Days drawn under each figure, and averaged when [isAverage].
  final int days;

  bool get isAverage => this != today;

  String get caption => switch (this) {
    today => 'Today’s readings, each over its last 7 days',
    week => 'Daily averages over the last 7 days',
    month => 'Daily averages over the last 30 days',
  };
}

/// Every reading the ring records, in a fixed order and always listed.
///
/// Today leads with what matters now and leaves out what is missing. This is
/// the place to look a figure up, so a metric without a reading keeps its
/// cell, and the same table answers for the week and the month.
class VitalsScreen extends ConsumerStatefulWidget {
  const VitalsScreen({super.key});

  @override
  ConsumerState<VitalsScreen> createState() => _VitalsScreenState();
}

class _VitalsScreenState extends ConsumerState<VitalsScreen> {
  VitalsPeriod _period = VitalsPeriod.today;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final period = _period;
    final today = ref.watch(todayDateProvider);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final metricsState = ref.watch(dailyMetricsProvider(today));
    final metrics = metricsState.value;
    final baselines = ref.watch(baselinesProvider(today)).value ?? const {};
    // The stretch Trends opens on, so the two tabs share one load.
    final history =
        ref.watch(historyProvider(TrendPeriod.month.historyDays)).value ??
        const <DailyMetrics>[];
    final latestHeart = metrics?.heartRateSamples.lastOrNull;
    final oxygen = metrics?.spO2Range;
    final activity = metrics?.activityIntervals.isNotEmpty == true
        ? metrics
        : null;

    void openSleep() => context.push(AppRoutes.sleep(today));
    void openHeart([String? signal]) =>
        context.push(AppRoutes.heart(today, signal: signal));
    void openActivity() => context.push(AppRoutes.activity(today));

    /// One cell. [todayValue] is what the day itself reads; [read] is the
    /// same reading taken from any day, for the line and the averages.
    Widget tile({
      required String label,
      required String? todayValue,
      required double? Function(DailyMetrics day) read,
      required Color color,
      required VoidCallback onTap,
      String Function(double value) format = _whole,
      String? unit,
      String? todayDetail,
      String? averageLabel,
      bool accumulates = false,
    }) {
      final series = MetricSeries.from(
        history,
        read: read,
        days: period.days,
        // An average of whole days leaves out the one still being counted.
        skip: period.isAverage && accumulates ? 1 : 0,
      );
      final average = series.average;
      final low = series.low;
      final high = series.high;
      return MetricTile(
        label: period.isAverage ? averageLabel ?? label : label,
        value: !period.isAverage
            ? todayValue
            : average == null
            ? null
            : format(average),
        unit: unit,
        detail: !period.isAverage
            ? todayDetail
            : average == null
            ? null
            : format(low!) == format(high!)
            ? 'Steady'
            : 'From ${format(low)} to ${format(high)}',
        spark: series.values,
        sparkReplay: period,
        accent: color,
        onTap: onTap,
      );
    }

    /// An overnight figure read against the wearer's own typical night.
    Widget overnight(
      String metric, {
      required String label,
      required Color color,
      required VoidCallback onTap,
      String? unit,
      String Function(double value) format = _whole,
    }) {
      final value = metrics?.metric(metric);
      final baseline = baselines[metric];
      return tile(
        label: label,
        todayValue: value == null ? null : format(value),
        todayDetail: baseline == null || !baseline.isUsable
            ? null
            : 'Usual ${format(baseline.typical)}',
        read: (day) => day.metric(metric),
        format: format,
        unit: unit,
        color: color,
        onTap: onTap,
      );
    }

    /// A running total, which a day only has once the ring was worn for it.
    Widget total({
      required String label,
      required String? todayValue,
      required int Function(DailyMetrics day) read,
      String Function(double value) format = _whole,
      String? unit,
    }) => tile(
      label: label,
      todayValue: todayValue,
      read: (day) => day.activityIntervals.isEmpty || !day.wasWornThroughDay
          ? null
          : read(day).toDouble(),
      format: format,
      unit: unit,
      color: colors.activity,
      accumulates: true,
      onTap: openActivity,
    );

    return AppScreen(
      title: 'Vitals',
      onRefresh: () => ref.read(ringRepositoryProvider).syncNow(),
      slivers: [
        ScreenContent(
          children: [
            PageHeading(
              'Vitals',
              subtitle: '${Format.weekday(today)}, ${Format.dayMonth(today)}',
              trailing: const RingShortcut(),
            ),
            AppSegmentedControl<VitalsPeriod>(
              segments: [
                for (final option in VitalsPeriod.values)
                  ButtonSegment(value: option, label: Text(option.label)),
              ],
              selected: {period},
              onSelectionChanged: (selection) =>
                  setState(() => _period = selection.first),
            ),
            const Gap.tight(),
            AnimatedSwitcher(
              duration: Motion.scaled(context, Motion.quick),
              layoutBuilder: (current, previous) => Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [...previous, ?current],
              ),
              child: Text(
                period.caption,
                key: ValueKey(period),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const Gap(),
            DataStatus(
              value: metricsState,
              label: 'readings',
              onRetry: () => ref.invalidate(dailyMetricsProvider(today)),
            ),
            if (metricsState.hasValue) ...[
              _MetricGroup(
                title: 'Sleep',
                children: [
                  overnight(
                    BaselineMetric.sleepDuration,
                    label: 'Asleep',
                    format: (value) => Format.duration(value.round()),
                    color: colors.sleep,
                    onTap: openSleep,
                  ),
                  overnight(
                    BaselineMetric.sleepEfficiency,
                    label: 'Efficiency',
                    unit: '%',
                    color: colors.sleep,
                    onTap: openSleep,
                  ),
                  overnight(
                    BaselineMetric.deepShare,
                    label: 'Deep sleep',
                    unit: '%',
                    color: colors.sleep,
                    onTap: openSleep,
                  ),
                  overnight(
                    BaselineMetric.remShare,
                    label: 'REM sleep',
                    unit: '%',
                    color: colors.sleep,
                    onTap: openSleep,
                  ),
                ],
              ),
              const Gap.section(),
              _MetricGroup(
                title: 'Heart',
                children: [
                  tile(
                    label: 'Heart rate',
                    averageLabel: 'Average rate',
                    todayValue: latestHeart?.bpm.toString(),
                    todayDetail: latestHeart == null
                        ? null
                        : 'Latest · ${Format.time(latestHeart.timestamp)}',
                    read: (day) => day.averageHeartRate,
                    unit: 'bpm',
                    color: colors.alert,
                    onTap: openHeart,
                  ),
                  overnight(
                    BaselineMetric.restingHeartRate,
                    label: 'Resting rate',
                    unit: 'bpm',
                    color: colors.alert,
                    onTap: openHeart,
                  ),
                  overnight(
                    BaselineMetric.hrv,
                    label: 'HRV',
                    color: colors.alert,
                    onTap: () => openHeart('hrv'),
                  ),
                  overnight(
                    BaselineMetric.heartRateDip,
                    label: 'Overnight dip',
                    unit: '%',
                    color: colors.alert,
                    onTap: openHeart,
                  ),
                ],
              ),
              const Gap.section(),
              _MetricGroup(
                title: 'Activity',
                children: [
                  total(
                    label: 'Steps',
                    todayValue: activity == null
                        ? null
                        : Format.count(activity.steps),
                    read: (day) => day.steps,
                    format: (value) => Format.count(value.round()),
                  ),
                  total(
                    label: 'Active time',
                    todayValue: activity == null
                        ? null
                        : Format.duration(activity.activeMinutes),
                    read: (day) => day.activeMinutes,
                    format: (value) => Format.duration(value.round()),
                  ),
                  total(
                    label: 'Distance',
                    todayValue: activity == null
                        ? null
                        : Format.distance(activity.distanceMeters),
                    read: (day) => day.distanceMeters,
                    format: (value) => Format.distance(value.round()),
                  ),
                  total(
                    label: 'Calories',
                    todayValue: activity == null
                        ? null
                        : Format.count(activity.calories),
                    read: (day) => day.calories,
                    format: (value) => Format.count(value.round()),
                    unit: 'kcal',
                  ),
                ],
              ),
              const Gap.section(),
              _MetricGroup(
                title: 'Body',
                children: [
                  overnight(
                    BaselineMetric.skinTemperature,
                    label: 'Skin temperature',
                    unit: '°C',
                    format: (value) => value.toStringAsFixed(1),
                    color: colors.vitals,
                    onTap: () => openHeart('temperature'),
                  ),
                  tile(
                    label: 'Oxygen range',
                    averageLabel: 'Blood oxygen',
                    todayValue: oxygen == null
                        ? null
                        : '${oxygen.low}–${oxygen.high}',
                    todayDetail: oxygen == null ? null : 'Low to high',
                    read: (day) => day.averageSpO2,
                    unit: '%',
                    color: colors.vitals,
                    onTap: () => openHeart('oxygen'),
                  ),
                  tile(
                    label: 'Ring stress',
                    todayValue: metrics?.averageStress?.round().toString(),
                    todayDetail: metrics?.averageStress == null
                        ? null
                        : 'From your ring',
                    read: (day) => day.averageStress,
                    color: colors.vitals,
                    accumulates: true,
                    onTap: () => openHeart('stress'),
                  ),
                ],
              ),
            ],
            if (status.isPaired) ...[
              const Gap.section(),
              DashboardPanel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: SettingRow(
                  icon: Icons.favorite_outline,
                  title: 'Spot check',
                  subtitle: 'Measure heart rate or blood oxygen now',
                  onTap: () => context.push(AppRoutes.spotCheck),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

String _whole(double value) => value.round().toString();

class _MetricGroup extends StatelessWidget {
  const _MetricGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeader(title),
      DashboardPanel(
        child: StatGrid(
          columns: MediaQuery.textScalerOf(context).scale(1) > 1.2 ? 1 : 2,
          children: children,
        ),
      ),
    ],
  );
}
