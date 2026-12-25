import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/widgets/day_history_screen.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/app_segmented_control.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/core/widgets/hypnogram.dart';
import 'package:ring_companion/core/widgets/more_details.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/series_chart.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/day_brief.dart';
import 'package:ring_companion/features/sleep/sleep_debt_card.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/widgets/metric_tile.dart';
import 'package:ring_companion/core/widgets/score_ring.dart';
import 'package:ring_companion/domain/services/sleep_debt_service.dart';
import 'package:ring_companion/features/sleep/sleep_period.dart';
import 'package:ring_companion/features/sleep/sleep_range_view.dart';
import 'package:ring_companion/features/sleep/sleep_strip.dart';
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
///
/// The same page widens to a week, month or year, keeping the day being read.
class SleepScreen extends StatefulWidget {
  const SleepScreen({super.key, required this.date});

  /// The morning the night ended on.
  final DateTime date;

  @override
  State<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends State<SleepScreen> {
  /// Carries the control between the two page shapes, so its selection slides
  /// rather than jumps when the page underneath is replaced.
  final _rangeKey = GlobalKey();

  late DateTime _date = widget.date;
  SleepRange _range = SleepRange.night;

  void _show(SleepRange range, [DateTime? date]) => setState(() {
    _range = range;
    if (date != null) _date = date;
  });

  @override
  Widget build(BuildContext context) {
    final header = _RangeHeader(
      key: _rangeKey,
      selected: _range,
      onChanged: _show,
    );
    if (_range != SleepRange.night) {
      return SleepRangeView(
        date: _date,
        range: _range,
        header: header,
        onDateChanged: (date) => setState(() => _date = date),
        onMonthOpened: (month) => _show(SleepRange.month, month),
      );
    }
    return DayHistoryScreen(
      title: 'Sleep',
      initialDate: _date,
      night: true,
      header: header,
      pagerHeight: SleepStrip.heightFor(context),
      pagerBuilder: (date, showDate) => SleepStrip(
        key: const ValueKey(SleepRange.night),
        range: SleepRange.night,
        date: date,
        onChanged: showDate,
      ),
      onDateChanged: (date) => _date = date,
      dayBuilder: (context, night, showNight) => _SleepNight(
        key: ValueKey(night),
        night: night,
        onNightChanged: showNight,
      ),
    );
  }
}

class _RangeHeader extends StatelessWidget implements PreferredSizeWidget {
  const _RangeHeader({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final SleepRange selected;
  final ValueChanged<SleepRange> onChanged;

  static const _segmentWidth = 64.0;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth - AppTheme.gutter * 2;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
        // Fixed chrome has room for one row only, so the labels grow as far
        // as that row allows instead of stacking over the page.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: (width / (_segmentWidth * SleepRange.values.length))
              .clamp(1, 1.4),
          child: Align(
            alignment: Alignment.topCenter,
            child: AppSegmentedControl<SleepRange>(
              minimumSegmentWidth: _segmentWidth,
              segments: [
                for (final range in SleepRange.values)
                  ButtonSegment(value: range, label: Text(range.label)),
              ],
              selected: {selected},
              onSelectionChanged: (selection) {
                Haptics.tap();
                onChanged(selection.first);
              },
            ),
          ),
        ),
      );
    },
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
    Haptics.success();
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
    // The balance runs up to today, so it is only shown beside last night.
    final debt = widget.night == ref.watch(todayDateProvider)
        ? ref.watch(sleepDebtProvider).value
        : null;

    return CustomScrollView(
      key: PageStorageKey(widget.night),
      primary: false,
      slivers: [
        ScreenContent(
          children: [
            const Gap(12),
            DataStatus(
              value: metricsState,
              onRetry: () => ref.invalidate(dailyMetricsProvider(widget.night)),
              label: 'sleep',
            ),
            if (metricsState.hasValue) ...[
              _NightSummary(
                session: session,
                score: score,
                sentence: DayBrief.sleepSentence(
                  session,
                  goalMinutes: profile.sleepGoalMinutes,
                  baseline: baselines[BaselineMetric.sleepDuration],
                ),
                onScoreTap: () => context.push(
                  AppRoutes.score(ScoreKind.sleep, widget.night),
                ),
              ),
              if (ref.watch(sleepSyncPendingProvider))
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    session == null
                        ? 'Checking your ring for sleep…'
                        : 'Showing saved sleep while your ring syncs. Times may update.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (session != null) ...[
                const Gap(24),
                // The legend carries each stage's total, so the chart needs no
                // row of figures repeating them underneath.
                Hypnogram(session: session, height: 150),
                const Gap.tight(),
                Text(
                  session.manualSleepMinutes > 0
                      ? 'Includes ${Format.duration(session.manualSleepMinutes)} of manually logged sleep. Stages are ring estimates.'
                      : 'Sleep stages are your ring’s best estimate.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.inkFaint),
                ),
              ],
              _Naps(night: widget.night),
              const Gap(),
              // Everything that leads on from the night, as one ruled list
              // rather than a card apiece.
              DashboardPanel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    if (debt != null) ...[
                      SettingRow(
                        icon: Icons.hourglass_bottom_outlined,
                        title: 'Sleep debt',
                        subtitle: debt.isReady
                            ? '${Format.duration(debt.minutes)} over '
                                  '${SleepDebtService.windowDays} nights · '
                                  '${debt.level.label}'
                            : SleepDebtBadge.learning(debt),
                        onTap: () => context.push(AppRoutes.sleepDebt),
                      ),
                      const Rule(),
                    ],
                    if (session != null) ...[
                      DisclosureRow(
                        storageKey: 'sleep-stages',
                        title: 'Stages against your usual',
                        subtitle: 'Each stage’s share of the night',
                        leading: Icon(
                          Icons.stacked_bar_chart_outlined,
                          size: 20,
                          color: colors.inkMuted,
                        ),
                        children: [
                          _StageBreakdown(session: session),
                          const Gap(8),
                        ],
                      ),
                      const Rule(),
                    ],
                    SettingRow(
                      icon: Icons.bedtime_outlined,
                      title: 'Sleep plan and patterns',
                      subtitle: 'Wake time, sleep goal and bedtime',
                      onTap: () => context.push(AppRoutes.schedule),
                    ),
                    if (session != null) ...[
                      const Rule(),
                      SettingRow(
                        icon: Icons.edit_outlined,
                        title: 'Correct sleep times',
                        subtitle: session.originalStart == null
                            ? 'If the ring missed your bedtime or wake-up'
                            : 'Edited from the ring’s own times',
                        onTap: () => _editSleep(session),
                      ),
                      if (session.originalStart != null) ...[
                        const Rule(),
                        SettingRow(
                          icon: Icons.restore,
                          title: 'Use original ring times',
                          onTap: () => _saveSleepCorrection(session),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// The night in one place: how long, when, how it scored, and the three
/// facts its chart cannot show.
class _NightSummary extends StatelessWidget {
  const _NightSummary({
    required this.session,
    required this.score,
    required this.sentence,
    required this.onScoreTap,
  });

  final SleepSession? session;
  final DailyScore? score;
  final String sentence;
  final VoidCallback onScoreTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final session = this.session;
    final score = this.score;
    final scored = score != null && score.isReady;
    // Beside large text the dial would squeeze the figure into wrapping.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    final figure = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Asleep',
          style: theme.textTheme.titleSmall?.copyWith(color: colors.sleep),
        ),
        const SizedBox(height: 12),
        HeroFigure.duration(session?.asleepMinutes, size: HeroFigure.pageSize),
        if (session != null) ...[
          const SizedBox(height: 8),
          Text(
            '${Format.time(session.bedtime)} – '
            '${Format.time(session.wakeTime)} · '
            '${Format.duration(session.inBedMinutes)} in bed',
            style: AppTheme.numeral(
              theme.textTheme.bodyMedium,
            )?.copyWith(color: colors.inkMuted),
          ),
        ],
      ],
    );

    return DashboardPanel(
      accent: colors.sleep,
      ambient: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (scored && !stacked)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: figure),
                const SizedBox(width: 12),
                Column(
                  children: [
                    ScoreRing(
                      score: score,
                      color: colors.sleep,
                      size: 72,
                      strokeWidth: 6,
                      compact: true,
                      onTap: onScoreTap,
                    ),
                    const SizedBox(height: 4),
                    Text('Sleep score', style: theme.textTheme.bodySmall),
                  ],
                ),
              ],
            )
          else
            figure,
          const SizedBox(height: 12),
          Text(sentence, style: theme.textTheme.bodyLarge),
          if (session != null) ...[
            const SizedBox(height: 16),
            Divider(height: 1, thickness: 1, color: colors.line),
            if (scored && stacked)
              ScoreRow(
                kind: ScoreKind.sleep,
                score: score,
                color: colors.sleep,
                onTap: onScoreTap,
              ),
            const SizedBox(height: 16),
            StatGrid(
              columns: 3,
              children: [
                Fact(
                  label: 'Efficiency',
                  value: '${(session.efficiency * 100).round()}',
                  unit: '%',
                ),
                Fact(
                  label: 'Fell asleep in',
                  value: session.latencyMinutes?.toString(),
                  unit: 'min',
                ),
                Fact(
                  label: 'Woke up',
                  value: '${session.wakeEpisodes}',
                  unit: session.wakeEpisodes == 1 ? 'time' : 'times',
                ),
              ],
            ),
          ],
        ],
      ),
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
      if (delta.round() == 0) return 'Same as usual';
      return '${Format.signed(delta, unit: '%')} on your usual '
          '${baseline.typical.round()}%';
    }

    // Unknown only takes a row on a night that has some.
    final order = [
      for (final stage in _order)
        if (stage != SleepStage.unknown || session.minutesIn(stage) > 0) stage,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StageBar(
          segments: [
            for (final stage in order)
              (color: colorFor(stage), minutes: session.minutesIn(stage)),
          ],
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < order.length; i++) ...[
          if (i > 0) const Rule(indent: 20),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: colorFor(order[i]),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order[i].label,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (baselineNote(order[i]) != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          baselineNote(order[i])!,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  Format.duration(session.minutesIn(order[i])),
                  style: AppTheme.numeral(
                    theme.textTheme.bodyLarge,
                  )?.copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 40,
                  child: Text(
                    Format.percent(session.stageShare(order[i])),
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
                        '${Format.time(naps[i].bedtime)} – '
                        '${Format.time(naps[i].wakeTime)}',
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
