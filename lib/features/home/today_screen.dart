import 'package:colmi_portal/core/format/formatters.dart';
import 'package:colmi_portal/core/motion/motion.dart';
import 'package:colmi_portal/core/providers/app_providers.dart';
import 'package:colmi_portal/core/routing/routes.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/core/theme/app_theme.dart';
import 'package:colmi_portal/core/widgets/app_screen.dart';
import 'package:colmi_portal/core/widgets/entrance.dart';
import 'package:colmi_portal/core/widgets/hero_figure.dart';
import 'package:colmi_portal/core/widgets/metric_tile.dart';
import 'package:colmi_portal/core/widgets/ring_glyph.dart';
import 'package:colmi_portal/core/widgets/series_chart.dart';
import 'package:colmi_portal/core/widgets/sparkline.dart';
import 'package:colmi_portal/core/widgets/sync_sonar.dart';
import 'package:colmi_portal/data/local/app_database.dart';
import 'package:colmi_portal/domain/models/daily_metrics.dart';
import 'package:colmi_portal/domain/models/ring_status.dart';
import 'package:colmi_portal/domain/models/scores.dart';
import 'package:colmi_portal/domain/models/sleep.dart';
import 'package:colmi_portal/domain/models/user_profile.dart';
import 'package:colmi_portal/domain/services/day_brief.dart';
import 'package:colmi_portal/features/home/pillar_card.dart';
import 'package:flutter/material.dart';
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

    final session = metrics?.sleep;
    final resting = metrics?.restingHeartRate?.round();
    final steps = metrics?.steps;

    return AppScreen(
      title: _greeting(now),
      onRefresh: () => repository.syncNow(),
      actions: [
        IconButton(
          tooltip: 'Ring',
          onPressed: () => context.go(AppRoutes.ring),
          icon: _RingPip(status: status),
        ),
      ],
      slivers: [
        ScreenContent(
          children: [
            Text(Format.longDate(today), style: theme.textTheme.bodySmall),
            const Gap(16),

            // Sync takes the summary's place while it runs. A sentence about
            // numbers that are about to change invites reading them.
            if (status.sync.isRunning)
              Center(child: SyncSonar(progress: status.sync))
            else
              _Summary(scores: scores, status: status),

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
                caption: DayBrief.activityCaption(
                  steps ?? 0,
                  goal: profile.stepGoal,
                  isToday: true,
                ),
                visual: steps == null
                    ? null
                    : GoalBar(
                        progress: steps / profile.stepGoal,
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
  const _RingPip({required this.status});

  final RingStatus status;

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

    final battery = status.battery;
    final (String label, Color color, String semantics) = switch (status) {
      _ when status.isConnected => (
          battery == null ? '—' : '$battery%',
          switch (battery) {
            null => colors.inkFaint,
            < 15 => colors.alert,
            < 30 => colors.awake,
            _ => colors.inkMuted,
          },
          battery == null
              ? 'Ring connected.'
              : 'Ring connected, battery $battery percent.',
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
        Tween<double>(begin: 0.3, end: 1).chain(
          CurveTween(curve: Curves.easeInOut),
        ),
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
          const SizedBox(width: 5),
          AnimatedSwitcher(
            duration: Motion.scaled(context, Motion.quick),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: Text(label, key: ValueKey(label), style: textStyle),
          ),
        ],
      ),
    );
  }
}
