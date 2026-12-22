import 'package:ring_companion/core/widgets/page_heading.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/features/routine/movement_controls.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/ring_connection_banner.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/experiment_run.dart';
import 'package:ring_companion/domain/models/journal_entry.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/services/insight_engine.dart';
import 'package:ring_companion/domain/services/movement_goal_service.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';
import 'package:ring_companion/features/home/readiness_card.dart';
import 'package:ring_companion/features/routine/insight_card.dart';

/// Interpretation and planning, kept separate from Today's measurements.
class GuidanceScreen extends ConsumerWidget {
  const GuidanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayDateProvider);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final scores = ref.watch(scoresProvider(today));
    final readiness = scores.value
        ?.where((score) => score.kind == ScoreKind.readiness)
        .firstOrNull;
    final insights = ref.watch(dailyInsightsProvider);
    final others = insights.value?.skip(1).take(3).toList() ?? const [];
    final schedule = ref.watch(sleepScheduleProvider).value;
    final journal = ref.watch(journalEntriesProvider).value ?? const [];
    final experiments = ref.watch(experimentRunsProvider).value ?? const [];
    final strain = ref.watch(strainReportProvider).value;
    final movementGoal = ref.watch(movementGoalProvider).value;
    final metrics = ref.watch(todayMetricsProvider).value;

    return AppScreen(
      title: 'Guidance',
      slivers: [
        ScreenContent(
          children: [
            const PageHeading(
              'Guidance',
              subtitle: 'Your next small step',
              trailing: RingShortcut(),
            ),
            if (!status.isPaired)
              EmptyState(
                icon: Icons.add_circle_outline,
                title: 'Build your personal guidance',
                message:
                    'Pair your ring to get suggestions based on your sleep and recovery.',
                action: FilledButton.tonal(
                  onPressed: () => context.push(AppRoutes.pairing),
                  child: const Text('Pair a ring'),
                ),
              )
            else ...[
              DataStatus(
                value: scores,
                label: 'readiness',
                onRetry: () => ref.invalidate(scoresProvider(today)),
              ),
              if (scores.hasValue)
                ReadinessCard(
                  score:
                      readiness ??
                      DailyScore.unavailable(
                        kind: ScoreKind.readiness,
                        date: today,
                        availability: ScoreAvailability.noData,
                      ),
                ),
              DataStatus(
                value: insights,
                label: 'suggestions',
                onRetry: () => ref.invalidate(dailyInsightsProvider),
              ),
              const InsightCard(),
              if (others.isNotEmpty) ...[
                const Gap(12),
                _OtherSuggestions(others),
              ],
              if (insights.value?.isEmpty ?? false) ...[
                const Gap(12),
                Text(
                  'Nothing to flag right now.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ],
            const Gap(12),
            DashboardPanel(
              accent: context.colors.sleep,
              padding: AppTheme.cardListPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your routines',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Gap(4),
                  SettingRow(
                    icon: Icons.bedtime_outlined,
                    title: 'Sleep plan',
                    subtitle: _sleepPlan(schedule),
                    onTap: () => context.push(AppRoutes.schedule),
                  ),
                  const Rule(),
                  SettingRow(
                    icon: Icons.edit_note,
                    title: 'Habits and caffeine',
                    subtitle: _caffeine(journal, today),
                    onTap: () => context.push(AppRoutes.habits),
                  ),
                  const Rule(),
                  SettingRow(
                    icon: Icons.science_outlined,
                    title: 'Personal experiments',
                    subtitle: _experiment(experiments, today),
                    onTap: () => context.push(AppRoutes.experiments),
                  ),
                ],
              ),
            ),
            const Gap(12),
            DashboardDisclosure(
              title: 'Movement goals',
              icon: Icons.directions_walk_rounded,
              subtitle: _movement(movementGoal, metrics),
              accent: context.colors.activity,
              child: const MovementControls(),
            ),
            const Gap(12),
            DashboardPanel(
              accent: context.colors.readiness,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: SettingRow(
                icon: Icons.monitor_heart_outlined,
                title: 'Recovery signals',
                subtitle:
                    strain?.caption ?? 'Recent nights against your usual range',
                onTap: () => context.push(AppRoutes.body),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static String _sleepPlan(SleepSchedule? schedule) {
    if (schedule == null || !schedule.hasPersonalPlan) {
      return 'Wake time, sleep goal and bedtime';
    }
    // The same clock the suggestions above it use.
    final clock = DateFormat.jm();
    final wake = schedule.bedtime.copyWith(
      hour: schedule.wakeMinutes ~/ 60,
      minute: schedule.wakeMinutes % 60,
    );
    return 'Bed ${clock.format(schedule.bedtime)} · '
        'wake ${clock.format(wake)} · '
        '${Format.compactDuration(schedule.goalMinutes)} goal';
  }

  static String _caffeine(List<JournalEntry> journal, DateTime today) {
    final logged = journal
        .where((e) => e.kind == JournalKind.caffeine && e.recordedDay == today)
        .fold<double>(0, (sum, e) => sum + (e.amount ?? 0));
    if (logged <= 0) return 'Journal, caffeine estimates and breathing';
    return '${logged.round()} mg of caffeine logged today';
  }

  static String _experiment(List<ExperimentRun> runs, DateTime today) {
    final active = runs
        .where((run) => !run.stopped && today.isBefore(run.end))
        .firstOrNull;
    if (active == null) return 'Try a habit and review changes over time';
    // Whole calendar days, unaffected by a daylight-saving change between.
    final day =
        DateTime.utc(today.year, today.month, today.day)
            .difference(
              DateTime.utc(
                active.start.year,
                active.start.month,
                active.start.day,
              ),
            )
            .inDays +
        1;
    return '${active.habit} · day $day of ${active.durationDays}';
  }

  static String _movement(MovementGoal? goal, DailyMetrics? metrics) {
    if (goal == null) return 'Daily step target and rest mode';
    final steps = goal.steps;
    if (steps == null) return 'Rest mode is on';
    if (metrics == null || metrics.activityIntervals.isEmpty) {
      return '${Format.count(steps)} steps is today’s goal';
    }
    return '${Format.count(metrics.steps)} of ${Format.count(steps)} '
        'steps today';
  }
}

/// What else applies today, below the suggestion that matters most.
class _OtherSuggestions extends StatelessWidget {
  const _OtherSuggestions(this.insights);

  final List<DailyInsight> insights;

  @override
  Widget build(BuildContext context) => DashboardPanel(
    accent: context.colors.readiness,
    padding: AppTheme.cardListPadding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Also today', style: Theme.of(context).textTheme.titleMedium),
        const Gap(4),
        for (var i = 0; i < insights.length; i++) ...[
          if (i > 0) const Rule(),
          SettingRow(
            title: insights[i].title,
            subtitle: insights[i].detail,
            onTap: () => context.push(insights[i].route),
          ),
        ],
      ],
    ),
  );
}
