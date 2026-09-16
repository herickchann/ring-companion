import 'package:colmi_portal/core/format/formatters.dart';
import 'package:colmi_portal/core/providers/app_providers.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/core/theme/app_theme.dart';
import 'package:colmi_portal/core/widgets/app_screen.dart';
import 'package:colmi_portal/core/widgets/contributor_list.dart';
import 'package:colmi_portal/core/widgets/day_bar_chart.dart';
import 'package:colmi_portal/core/widgets/day_strip.dart';
import 'package:colmi_portal/core/widgets/metric_tile.dart';
import 'package:colmi_portal/core/widgets/section.dart';
import 'package:colmi_portal/core/widgets/score_figure.dart';
import 'package:colmi_portal/core/widgets/series_chart.dart';
import 'package:colmi_portal/data/local/app_database.dart';
import 'package:colmi_portal/domain/models/daily_metrics.dart';
import 'package:colmi_portal/domain/models/scores.dart';
import 'package:colmi_portal/domain/models/user_profile.dart';
import 'package:colmi_portal/domain/services/workout_detector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  late DateTime _date = startOfDay(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final metrics = ref.watch(dailyMetricsProvider(_date)).value;
    final scores = ref.watch(scoresProvider(_date)).value ?? const [];
    final score =
        scores.where((s) => s.kind == ScoreKind.activity).firstOrNull;
    final profile = ref.watch(userProfileProvider).value ?? const UserProfile();
    final workouts = ref.watch(detectedWorkoutsProvider(_date)).value ?? [];
    final history = ref.watch(historyProvider(7)).value ?? [];

    return AppScreen(
      title: 'Activity',
      slivers: [
        ScreenContent(
          children: [
            FullBleed(
              child: DayStrip(
                selected: _date,
                accent: colors.activity,
                onSelected: (date) => setState(() => _date = date),
              ),
            ),
            const Gap(22),
            Text(Format.longDate(_date), style: theme.textTheme.bodySmall),
            const Gap(24),

            _Headline(metrics: metrics, profile: profile, score: score),

            const Gap.section(),
            const SectionHeader('Totals'),
            _Totals(metrics: metrics, profile: profile),

            const Gap.section(),
            const SectionHeader(
              'Through the day',
              subtitle: 'Steps per hour, from the ring\'s activity log.',
            ),
            DayBarChart(
              intervals: metrics?.activityIntervals ?? const [],
              color: colors.activity,
            ),

            _StressCurve(metrics: metrics),

            const Gap.section(),
            const SectionHeader(
              'Workouts',
              subtitle: 'Picked up automatically from sustained movement.',
            ),
            _Workouts(workouts: workouts),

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

            if (score != null && score.contributors.isNotEmpty) ...[
              const Gap.section(),
              const SectionHeader('What made this score'),
              ContributorList(
                contributors: score.contributors,
                color: colors.activity,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Steps against the goal, with the activity score beside them.
///
/// The step goal has been stored, pushed to the ring and fed to the score
/// engine since the first launch, and the screen showed it as the words
/// "Goal 8,000" under a number. A goal you cannot see yourself approaching is
/// not a goal.
class _Headline extends StatelessWidget {
  const _Headline({
    required this.metrics,
    required this.profile,
    required this.score,
  });

  final DailyMetrics? metrics;
  final UserProfile profile;
  final DailyScore? score;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final steps = metrics?.steps;

    final headline = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('STEPS', style: theme.textTheme.labelSmall),
        const SizedBox(height: 12),
        Text(
          steps == null ? '—' : Format.count(steps),
          style: AppTheme.numeral(theme.textTheme.displaySmall)?.copyWith(
            color: steps == null ? colors.inkFaint : colors.ink,
          ),
        ),
        const SizedBox(height: 16),
        GoalBar(
          progress: (steps ?? 0) / profile.stepGoal,
          color: colors.activity,
          caption: 'of ${Format.count(profile.stepGoal)}',
        ),
      ],
    );

    if (score == null || !score!.isReady) return headline;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 3, child: headline),
          VerticalDivider(width: 33, thickness: 1, color: colors.line),
          Expanded(
            flex: 2,
            child: ScoreFigure(
              score: score!,
              color: colors.activity,
              compact: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.metrics, required this.profile});

  final DailyMetrics? metrics;
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return StatGrid(
      children: [
        MetricTile(
          // Named for what the ring actually reports: energy derived from
          // step count. It carries no notion of intensity, so a racquet sport
          // reads much the same as a brisk walk.
          label: 'Active calories',
          value: metrics?.calories.toString(),
          unit: 'kcal',
          accent: colors.alert,
          goal: metrics == null ? null : metrics!.calories / profile.calorieGoal,
          detail: metrics == null
              ? null
              : 'of ${Format.count(profile.calorieGoal)}',
        ),
        MetricTile(
          label: 'Active time',
          value:
              metrics == null ? null : Format.duration(metrics!.activeMinutes),
          accent: colors.readiness,
          detail: metrics == null || metrics!.inactiveHours == 0
              ? 'Minutes the ring saw movement'
              : '${metrics!.inactiveHours}h idle',
        ),
        MetricTile(
          label: 'Distance',
          value:
              metrics == null ? null : Format.distance(metrics!.distanceMeters),
          accent: colors.light,
          detail: 'Derived from stride and step count',
        ),
        MetricTile(
          label: 'Average HR',
          value: metrics?.averageHeartRate?.round().toString(),
          unit: 'bpm',
          accent: colors.alert,
          detail: 'Across every reading today',
        ),
      ],
    );
  }
}

/// The stress log, drawn.
///
/// The ring records a stress value every 30 minutes and the app reduced all
/// 48 of them to a single row in Trends. The shape is the answer to the only
/// question worth asking of it: which part of the day cost you.
class _StressCurve extends StatelessWidget {
  const _StressCurve({required this.metrics});

  final DailyMetrics? metrics;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final samples = metrics?.stressSamples ?? const [];
    if (samples.length < 2) return const SizedBox.shrink();

    final points = samples
        .map(
          (sample) => SeriesPoint(
            time: sample.timestamp,
            value: sample.value.toDouble(),
          ),
        )
        .toList();
    final average =
        samples.map((s) => s.value).reduce((a, b) => a + b) / samples.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Gap.section(),
        SectionHeader(
          'Stress',
          trailing: Text(
            'Average ${average.round()}',
            style: AppTheme.numeral(theme.textTheme.bodySmall),
          ),
        ),
        SeriesChart(
          points: points,
          color: colors.sleep,
          // The ring reports stress on its own 0-100 index with no unit.
          unit: '',
          height: 120,
        ),
      ],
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
        message: 'Twenty minutes of sustained movement is enough to be '
            'picked up.',
      );
    }

    return Column(
      children: [
        for (var i = 0; i < workouts.length; i++) ...[
          if (i > 0) const Rule(indent: 47),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.activity.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    switch (workouts[i].kind) {
                      WorkoutKind.run => Icons.directions_run,
                      WorkoutKind.brisk => Icons.directions_walk,
                      WorkoutKind.walk => Icons.directions_walk,
                      WorkoutKind.other => Icons.bolt_outlined,
                    },
                    size: 18,
                    color: colors.activity,
                  ),
                ),
                const SizedBox(width: 13),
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
                        '${Format.duration(workouts[i].duration.inMinutes)} · '
                        '${Format.count(workouts[i].steps)} steps'
                        '${workouts[i].averageHeartRate == null ? '' : ' · '
                            '${workouts[i].averageHeartRate} bpm'}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  '${workouts[i].calories} kcal',
                  style: AppTheme.numeral(theme.textTheme.bodySmall),
                ),
              ],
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
        SizedBox(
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
                    const SizedBox(width: 6),
                    Text(
                      'Goal',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: colors.inkFaint,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in ordered)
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
                              style: AppTheme.numeral(theme.textTheme.bodySmall)
                                  ?.copyWith(fontSize: 10),
                            ),
                            const SizedBox(height: 4),
                            TweenAnimationBuilder<double>(
                              tween: Tween(
                                begin: 0,
                                end: day.steps / ceiling,
                              ),
                              duration: const Duration(milliseconds: 700),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, _) => Container(
                                height: (value * chartHeight).clamp(
                                  3,
                                  chartHeight,
                                ),
                                decoration: BoxDecoration(
                                  // A day that met the goal is filled; one
                                  // that fell short is held back, so the week
                                  // can be counted at a glance.
                                  color: day.steps >= profile.stepGoal
                                      ? colors.activity
                                      : colors.activity
                                          .withValues(alpha: 0.38),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              Format.weekday(day.date),
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(fontSize: 10),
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
        const Gap(26),
        StatGrid(
          columns: 3,
          children: [
            MetricTile(
              label: 'Total steps',
              value: Format.count(
                ordered.fold<int>(0, (sum, day) => sum + day.steps),
              ),
            ),
            MetricTile(
              label: 'Active time',
              value: Format.duration(
                ordered.fold<int>(0, (sum, day) => sum + day.activeMinutes),
              ),
            ),
            MetricTile(
              label: 'Goal met',
              value: '${ordered.where((d) => d.steps >= profile.stepGoal).length}'
                  '/${ordered.length}',
              accent: colors.activity,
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
