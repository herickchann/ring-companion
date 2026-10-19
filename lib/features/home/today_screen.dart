import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/features/routine/insight_card.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/entrance.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/core/widgets/metric_tile.dart';
import 'package:ring_companion/core/widgets/ring_glyph.dart';
import 'package:ring_companion/core/widgets/series_chart.dart';
import 'package:ring_companion/core/widgets/sparkline.dart';
import 'package:ring_companion/core/widgets/sync_sonar.dart';
import 'package:ring_companion/core/widgets/workout_icon.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/battery_report.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/day_brief.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
import 'package:ring_companion/features/activity/workout_sheet.dart';
import 'package:ring_companion/features/body/body_screen.dart';
import 'package:ring_companion/features/home/pillar_card.dart';
import 'package:flutter/material.dart';
import 'readiness_card.dart';
import 'connection_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// One sentence on the day, then the ring's three jobs: sleep, heart and
/// activity, one figure each.
///
/// This page used to lead with three derived scores and follow them with a
/// grid of every live reading, a hypnogram, day tags and the ring's own
/// status — about fifteen figures before the first scroll. It now holds only
/// what the ring measures, and each card opens the page with the rest.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final now = DateTime.now();
    final today = startOfDay(now);

    final repository = ref.watch(ringRepositoryProvider);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final metrics = ref.watch(dailyMetricsProvider(today)).value;
    final baselines = ref.watch(baselinesProvider(today)).value ?? const {};
    final profile = ref.watch(userProfileProvider).value ?? const UserProfile();
    final scoreList = ref.watch(scoresProvider(today)).value ?? const [];
    final scores = {for (final score in scoreList) score.kind: score};
    final strain = ref.watch(strainReportProvider).value;
    final pendingWorkouts =
        ref.watch(pendingWorkoutsProvider).value ?? const [];

    final restMode =
        ref.watch(routineSettingsProvider).value?['restMode'] == true;
    final movementGoal =
        ref.watch(movementGoalProvider).value?.steps ?? profile.stepGoal;
    final session = metrics?.sleep;
    final resting = metrics?.restingHeartRate?.round();
    final steps = metrics?.activityIntervals.isNotEmpty == true
        ? metrics?.steps
        : null;

    return AppScreen(
      title: _greeting(now),
      onRefresh: () => repository.syncNow(),
      actions: [
        IconButton(
          tooltip: 'Ring',
          onPressed: () => context.go(AppRoutes.ring),
          icon: _RingPip(
            status: status,
            battery:
                ref.watch(batteryReportProvider).value ?? const BatteryReport(),
          ),
        ),
      ],
      slivers: [
        ScreenContent(
          children: [
            Text(Format.longDate(today), style: theme.textTheme.bodySmall),
            const Gap(16),
            ConnectionCard(status: status, onSync: () => repository.syncNow()),
            if (status.isPaired) const Gap(20),

            // Sync takes the summary's place while it runs. A sentence about
            // numbers that are about to change invites reading them.
            if (status.sync.isRunning)
              Center(child: SyncSonar(progress: status.sync))
            else
              status.isPaired
                  ? ReadinessCard(
                      score:
                          scores[ScoreKind.readiness] ??
                          DailyScore.unavailable(
                            kind: ScoreKind.readiness,
                            date: today,
                            availability: ScoreAvailability.noData,
                          ),
                    )
                  : _Summary(scores: scores, status: status),
            const InsightCard(),

            // Only when there is something to say. A standing "all clear"
            // would be one more line to read past every morning.
            if (strain != null && strain.isNotable) ...[
              const Gap(20),
              Entrance(child: _BodyWatch(report: strain)),
            ],

            // A session the app found and is not sure about. One at a time:
            // a stack of questions reads as a chore, and answering the newest
            // reveals the next.
            if (pendingWorkouts.isNotEmpty) ...[
              const Gap(20),
              Entrance(
                child: _WorkoutAsk(
                  workout: pendingWorkouts.first,
                  more: pendingWorkouts.length - 1,
                ),
              ),
            ],

            const Gap(26),
            Entrance(
              child: PillarCard(
                glyph: RingGlyphKind.sleep,
                label: 'Sleep',
                color: colors.sleep,
                figure: HeroFigure.duration(session?.asleepMinutes),
                caption: DayBrief.sleepCaption(
                  session,
                  goalMinutes: profile.sleepGoalMinutes,
                  baseline: baselines[BaselineMetric.sleepDuration],
                ),
                visual: session == null ? null : _NightStrip(session: session),
                onTap: () => context.push(AppRoutes.sleep(today)),
              ),
            ),
            const Gap(10),
            Entrance(
              delay: Motion.scoreStagger,
              child: PillarCard(
                glyph: RingGlyphKind.heart,
                label: 'Heart',
                color: colors.alert,
                figure: HeroFigure.value(
                  resting?.toString(),
                  unit: 'bpm resting',
                ),
                caption: DayBrief.heartCaption(
                  resting,
                  baseline: baselines[BaselineMetric.restingHeartRate],
                  nightSamples: metrics?.nightHeartRateSamples ?? 0,
                ),
                visual: _HeartTrace.fits(metrics)
                    ? _HeartTrace(metrics: metrics!)
                    : null,
                onTap: () => context.push(AppRoutes.heart(today)),
              ),
            ),
            const Gap(10),
            Entrance(
              delay: Motion.scoreStagger * 2,
              child: PillarCard(
                glyph: RingGlyphKind.activity,
                label: 'Activity',
                color: colors.activity,
                figure: HeroFigure.value(
                  steps == null ? null : Format.count(steps),
                  unit: 'steps',
                ),
                caption: restMode
                    ? 'Rest mode · tracking without a target'
                    : DayBrief.activityCaption(
                        steps ?? 0,
                        goal: movementGoal,
                        isToday: true,
                      ),
                visual: steps == null || restMode
                    ? null
                    : GoalBar(
                        progress: steps / movementGoal,
                        color: colors.activity,
                        height: 6,
                      ),
                onTap: () => context.push(AppRoutes.activity(today)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static String _greeting(DateTime now) => switch (now.hour) {
    >= 5 && < 12 => 'Good morning',
    >= 12 && < 18 => 'Good afternoon',
    _ => 'Good evening',
  };
}

/// The one sentence on the page that is a conclusion rather than a reading.
class _Summary extends StatelessWidget {
  const _Summary({required this.scores, required this.status});

  final Map<ScoreKind, DailyScore> scores;
  final RingStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge?.copyWith(fontSize: 17.5);

    if (!status.isPaired) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pair your ring to start recording sleep, heart rate and '
            'activity.',
            style: style,
          ),
          const Gap(16),
          FilledButton(
            onPressed: () => context.push(AppRoutes.pairing),
            child: const Text('Pair a ring'),
          ),
        ],
      );
    }

    // Readiness weighs every signal against your baseline and names the
    // weakest, which makes its sentence the best single summary of the day
    // even though its number is no longer on this page.
    final readiness = scores[ScoreKind.readiness];
    final sleep = scores[ScoreKind.sleep];
    final message = readiness?.summary.isNotEmpty == true
        ? readiness!.summary
        : sleep?.summary.isNotEmpty == true
        ? sleep!.summary
        : 'Sync your ring to see how you are doing today.';

    return Text(message, style: style);
  }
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

/// The ring's state in the corner of Today, in one of three unmistakable
/// forms: the charge when linked, a breathing glyph and "Connecting" while
/// the app looks for it, and "Offline" when it has stopped looking.
///
/// Greying the last charge was the only signal before, and a grey number
/// reads the same whether the app is about to connect or never will.
class _RingPip extends StatefulWidget {
  const _RingPip({required this.status, required this.battery});

  final RingStatus status;
  final BatteryReport battery;

  @override
  State<_RingPip> createState() => _RingPipState();
}

class _RingPipState extends State<_RingPip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  bool get _searching => widget.status.isPaired && widget.status.isSearching;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBreath();
  }

  @override
  void didUpdateWidget(covariant _RingPip old) {
    super.didUpdateWidget(old);
    _syncBreath();
  }

  void _syncBreath() {
    if (_searching && !Motion.reduced(context)) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    } else {
      _breath.stop();
      _breath.value = 1;
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final status = widget.status;
    if (!status.isPaired) {
      return Icon(Icons.add_circle_outline, color: colors.inkMuted);
    }

    final battery = widget.battery;
    final (String label, Color color, String semantics) = switch (status) {
      // A ring holding its post-charge level says nothing: the glyph alone is
      // the "all is well". Words appear only once the charge starts moving,
      // which on this firmware is the only moment the number means anything —
      // it reads 100 until it collapses, so a threshold on the level itself
      // would never get to speak.
      _ when status.isConnected => (
        battery.level == null ? '—' : '${battery.level}%',
        switch (battery.trend) {
          BatteryTrend.falling when battery.needsAttention => colors.alert,
          BatteryTrend.falling => colors.awake,
          _ => colors.inkMuted,
        },
        switch (battery.trend) {
          BatteryTrend.falling =>
            'Ring connected, battery at ${battery.level} percent '
                'and falling.',
          _ => 'Ring connected.',
        },
      ),
      _ when _searching => (
        'Connecting',
        colors.inkMuted,
        'Connecting to your ring.',
      ),
      _ => ('Offline', colors.inkFaint, 'Ring offline.'),
    };

    final textStyle = AppTheme.numeral(
      Theme.of(context).textTheme.bodySmall,
    )?.copyWith(color: color, fontWeight: FontWeight.w600);

    // The glyph breathes only while connecting; everywhere else it holds
    // still, so motion itself means "working on it".
    final glyph = FadeTransition(
      opacity: _breath.drive(
        Tween<double>(
          begin: 0.3,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeInOut)),
      ),
      child: IconTheme(
        data: IconThemeData(color: color, size: 16),
        child: RingGlyph(
          RingGlyphKind.today,
          // Hollow when offline, filled once there is something to talk to.
          selected: status.isConnected || _searching,
        ),
      ),
    );

    return Semantics(
      label: semantics,
      liveRegion: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          glyph,
          if (label.isNotEmpty) ...[
            const SizedBox(width: 5),
            AnimatedSwitcher(
              duration: Motion.scaled(context, Motion.quick),
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: Text(label, key: ValueKey(label), style: textStyle),
            ),
          ],
        ],
      ),
    );
  }
}
