import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/widgets/day_history_screen.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/features/routine/movement_controls.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/day_bar_chart.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
import 'package:ring_companion/core/widgets/glow.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/core/widgets/metric_tile.dart';
import 'package:ring_companion/core/widgets/more_details.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/core/widgets/workout_icon.dart';
import 'package:ring_companion/features/activity/workout_sheet.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/day_brief.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// A day of movement: steps against the goal, when they were taken, and what
/// they added up to.
///
/// The score, workouts and the week's volume are under "More details". The
/// stress curve that used to sit here moved to Heart: it is a reading of the
/// nervous system, not of movement.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key, required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) => DayHistoryScreen(
    title: 'Activity',
    initialDate: date,
    dayBuilder: (context, date, _) => _ActivityDay(date: date),
  );
}

class _ActivityDay extends ConsumerWidget {
  const _ActivityDay({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final metricsState = ref.watch(dailyMetricsProvider(date));
    final metrics = metricsState.value;
    final scores = ref.watch(scoresProvider(date)).value ?? const [];
    final score = scores.where((s) => s.kind == ScoreKind.activity).firstOrNull;
    final profile = ref.watch(userProfileProvider).value ?? const UserProfile();
    final workouts = ref.watch(detectedWorkoutsProvider(date)).value ?? [];
    final history = ref.watch(historyProvider(7)).value ?? [];
    final isToday = date == startOfDay(DateTime.now());
    final steps = metrics?.activityIntervals.isNotEmpty == true
        ? metrics?.steps
        : null;
    final restMode =
        isToday &&
        ref.watch(routineSettingsProvider).value?['restMode'] == true;
    final goal = restMode
        ? null
        : (isToday
              ? ref.watch(movementGoalProvider).value?.steps ?? profile.stepGoal
              : profile.stepGoal);

    return DayHistoryContent(
      date: date,
      children: [
        DataStatus(
          value: metricsState,
          onRetry: () => ref.invalidate(dailyMetricsProvider(date)),
          label: 'activity',
        ),
        if (metricsState.hasValue) ...[
          DetailHeadline(
            eyebrow: 'Steps',
            color: colors.activity,
            figure: AnimatedTotal(
              value: steps,
              unit: 'steps',
              size: HeroFigure.pageSize,
            ),
            meter: steps == null || goal == null
                ? null
                : GoalBar(
                    progress: steps / goal,
                    color: colors.activity,
                    height: 6,
                  ),
            sentence: restMode
                ? 'Rest mode is on, so there’s no goal today.'
                : DayBrief.activitySentence(
                    steps ?? 0,
                    goal: goal ?? profile.stepGoal,
                    isToday: isToday,
                  ),
          ),
          const Gap(28),
          DayBarChart(
            intervals: metrics?.activityIntervals ?? const [],
            color: colors.activity,
            date: date,
          ),
          const Gap(24),
          FactRow(
            facts: [
              Fact(
                label: 'Distance',
                value: metrics?.activityIntervals.isNotEmpty != true
                    ? null
                    : Format.distance(metrics!.distanceMeters),
              ),
              Fact(
                label: 'Active',
                value: metrics?.activityIntervals.isNotEmpty != true
                    ? null
                    : Format.duration(metrics!.activeMinutes),
              ),
              Fact(
                // Energy the ring derives from step count. It carries no notion
                // of intensity, so a racquet sport reads much like a brisk walk.
                label: 'Calories',
                value: metrics?.activityIntervals.isNotEmpty == true
                    ? metrics?.calories.toString()
                    : null,
                unit: 'kcal',
              ),
            ],
          ),
          const Gap(12),
          DashboardPanel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                const _RecordRow(),
                if (isToday) ...[
                  const Rule(),
                  SettingRow(
                    icon: Icons.tune,
                    title: 'Movement goals',
                    subtitle: 'Daily step target and rest mode',
                    onTap: () => showMovementControlsSheet(context),
                  ),
                ],
              ],
            ),
          ),
          const Gap(12),
          MoreDetails(
            summary: 'Score, workouts and this week',
            children: [
              ScoreRow(
                kind: ScoreKind.activity,
                score: score,
                color: colors.activity,
                onTap: () =>
                    context.push(AppRoutes.score(ScoreKind.activity, date)),
              ),
              if (metrics != null) ...[
                const Rule(),
                FactList(
                  rows: [
                    (
                      'Calorie goal',
                      '${Format.count(metrics.calories)} of '
                          '${Format.count(profile.calorieGoal)} kcal',
                    ),
                    (
                      'Idle waking hours',
                      metrics.inactiveHours == null
                          ? 'Unknown'
                          : '${metrics.inactiveHours}h',
                    ),
                  ],
                ),
              ],
              const Gap.section(),
              const SectionHeader(
                'Workouts',
                subtitle: 'Recorded, detected, and imported workouts.',
              ),
              _Workouts(workouts: workouts),
              if (workouts.isEmpty) const Gap(12),
              const Rule(),
              SettingRow(
                icon: Icons.insights_outlined,
                title: 'Your training profile',
                subtitle: 'What it has learned about your heart and sessions',
                onTap: () => context.push(AppRoutes.training),
              ),
              const Gap.section(),
              SectionHeader(
                'This week',
                trailing: history.isEmpty
                    ? null
                    : Text(
                        '${Format.count(history.fold<int>(0, (sum, day) => sum + day.steps))} steps',
                        style: AppTheme.numeral(theme.textTheme.bodySmall),
                      ),
              ),
              _WeekSummary(history: history, profile: profile),
            ],
          ),
        ],
      ],
    );
  }
}

/// The way into recording a workout, or back to the one already running.
class _RecordRow extends ConsumerWidget {
  const _RecordRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeWorkoutProvider).value;

    return SettingRow(
      icon: active?.kind?.icon ?? Icons.play_circle_outline,
      title: active == null
          ? 'Start a workout'
          : 'Recording${active.kind == null ? '' : ' · ${active.kind!.label}'}',
      subtitle: active == null
          ? 'Start one here and it learns what you do'
          : 'Since ${Format.time(active.start)} · tap to open',
      onTap: () => context.push(AppRoutes.workout),
    );
  }
}

class _Workouts extends StatelessWidget {
  const _Workouts({required this.workouts});

  final List<DetectedWorkout> workouts;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    if (workouts.isEmpty) {
      return const EmptyState(
        icon: Icons.directions_run,
        title: 'No workouts on this day',
        message:
            'About twenty minutes of steady movement or a raised heart rate gets picked up.',
      );
    }

    return Column(
      children: [
        for (var i = 0; i < workouts.length; i++) ...[
          if (i > 0) const Rule(indent: 48),
          InkWell(
            onTap: () => showWorkoutSheet(context, workouts[i]),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: AppTheme.rowPadding,
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colors.activity.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      workouts[i].kind.icon,
                      size: 18,
                      color: colors.activity,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          workouts[i].kind.label,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${Format.time(workouts[i].start)} · '
                          '${Format.duration(workouts[i].duration.inMinutes)}'
                          '${workouts[i].steps > 0 ? ' · ${Format.count(workouts[i].steps)} steps' : ''}'
                          '${workouts[i].averageHeartRate == null ? '' : ' · '
                                    '${workouts[i].averageHeartRate} bpm'}',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (workouts[i].origin == WorkoutOrigin.imported ||
                            !workouts[i].confirmed) ...[
                          const SizedBox(height: 2),
                          Text(
                            workouts[i].origin == WorkoutOrigin.imported
                                ? 'Imported workout'
                                : 'Best guess. Tap to say what it was',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.inkFaint,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (workouts[i].origin != WorkoutOrigin.imported ||
                      workouts[i].calories > 0)
                    Text(
                      '${workouts[i].calories} kcal',
                      style: AppTheme.numeral(theme.textTheme.bodySmall),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _WeekSummary extends StatelessWidget {
  const _WeekSummary({required this.history, required this.profile});

  final List<DailyMetrics> history;
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    if (history.isEmpty) {
      return const EmptyState(
        icon: Icons.calendar_today_outlined,
        title: 'No week yet',
        message: 'Sync a few days to see your training volume.',
      );
    }

    final ordered = history.reversed.toList();
    final peak = ordered
        .map((day) => day.steps)
        .fold<int>(1, (a, b) => a > b ? a : b);
    // The goal is the reference the bars are read against, so it has to be in
    // the same scale as the tallest of them.
    final ceiling = peak > profile.stepGoal ? peak : profile.stepGoal;
    final goalFraction = profile.stepGoal / ceiling;
    // The frame has to hold the tallest bar plus the caption above it and the
    // weekday below, or the column overflows its box on a peak day.
    const chartHeight = 76.0;
    const capHeight = 20.0;
    const footHeight = 21.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Seven columns leave no room for larger ticks, and the painted charts
        // keep theirs fixed too.
        MediaQuery.withNoTextScaling(
          child: DrawIn(
            replay: ordered.last.date,
            duration: Motion.cascade,
            curve: Curves.linear,
            builder: (context, progress) => SizedBox(
              height: chartHeight + capHeight + footHeight,
              child: Stack(
                children: [
                  // The goal, drawn once across the week rather than repeated as
                  // a caption under each bar.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: footHeight + chartHeight * goalFraction,
                    child: Row(
                      children: [
                        Expanded(
                          child: CustomPaint(
                            size: const Size(double.infinity, 1),
                            painter: _DashedRule(color: colors.lineStrong),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Goal',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: AppTheme.chartLabelSize,
                            color: colors.inkFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final (index, day) in ordered.indexed)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  day.steps >= 1000
                                      ? '${(day.steps / 1000).toStringAsFixed(1)}k'
                                      : '${day.steps}',
                                  style:
                                      AppTheme.numeral(
                                        theme.textTheme.bodySmall,
                                      )?.copyWith(
                                        fontSize: AppTheme.chartLabelSize,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  height:
                                      (day.steps /
                                              ceiling *
                                              chartHeight *
                                              Motion.stagger(
                                                progress,
                                                index,
                                                ordered.length,
                                              ))
                                          .clamp(3, chartHeight),
                                  decoration: BoxDecoration(
                                    // A day that met the goal is filled and
                                    // lit; one that fell short is held back, so
                                    // the week can be counted at a glance.
                                    color: day.steps >= profile.stepGoal
                                        ? colors.activity
                                        : colors.activity.withValues(
                                            alpha: 0.38,
                                          ),
                                    borderRadius: BorderRadius.circular(3),
                                    boxShadow: day.steps >= profile.stepGoal
                                        ? glowShadow(context, colors.activity)
                                        : null,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  Format.weekday(day.date),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: AppTheme.chartLabelSize,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const Gap(24),
        FactRow(
          facts: [
            Fact(
              label: 'Active time',
              value: Format.duration(
                ordered.fold<int>(0, (sum, day) => sum + day.activeMinutes),
              ),
            ),
            Fact(
              label: 'Goal met',
              value:
                  '${ordered.where((d) => d.steps >= profile.stepGoal).length}'
                  '/${ordered.length}',
            ),
          ],
        ),
      ],
    );
  }
}

class _DashedRule extends CustomPainter {
  const _DashedRule({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 3.0;
    const gap = 4.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dash, 0), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRule old) => old.color != color;
}
