import 'package:ring_companion/features/home/recovery_check_in_card.dart';
import 'package:ring_companion/core/widgets/ring_connection_banner.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/entrance.dart';
import 'package:ring_companion/core/widgets/page_heading.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:ring_companion/core/widgets/metric_tile.dart';
import 'package:ring_companion/core/widgets/ring_glyph.dart';
import 'package:ring_companion/core/widgets/series_chart.dart';
import 'package:ring_companion/core/widgets/sparkline.dart';
import 'package:ring_companion/core/widgets/workout_icon.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/day_brief.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
import 'package:ring_companion/features/activity/workout_sheet.dart';
import 'package:ring_companion/features/body/body_screen.dart';
import 'package:ring_companion/features/home/pillar_card.dart';
import 'package:flutter/material.dart';
import 'home_layout.dart';
import 'connection_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Measurements stay visible while the ring syncs. Guidance and device
/// controls each have their own tab.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final today = ref.watch(todayDateProvider);
    // Keep freshness labels current even when the screen stays open.
    ref.watch(minuteClockProvider);
    final repository = ref.watch(ringRepositoryProvider);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final metricsState = ref.watch(dailyMetricsProvider(today));
    final metrics = metricsState.value;
    final baselines = ref.watch(baselinesProvider(today)).value ?? const {};
    final profile = ref.watch(userProfileProvider).value ?? const UserProfile();
    final strain = ref.watch(strainReportProvider).value;
    final pendingWorkouts =
        ref.watch(pendingWorkoutsProvider).value ?? const [];
    final activeWorkout = ref.watch(activeWorkoutProvider).value;
    final layout = ref.watch(homeLayoutProvider).value ?? const HomeLayout();
    final restMode =
        ref.watch(routineSettingsProvider).value?['restMode'] == true;
    final movementGoal =
        ref.watch(movementGoalProvider).value?.steps ?? profile.stepGoal;
    final session = metrics?.sleep;
    final sleepSyncPending = ref.watch(sleepSyncPendingProvider);
    final resting = metrics?.restingHeartRate?.round();
    final latestHeart = metrics?.heartRateSamples.lastOrNull;
    final steps = metrics?.activityIntervals.isNotEmpty == true
        ? metrics?.steps
        : null;

    Widget card(HomeMetric metric, bool compact) {
      final size = compact ? 30.0 : 36.0;
      return switch (metric) {
        HomeMetric.sleep => PillarCard(
          compact: compact,
          glyph: RingGlyphKind.sleep,
          label: 'Sleep',
          color: colors.sleep,
          figure: AnimatedSleepDuration(
            minutes: session?.asleepMinutes,
            size: size,
          ),
          caption: sleepSyncPending
              ? session == null
                    ? 'Checking ring for sleep…'
                    : 'Saved sleep · updating from ring…'
              : DayBrief.sleepCaption(
                  session,
                  goalMinutes: profile.sleepGoalMinutes,
                  baseline: baselines[BaselineMetric.sleepDuration],
                ),
          visual: session == null ? null : _NightStrip(session: session),
          onTap: () => context.push(AppRoutes.sleep(today)),
        ),
        HomeMetric.heart => PillarCard(
          compact: compact,
          glyph: RingGlyphKind.heart,
          label: 'Heart rate',
          color: colors.alert,
          figure: HeroFigure.value(
            (latestHeart?.bpm ?? resting)?.toString(),
            unit: 'bpm',
            size: size,
          ),
          caption: latestHeart == null
              ? DayBrief.heartCaption(
                  resting,
                  baseline: baselines[BaselineMetric.restingHeartRate],
                  nightSamples: metrics?.nightHeartRateSamples ?? 0,
                )
              : 'Latest · ${Format.time(latestHeart.timestamp)}'
                    '${resting == null ? '' : '\n$resting bpm resting'}',
          visual: _HeartTrace.fits(metrics)
              ? _HeartTrace(metrics: metrics!)
              : null,
          onTap: () => context.push(AppRoutes.heart(today)),
        ),
        HomeMetric.activity => PillarCard(
          compact: compact,
          glyph: RingGlyphKind.activity,
          label: 'Activity',
          color: colors.activity,
          figure: HeroFigure.value(
            steps == null ? null : Format.count(steps),
            unit: compact ? null : 'steps',
            size: size,
          ),
          caption: restMode
              ? 'Rest mode · no step target'
              : DayBrief.activityCaption(
                  steps ?? 0,
                  goal: movementGoal,
                  isToday: true,
                ),
          visual: steps == null || restMode
              ? null
              : GoalBar(
                  progress: movementGoal > 0 ? steps / movementGoal : 0,
                  color: colors.activity,
                  height: 6,
                ),
          action: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: colors.activity,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 48),
            ),
            onPressed: () => context.push(AppRoutes.workout),
            icon: Icon(
              activeWorkout == null
                  ? Icons.play_arrow_rounded
                  : Icons.fitness_center,
              size: 18,
            ),
            label: Text(
              activeWorkout == null ? 'Start workout' : 'Return to workout',
            ),
          ),
          onTap: () => context.push(AppRoutes.activity(today)),
        ),
      };
    }

    return AppScreen(
      title: 'Today',
      showHeader: false,
      onRefresh: () => repository.syncNow(),
      slivers: [
        ScreenContent(
          children: [
            PageHeading(
              'Today',
              subtitle: '${Format.weekday(today)}, ${Format.dayMonth(today)}',
              trailing: IconButton(
                tooltip: 'Customize Today',
                onPressed: () => showHomeLayoutSheet(context, layout),
                icon: const Icon(Icons.tune_rounded),
              ),
            ),
            const RecoveryCheckInCard(),
            const Gap(16),
            if (!status.isPaired) ...[_PairPrompt(), const Gap(16)],
            // Offline status stays in the page flow, separate from sync progress.
            const RingConnectionStatus(),
            ConnectionCard(status: status),
            if (status.isPaired &&
                status.isConnected &&
                (status.sync.isRunning ||
                    status.errorMessage != null ||
                    status.sync.error != null))
              const Gap(12),
            DataStatus(
              value: metricsState,
              label: 'readings',
              onRetry: () => ref.invalidate(dailyMetricsProvider(today)),
            ),
            if (metricsState.hasValue) ...[
              if (session != null) ...[
                Entrance(
                  child: DashboardPanel(
                    accent: colors.accent,
                    ambient: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your daily overview',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.accent,
                          ),
                        ),
                        const Gap(10),
                        Text(
                          'Last night’s sleep',
                          style: theme.textTheme.titleLarge,
                        ),
                        const Gap(6),
                        Text(
                          DayBrief.sleepSentence(
                            session,
                            goalMinutes: profile.sleepGoalMinutes,
                            baseline: baselines[BaselineMetric.sleepDuration],
                          ),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.inkMuted,
                          ),
                        ),
                        if (status.sync.finishedAt != null) ...[
                          const Gap(14),
                          Text(
                            'Last synced ${Format.time(status.sync.finishedAt!)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const Gap(12),
              ],
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns =
                      MediaQuery.textScalerOf(context).scale(1) > 1.2 ||
                          constraints.maxWidth < 300
                      ? 1
                      : constraints.maxWidth >= 720
                      ? 3
                      : 2;
                  // Each row sizes to its tallest card, including wrapped
                  // captions and missing readings, without fixed card heights.
                  return Column(
                    children: [
                      for (
                        var start = 0;
                        start < layout.order.length;
                        start += columns
                      ) ...[
                        if (start > 0) const Gap(12),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (
                                var i = start;
                                i < start + columns && i < layout.order.length;
                                i++
                              ) ...[
                                if (i > start) const SizedBox(width: 12),
                                Expanded(
                                  key: ValueKey(layout.order[i]),
                                  child: card(
                                    layout.order[i],
                                    columns > 1 &&
                                        !(columns == 2 &&
                                            start == layout.order.length - 1),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
              if (layout.showBody &&
                  metrics != null &&
                  (metrics.skinTemperature != null ||
                      metrics.averageHrv != null ||
                      metrics.averageStress != null ||
                      metrics.spO2Samples.isNotEmpty)) ...[
                const Gap(28),
                Text('Body readings', style: theme.textTheme.titleMedium),
                const Gap(16),
                DashboardPanel(
                  child: StatGrid(
                    columns: MediaQuery.textScalerOf(context).scale(1) > 1.2
                        ? 1
                        : 2,
                    children: [
                      if (metrics.skinTemperature != null)
                        MetricTile(
                          label: 'Skin temperature',
                          value: metrics.skinTemperature!.toStringAsFixed(1),
                          unit: '°C',
                          detail: 'Overnight average',
                          onTap: () => context.push(
                            AppRoutes.heart(today, signal: 'temperature'),
                          ),
                        ),
                      if (metrics.averageHrv != null)
                        MetricTile(
                          label: 'Ring HRV',
                          value: metrics.averageHrv!.round().toString(),
                          detail: 'Ring-reported index',
                          onTap: () => context.push(
                            AppRoutes.heart(today, signal: 'hrv'),
                          ),
                        ),
                      if (metrics.spO2Samples.isNotEmpty)
                        MetricTile(
                          label: 'Oxygen range',
                          value:
                              '${metrics.spO2Samples.map((s) => s.min).reduce((a, b) => a < b ? a : b)}–'
                              '${metrics.spO2Samples.map((s) => s.max).reduce((a, b) => a > b ? a : b)}',
                          unit: '%',
                          detail: 'Reported hourly ranges',
                          onTap: () => context.push(
                            AppRoutes.heart(today, signal: 'oxygen'),
                          ),
                        ),
                      if (metrics.averageStress != null)
                        MetricTile(
                          label: 'Ring stress',
                          value: metrics.averageStress!.round().toString(),
                          detail: 'Ring-reported index',
                          onTap: () => context.push(
                            AppRoutes.heart(today, signal: 'stress'),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
            if (strain != null && strain.isNotable) ...[
              const Gap(24),
              _BodyWatch(report: strain),
            ],
            if (pendingWorkouts.isNotEmpty) ...[
              const Gap(24),
              _WorkoutAsk(
                workout: pendingWorkouts.first,
                more: pendingWorkouts.length - 1,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PairPrompt extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    radius: 16,
    child: Material(
      color: Colors.transparent,
      child: ListTile(
        leading: const Icon(Icons.add_circle_outline),
        title: const Text('Pair your ring'),
        subtitle: const Text('Start recording sleep, heart rate and activity'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(AppRoutes.pairing),
      ),
    ),
  );
}

/// The strain watch's verdict, set under the summary when the last few
/// nights have been off your usual, or are just settling back.
class _BodyWatch extends StatelessWidget {
  const _BodyWatch({required this.report});

  final StrainReport report;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final accent = BodyScreen.accentFor(colors, report.level);

    return InkWell(
      onTap: () {
        Haptics.tap();
        context.push(AppRoutes.body);
      },
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        // Ruled down the left like a [Notice], for the same reason: this is
        // a conclusion, and should read as one rather than as another card.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 2,
                margin: const EdgeInsets.only(right: 16, top: 2, bottom: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2, right: 11),
                child: Icon(Icons.thermostat_outlined, size: 18, color: accent),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(report.headline, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      report.caption,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: colors.inkFaint),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks what a session the app found was, so that it can learn.
class _WorkoutAsk extends StatelessWidget {
  const _WorkoutAsk({required this.workout, required this.more});

  final DetectedWorkout workout;

  /// How many others are waiting behind this one.
  final int more;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final confident = (workout.confidence ?? 0) >= 0.55;

    return InkWell(
      onTap: () {
        Haptics.tap();
        showWorkoutSheet(context, workout);
      },
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 2,
                margin: const EdgeInsets.only(right: 16, top: 2, bottom: 2),
                decoration: BoxDecoration(
                  color: colors.awake.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2, right: 11),
                child: Icon(workout.kind.icon, size: 18, color: colors.awake),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      confident
                          ? 'Was that ${workout.kind.label.toLowerCase()}?'
                          : 'What was that?',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${DayPager.labelFor(workout.start)} '
                      '${Format.time(workout.start)} · '
                      '${Format.duration(workout.duration.inMinutes)}'
                      '${more > 0 ? ' · $more more to name' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: colors.inkFaint),
            ],
          ),
        ),
      ),
    );
  }
}

/// Last night's stages in the order they happened, as one thin strip.
class _NightStrip extends StatelessWidget {
  const _NightStrip({required this.session});

  final SleepSession session;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Color colorFor(SleepStage stage) => switch (stage) {
      SleepStage.deep => colors.deep,
      SleepStage.light => colors.light,
      SleepStage.rem => colors.rem,
      SleepStage.awake => colors.awake,
      SleepStage.unknown => colors.inkFaint,
    };

    return ExcludeSemantics(
      child: StageBar(
        height: 8,
        segments: [
          for (final segment in session.segments)
            (color: colorFor(segment.stage), minutes: segment.minutes),
        ],
      ),
    );
  }
}

/// The day's heart rate so far, as a line with no axes.
class _HeartTrace extends StatelessWidget {
  const _HeartTrace({required this.metrics});

  final DailyMetrics metrics;

  static bool fits(DailyMetrics? metrics) =>
      metrics != null && metrics.heartRateSamples.length >= 2;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Sparkline(
        values: [
          for (final sample in metrics.heartRateSamples) sample.bpm.toDouble(),
        ],
        color: context.colors.alert,
        baseline: metrics.restingHeartRate,
        height: 32,
      ),
    );
  }
}
