import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/widgets/day_history_screen.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/core/widgets/hypnogram.dart';
import 'package:ring_companion/core/widgets/more_details.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/series_chart.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/day_brief.dart';
import 'package:ring_companion/features/sleep/sleep_time_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// One night: how long, its shape, and the three facts the shape cannot show
/// on its own.
///
/// This page used to open with eight stat tiles, five charts and a score
/// breakdown one after another. All of it is still here under "More details"
/// — the overnight vitals moved to Heart, where the rest of the heart
/// readings live — but what shows first is the answer to "how did I sleep?".
class SleepScreen extends StatelessWidget {
  const SleepScreen({super.key, required this.date});

  /// The morning the night ended on.
  final DateTime date;

  @override
  Widget build(BuildContext context) => DayHistoryScreen(
    title: 'Sleep',
    initialDate: date,
    night: true,
    dayBuilder: (context, night, showNight) => _SleepNight(
      key: ValueKey(night),
      night: night,
      onNightChanged: showNight,
    ),
  );
}

/// Each night has its own scroll position and remains intact during a drag.
class _SleepNight extends ConsumerStatefulWidget {
  const _SleepNight({
    super.key,
    required this.night,
    required this.onNightChanged,
  });

  final DateTime night;
  final ValueChanged<DateTime> onNightChanged;

  @override
  ConsumerState<_SleepNight> createState() => _SleepNightState();
}

class _SleepNightState extends ConsumerState<_SleepNight> {
  Future<void> _editSleep(SleepSession session) async {
    final edited = await showModalBottomSheet<SleepSession>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SleepTimeEditor(session: session),
    );
    if (edited == null || !mounted) return;
    await _saveSleepCorrection(session, edited: edited);
  }

  Future<void> _saveSleepCorrection(
    SleepSession session, {
    SleepSession? edited,
  }) async {
    final database = ref.read(appDatabaseProvider);
    final repository = ref.read(ringRepositoryProvider);
    final dataVersion = ref.read(dataVersionProvider.notifier);
    var correctedNight = edited?.night ?? session.night;
    try {
      if (edited == null) {
        correctedNight =
            await database.resetSleepEdit(session) ?? session.night;
      } else {
        await database.editSleep(session, edited.start, edited.end);
      }
    } on ArgumentError {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Choose a sleep window of up to 24 hours close to the recorded time.',
            ),
          ),
        );
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save sleep times. Try again.'),
          ),
        );
      }
      return;
    }
    dataVersion.state++;
    if (mounted) widget.onNightChanged(correctedNight);
    try {
      await repository.recomputeAfterSleepEdit(session.night, correctedNight);
      dataVersion.state++;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Sleep times saved. Sync again to refresh your scores.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final metricsState = ref.watch(dailyMetricsProvider(widget.night));
    final metrics = metricsState.value;
    final session = metrics?.sleep;
    final baselines =
        ref.watch(baselinesProvider(widget.night)).value ?? const {};
    final profile = ref.watch(userProfileProvider).value ?? const UserProfile();
    final scores = ref.watch(scoresProvider(widget.night)).value ?? const [];
    final score = scores.where((s) => s.kind == ScoreKind.sleep).firstOrNull;

    return CustomScrollView(
      key: PageStorageKey(widget.night),
      primary: false,
      slivers: [
        ScreenContent(
          children: [
            const Gap(14),
            DataStatus(
              value: metricsState,
              onRetry: () => ref.invalidate(dailyMetricsProvider(widget.night)),
              label: 'sleep',
            ),
            if (metricsState.hasValue) ...[
              DetailHeadline(
                eyebrow: 'Asleep',
                color: colors.sleep,
                figure: HeroFigure.duration(
                  session?.asleepMinutes,
                  size: HeroFigure.pageSize,
                ),
                sentence: DayBrief.sleepSentence(
                  session,
                  goalMinutes: profile.sleepGoalMinutes,
                  baseline: baselines[BaselineMetric.sleepDuration],
                ),
              ),
              if (ref.watch(sleepSyncPendingProvider))
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  child: Text(
                    session == null
                        ? 'Checking your ring for sleep…'
                        : 'Showing saved sleep while your ring syncs. Times may update.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (session != null) ...[
                TextButton.icon(
                  onPressed: () => _editSleep(session),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Correct sleep times'),
                ),
                if (session.originalStart != null)
                  TextButton(
                    onPressed: () => _saveSleepCorrection(session),
                    child: const Text('Use original ring times'),
                  ),
                Text(
                  session.manualSleepMinutes > 0
                      ? 'Includes ${Format.duration(session.manualSleepMinutes)} of manually logged sleep. Stages are ring estimates.'
                      : 'Stages are ring estimates. Unknown periods remain unclassified.',
                ),
                const Gap(28),
                // The totals are set as figures in the row below, so the legend
                // stays a colour key rather than repeating them.
                Hypnogram(
                  session: session,
                  height: 150,
                  legendDurations: false,
                ),
                const Gap(22),
                FactRow(
                  facts: [
                    Fact(
                      label: 'Deep',
                      value: Format.duration(
                        session.minutesIn(SleepStage.deep),
                      ),
                      color: colors.deep,
                    ),
                    Fact(
                      label: 'REM',
                      value: Format.duration(session.minutesIn(SleepStage.rem)),
                      color: colors.rem,
                    ),
                    // Not the wake-up count: the sentence above already says it.
                    Fact(
                      label: 'Fell asleep in',
                      value: session.latencyMinutes?.toString(),
                      unit: 'min',
                    ),
                  ],
                ),
              ],
              TextButton.icon(
                onPressed: () => context.push(AppRoutes.schedule),
                icon: const Icon(Icons.bedtime_outlined),
                label: const Text('Sleep plan and patterns'),
              ),
              const Gap(8),
              MoreDetails(
                summary: session == null
                    ? 'Naps and bedtime pattern'
                    : 'Score, stages, efficiency, naps and bedtime pattern',
                children: [
                  if (session != null) ...[
                    ScoreRow(
                      kind: ScoreKind.sleep,
                      score: score,
                      color: colors.sleep,
                      onTap: () => context.push(
                        AppRoutes.score(ScoreKind.sleep, widget.night),
                      ),
                    ),
                    const Rule(),
                    FactList(
                      rows: [
                        (
                          'Recorded window',
                          '${Format.time(session.start)} – '
                              '${Format.time(session.end)} · '
                              '${Format.duration(session.inBedMinutes)}',
                        ),
                        ('Woke up', '${session.wakeEpisodes}'),
                        ('Efficiency', Format.percent(session.efficiency)),
                      ],
                    ),
                    const Gap.section(),
                    const SectionHeader('Stages'),
                    _StageBreakdown(session: session),
                  ],
                  _Naps(night: widget.night),
                  const Gap.section(),
                  const SectionHeader(
                    'Bedtime regularity',
                    subtitle: 'Each bar spans 18:00 to noon the next day.',
                  ),
                  const _BedtimeRegularity(),
                ],
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _StageBreakdown extends ConsumerWidget {
  const _StageBreakdown({required this.session});

  final SleepSession session;

  static const _order = [
    SleepStage.unknown,
    SleepStage.deep,
    SleepStage.rem,
    SleepStage.light,
    SleepStage.awake,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final baselines = ref.watch(baselinesProvider(session.night)).value ?? {};

    Color colorFor(SleepStage stage) => switch (stage) {
      SleepStage.deep => colors.deep,
      SleepStage.light => colors.light,
      SleepStage.rem => colors.rem,
      SleepStage.awake => colors.awake,
      SleepStage.unknown => colors.inkFaint,
    };

    String? baselineNote(SleepStage stage) {
      final key = switch (stage) {
        SleepStage.rem => BaselineMetric.remShare,
        SleepStage.deep => BaselineMetric.deepShare,
        _ => null,
      };
      if (key == null) return null;
      final baseline = baselines[key];
      if (baseline == null || !baseline.isUsable) return null;
      final share = session.stageShare(stage) * 100;
      final delta = share - baseline.typical;
      return '${Format.signed(delta, unit: '%')} vs your usual '
          '${baseline.typical.round()}%';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The proportional bar carries no labels of its own, so it is the one
        // mark on this page that can safely run to the screen edge.
        EdgeToEdge(
          height: 12,
          child: StageBar(
            segments: [
              for (final stage in _order)
                (color: colorFor(stage), minutes: session.minutesIn(stage)),
            ],
          ),
        ),
        const SizedBox(height: 22),
        for (var i = 0; i < _order.length; i++) ...[
          if (i > 0) const Rule(indent: 22),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: colorFor(_order[i]),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _order[i].label,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (baselineNote(_order[i]) != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          baselineNote(_order[i])!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  Format.duration(session.minutesIn(_order[i])),
                  style: AppTheme.numeral(
                    theme.textTheme.bodyLarge,
                  )?.copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 40,
                  child: Text(
                    Format.percent(session.stageShare(_order[i])),
                    textAlign: TextAlign.right,
                    style: AppTheme.numeral(theme.textTheme.bodySmall),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Daytime sleep the ring staged.
///
/// These rows have been written since the first sync; the night view simply
/// asked for the longest session and never looked at the others. Renders
/// nothing at all on a day without one, rather than an empty-state card for
/// something most days do not have.
class _Naps extends ConsumerWidget {
  const _Naps({required this.night});

  final DateTime night;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final naps = ref.watch(napsProvider(night)).value ?? const [];
    if (naps.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Gap.section(),
        SectionHeader(naps.length == 1 ? 'Nap' : 'Naps'),
        for (var i = 0; i < naps.length; i++) ...[
          if (i > 0) const Rule(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Format.duration(naps[i].asleepMinutes),
                        style: AppTheme.numeral(theme.textTheme.titleMedium),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${Format.time(naps[i].start)} – '
                        '${Format.time(naps[i].end)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Checkbox(
                  value: naps[i].napConfirmed,
                  semanticLabel: 'Confirm this nap',
                  onChanged: (v) async {
                    await ref
                        .read(appDatabaseProvider)
                        .editSleep(
                          naps[i],
                          naps[i].start,
                          naps[i].end,
                          confirmedNap: v ?? false,
                        );
                    await ref
                        .read(ringRepositoryProvider)
                        .recomputeScores(date: night);
                    ref.read(dataVersionProvider.notifier).state++;
                  },
                ),
                SizedBox(
                  width: 104,
                  child: Hypnogram(
                    session: naps[i],
                    height: 30,
                    interactive: false,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BedtimeRegularity extends ConsumerWidget {
  const _BedtimeRegularity();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final history = ref.watch(historyProvider(14)).value ?? [];
    final nights = history.where((day) => day.hasSleep).toList().reversed;

    if (nights.length < 3) {
      return const EmptyState(
        icon: Icons.schedule,
        title: 'Not enough nights yet',
        message:
            'Once a few nights are recorded, your bedtime pattern '
            'shows up here.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final night in nights)
          Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Text(
                    Format.weekday(night.date),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  child: _NightBar(
                    start: night.sleep!.start,
                    end: night.sleep!.end,
                    color: colors.sleep,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  Format.shortDuration(night.sleep!.asleepMinutes),
                  style: AppTheme.numeral(theme.textTheme.bodySmall),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NightBar extends StatelessWidget {
  const _NightBar({
    required this.start,
    required this.end,
    required this.color,
  });

  final DateTime start;
  final DateTime end;
  final Color color;

  /// The window every bar is drawn against: 18:00 through noon, 18 hours.
  static const _windowStartHour = 18;
  static const _windowHours = 18;

  double _positionOf(DateTime time) {
    final minutes = time.hour * 60 + time.minute;
    var offset = minutes - _windowStartHour * 60;
    if (offset < 0) offset += 24 * 60;
    return (offset / (_windowHours * 60)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final left = _positionOf(start);
    final right = _positionOf(end);
    final width = (right - left).clamp(0.02, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: 10,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            Positioned(
              left: left * constraints.maxWidth,
              width: width * constraints.maxWidth,
              top: 0,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
