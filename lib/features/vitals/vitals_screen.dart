import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/widgets/metric_tile.dart';
import 'package:ring_companion/core/widgets/page_heading.dart';
import 'package:ring_companion/core/widgets/ring_connection_banner.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/ring_status.dart';

/// Every reading the ring records, in a fixed order and always listed.
///
/// Today leads with what matters now and leaves out what is missing. This is
/// the place to look a figure up, so a metric without a reading keeps its cell.
class VitalsScreen extends ConsumerWidget {
  const VitalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayDateProvider);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final metricsState = ref.watch(dailyMetricsProvider(today));
    final metrics = metricsState.value;
    final baselines = ref.watch(baselinesProvider(today)).value ?? const {};
    final latestHeart = metrics?.heartRateSamples.lastOrNull;
    final oxygen = metrics?.spO2Range;
    final activity = metrics?.activityIntervals.isNotEmpty == true
        ? metrics
        : null;

    String? usual(String metric, String Function(double) format) {
      final baseline = baselines[metric];
      return baseline == null || !baseline.isUsable
          ? null
          : 'Usual ${format(baseline.typical)}';
    }

    void openSleep() => context.push(AppRoutes.sleep(today));
    void openHeart([String? signal]) =>
        context.push(AppRoutes.heart(today, signal: signal));
    void openActivity() => context.push(AppRoutes.activity(today));

    /// An overnight figure read against the wearer's own typical night.
    Widget overnight(
      String metric, {
      required String label,
      required VoidCallback onTap,
      String? unit,
      String Function(double)? format,
    }) {
      final show = format ?? (double value) => value.round().toString();
      final value = metrics?.metric(metric);
      return MetricTile(
        label: label,
        value: value == null ? null : show(value),
        unit: unit,
        detail: usual(metric, show),
        onTap: onTap,
      );
    }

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
                    onTap: openSleep,
                  ),
                  overnight(
                    BaselineMetric.sleepEfficiency,
                    label: 'Efficiency',
                    unit: '%',
                    onTap: openSleep,
                  ),
                  overnight(
                    BaselineMetric.deepShare,
                    label: 'Deep sleep',
                    unit: '%',
                    onTap: openSleep,
                  ),
                  overnight(
                    BaselineMetric.remShare,
                    label: 'REM sleep',
                    unit: '%',
                    onTap: openSleep,
                  ),
                ],
              ),
              const Gap.section(),
              _MetricGroup(
                title: 'Heart',
                children: [
                  MetricTile(
                    label: 'Heart rate',
                    value: latestHeart?.bpm.toString(),
                    unit: 'bpm',
                    detail: latestHeart == null
                        ? null
                        : 'Latest · ${Format.time(latestHeart.timestamp)}',
                    onTap: openHeart,
                  ),
                  overnight(
                    BaselineMetric.restingHeartRate,
                    label: 'Resting rate',
                    unit: 'bpm',
                    onTap: openHeart,
                  ),
                  overnight(
                    BaselineMetric.hrv,
                    label: 'HRV',
                    onTap: () => openHeart('hrv'),
                  ),
                  overnight(
                    BaselineMetric.heartRateDip,
                    label: 'Overnight dip',
                    unit: '%',
                    onTap: openHeart,
                  ),
                ],
              ),
              const Gap.section(),
              _MetricGroup(
                title: 'Activity',
                children: [
                  MetricTile(
                    label: 'Steps',
                    value: activity == null
                        ? null
                        : Format.count(activity.steps),
                    onTap: openActivity,
                  ),
                  MetricTile(
                    label: 'Active time',
                    value: activity == null
                        ? null
                        : Format.duration(activity.activeMinutes),
                    onTap: openActivity,
                  ),
                  MetricTile(
                    label: 'Distance',
                    value: activity == null
                        ? null
                        : Format.distance(activity.distanceMeters),
                    onTap: openActivity,
                  ),
                  MetricTile(
                    label: 'Calories',
                    value: activity == null
                        ? null
                        : Format.count(activity.calories),
                    unit: 'kcal',
                    onTap: openActivity,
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
                    onTap: () => openHeart('temperature'),
                  ),
                  MetricTile(
                    label: 'Oxygen range',
                    value: oxygen == null
                        ? null
                        : '${oxygen.low}–${oxygen.high}',
                    unit: '%',
                    detail: oxygen == null ? null : 'Low to high',
                    onTap: () => openHeart('oxygen'),
                  ),
                  MetricTile(
                    label: 'Ring stress',
                    value: metrics?.averageStress?.round().toString(),
                    detail: metrics?.averageStress == null
                        ? null
                        : 'From your ring',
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
