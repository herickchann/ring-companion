import 'package:colmi_portal/core/format/formatters.dart';
import 'package:colmi_portal/core/motion/motion.dart';
import 'package:colmi_portal/core/providers/app_providers.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/core/theme/app_theme.dart';
import 'package:colmi_portal/core/widgets/app_screen.dart';
import 'package:colmi_portal/core/widgets/day_strip.dart';
import 'package:colmi_portal/core/widgets/entrance.dart';
import 'package:colmi_portal/core/widgets/hypnogram.dart';
import 'package:colmi_portal/core/widgets/metric_tile.dart';
import 'package:colmi_portal/core/widgets/section.dart';
import 'package:colmi_portal/core/widgets/ring_glyph.dart';
import 'package:colmi_portal/core/widgets/score_figure.dart';
import 'package:colmi_portal/core/widgets/sync_sonar.dart';
import 'package:colmi_portal/data/colmi/colmi_ble_client.dart';
import 'package:colmi_portal/data/local/app_database.dart';
import 'package:colmi_portal/domain/models/daily_metrics.dart';
import 'package:colmi_portal/domain/models/ring_status.dart';
import 'package:colmi_portal/domain/models/scores.dart';
import 'package:colmi_portal/domain/models/user_profile.dart';
import 'package:colmi_portal/features/tags/tag_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Readiness leads, sleep and activity flank it, then the evidence.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  late DateTime _date = startOfDay(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final repository = ref.watch(ringRepositoryProvider);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final metrics = ref.watch(dailyMetricsProvider(_date)).value;
    final today = startOfDay(DateTime.now());
    final isToday = _date == today;

    final scoreList = ref.watch(scoresProvider(_date)).value ?? const [];
    final scores = {for (final score in scoreList) score.kind: score};

    return AppScreen(
      title: isToday
          ? 'Today'
          : _date == today.subtract(const Duration(days: 1))
              ? 'Yesterday'
              : Format.weekdayLong(_date),
      onRefresh: () => repository.syncNow(),
      actions: [
        IconButton(
          tooltip: 'Ring',
          onPressed: () => context.go('/settings'),
          icon: _BatteryPip(status: status),
        ),
      ],
      slivers: [
        ScreenContent(
          children: [
            FullBleed(
              child: DayStrip(
                selected: _date,
                accent: colors.readiness,
                onSelected: (date) => setState(() => _date = date),
              ),
            ),
            const Gap(22),
            Text(
              Format.longDate(_date),
              style: theme.textTheme.bodySmall,
            ),
            const Gap(26),

            // Sync takes over the hero slot while it runs. Showing yesterday's
            // scores under a progress indicator invites reading a number that
            // is about to change.
            if (status.sync.isRunning && isToday)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: SyncSonar(progress: status.sync),
              )
            else
              Entrance(child: _Scores(scores: scores, date: _date)),

            const Gap(28),
            _Verdict(scores: scores, status: status, isToday: isToday),

            const Gap.section(),
            _LastNight(night: _date),

            const Gap.section(),
            SectionHeader(
              'Right now',
              subtitle: isToday
                  ? null
                  : 'Recorded on ${Format.dayMonth(_date)}',
            ),
            Entrance(
              delay: Motion.scoreStagger * 2,
              child: _LiveGrid(
                status: status,
                metrics: metrics,
                date: _date,
                isToday: isToday,
              ),
            ),

            const Gap.section(),
            SectionHeader(
              'Marks',
              subtitle: 'What happened on this day, so Trends can weigh it.',
            ),
            DayTagBar(date: _date),

            const Gap.section(),
            SectionHeader('Ring'),
            _RingRow(status: status),
          ],
        ),
      ],
    );
  }
}

class _BatteryPip extends StatelessWidget {
  const _BatteryPip({required this.status});

  final RingStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (!status.isPaired) {
      return Icon(Icons.add_circle_outline, color: colors.inkMuted);
    }
    final battery = status.battery;
    final color = switch (battery) {
      null => colors.inkFaint,
      < 15 => colors.alert,
      < 30 => colors.awake,
      _ => colors.inkMuted,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The ring's own glyph rather than a battery pictogram: this is the
        // ring's charge, and the drawn set already says "ring" everywhere.
        IconTheme(
          data: IconThemeData(color: color, size: 16),
          child: const RingGlyph(RingGlyphKind.today, selected: true),
        ),
        const SizedBox(width: 5),
        Text(
          battery == null ? '—' : '$battery%',
          style: AppTheme.numeral(Theme.of(context).textTheme.bodySmall)
              ?.copyWith(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

/// The date a route carries, as a plain calendar day.
String _isoDay(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Readiness at full size, sleep and activity beneath it across a ruled row.
class _Scores extends StatelessWidget {
  const _Scores({required this.scores, required this.date});

  final Map<ScoreKind, DailyScore> scores;
  final DateTime date;

  DailyScore _scoreOf(ScoreKind kind) =>
      scores[kind] ??
      DailyScore.unavailable(
        kind: kind,
        date: date,
        availability: ScoreAvailability.noData,
      );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Readiness leads: it is the question people open the app to ask.
        ScoreFigure(
          score: _scoreOf(ScoreKind.readiness),
          color: colors.readiness,
          onTap: () => context.push(
                    '/score/readiness?date=${_isoDay(date)}',
                  ),
        ),
        const SizedBox(height: 30),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ScoreFigure(
                  score: _scoreOf(ScoreKind.sleep),
                  color: colors.sleep,
                  compact: true,
                  delay: Motion.scoreStagger,
                  onTap: () => context.push(
                    '/score/sleep?date=${_isoDay(date)}',
                  ),
                ),
              ),
              VerticalDivider(width: 33, thickness: 1, color: colors.line),
              Expanded(
                child: ScoreFigure(
                  score: _scoreOf(ScoreKind.activity),
                  color: colors.activity,
                  compact: true,
                  delay: Motion.scoreStagger * 2,
                  onTap: () => context.push(
                    '/score/activity?date=${_isoDay(date)}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The one block on the screen that is a conclusion rather than a
/// measurement, set as a passage behind an accent rule rather than in a card.
class _Verdict extends StatelessWidget {
  const _Verdict({
    required this.scores,
    required this.status,
    required this.isToday,
  });

  final Map<ScoreKind, DailyScore> scores;
  final RingStatus status;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final readiness = scores[ScoreKind.readiness];
    final sleep = scores[ScoreKind.sleep];

    // Prefer the sentence with actual numbers behind it.
    final message = readiness?.summary.isNotEmpty == true
        ? readiness!.summary
        : sleep?.summary.isNotEmpty == true
            ? sleep!.summary
            : !status.isPaired
                ? 'Pair your ring to start recording.'
                : isToday
                    ? 'Sync your ring to see how you are doing today.'
                    : 'Nothing was recorded on this day.';

    return Notice(
      message: message,
      accent: colors.readiness,
      emphasis: true,
    );
  }
}

class _LastNight extends ConsumerWidget {
  const _LastNight({required this.night});

  final DateTime night;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final session = ref.watch(sleepSessionProvider(night)).value;

    if (session == null) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader('Last night'),
          EmptyState(
            icon: Icons.bedtime_outlined,
            title: 'No sleep recorded',
            message: 'Wear your ring overnight and sync in the morning to '
                'see your stages, HRV and overnight heart rate.',
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          'Last night',
          trailing: Text(
            Format.duration(session.asleepMinutes),
            style: AppTheme.numeral(theme.textTheme.titleMedium),
          ),
          onTap: () => context.go('/sleep'),
        ),
        // The hypnogram brings its own start/end times and stage legend, so
        // it is left to label itself rather than being wrapped in a repeat of
        // both. It stays inside the gutter: the painter sets its hour marks
        // along the bottom of its own canvas, and running the canvas to the
        // screen edge would cut the first and last of them in half.
        Hypnogram(session: session, height: 104, interactive: false),
      ],
    );
  }
}

class _LiveGrid extends ConsumerWidget {
  const _LiveGrid({
    required this.status,
    required this.metrics,
    required this.date,
    required this.isToday,
  });

  final RingStatus status;
  final DailyMetrics? metrics;

  /// Passed in rather than read off the clock. A family provider keyed on
  /// `DateTime.now()` is a different provider on every build, so it would
  /// have rebuilt and re-fetched the baselines on every frame this widget
  /// was rebuilt — and never hit the cache once.
  final DateTime date;

  final bool isToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final live = isToday ? status.live : null;
    final heartRate = live?.heartRate ?? metrics?.averageHeartRate?.round();
    final profile = ref.watch(userProfileProvider).value ?? const UserProfile();
    final baselines = ref.watch(baselinesProvider(date)).value ?? {};
    // Newest first out of the store; a chart reads oldest to newest.
    final recent = (ref.watch(historyProvider(14)).value ?? const [])
        .reversed
        .toList();

    final hrvBaseline = baselines[BaselineMetric.hrv];
    final hrv = metrics?.averageHrv;
    final hrvDelta = (hrvBaseline?.isUsable ?? false) && hrv != null
        ? hrv - hrvBaseline!.mean
        : null;

    final steps = metrics?.steps ?? 0;

    return StatGrid(
      children: [
        MetricTile(
          label: 'Heart rate',
          value: heartRate?.toString(),
          unit: 'bpm',
          accent: colors.alert,
          detail: metrics?.restingHeartRate == null
              ? 'Tap to take a live reading'
              : 'Resting ${metrics!.restingHeartRate!.round()} bpm',
          onTap: () => context.push('/vitals'),
        ),
        MetricTile(
          label: 'Blood oxygen',
          value: metrics?.averageSpO2?.round().toString(),
          unit: '%',
          accent: colors.light,
          detail: metrics?.lowestSpO2 == null
              ? 'Overnight average'
              : 'Low ${metrics!.lowestSpO2}% overnight',
          onTap: () => context.push('/vitals'),
        ),
        MetricTile(
          label: 'Steps',
          value: metrics == null ? null : Format.count(steps),
          accent: colors.activity,
          goal: metrics == null ? null : steps / profile.stepGoal,
          detail: metrics == null
              ? null
              : 'of ${Format.count(profile.stepGoal)}',
          onTap: () => context.go('/activity'),
        ),
        MetricTile(
          label: 'HRV',
          value: hrv?.round().toString(),
          unit: 'ms',
          accent: colors.readiness,
          spark: recent.map((day) => day.averageHrv).toList(),
          delta: hrvDelta == null
              ? null
              : '${Format.trend(hrvDelta)} '
                  '${hrvDelta.abs().round()} ms vs your usual',
          detail: hrvDelta == null ? 'Overnight average' : null,
          onTap: () => context.go('/trends'),
        ),
      ],
    );
  }
}

class _RingRow extends ConsumerWidget {
  const _RingRow({required this.status});

  final RingStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final repository = ref.watch(ringRepositoryProvider);
    final syncStates = ref.watch(syncStatesProvider).value ?? {};

    if (!status.isPaired) {
      return EmptyState(
        icon: Icons.radio_button_unchecked,
        title: 'No ring paired',
        message: 'Connect your Colmi ring to start recording sleep, '
            'heart rate and activity.',
        action: FilledButton(
          onPressed: () => context.push('/pairing'),
          child: const Text('Pair a ring'),
        ),
      );
    }

    final freshest = syncStates.values
        .whereType<DateTime>()
        .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

    return InkWell(
      onTap: () => context.go('/settings'),
      borderRadius: BorderRadius.circular(10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: status.isConnected ? colors.deep : colors.lineStrong,
                width: 2.5,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status.deviceName ?? 'Colmi ring',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  switch (status.connection) {
                    RingConnectionState.connected =>
                      'Connected · synced ${Format.relative(freshest)}',
                    RingConnectionState.reconnecting => 'Reconnecting…',
                    RingConnectionState.connecting => 'Connecting…',
                    _ => 'Not connected · synced ${Format.relative(freshest)}',
                  },
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed:
                status.sync.isRunning ? null : () => repository.syncNow(),
            child: Text(status.isConnected ? 'Sync' : 'Connect'),
          ),
        ],
      ),
    );
  }
}
