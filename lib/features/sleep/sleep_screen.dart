import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/widgets/day_history_screen.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/app_segmented_control.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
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
              if (widget.night == ref.watch(todayDateProvider)) ...[
                const Gap(12),
                const SleepDebtCard(),
              ],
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
                const Gap(4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 24,
                    children: [
                      TextButton.icon(
                        style: AppTheme.inlineAction,
                        onPressed: () => _editSleep(session),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Correct sleep times'),
                      ),
                      if (session.originalStart != null)
                        TextButton(
                          style: AppTheme.inlineAction,
                          onPressed: () => _saveSleepCorrection(session),
                          child: const Text('Use original ring times'),
                        ),
                    ],
                  ),
                ),
                Text(
                  session.manualSleepMinutes > 0
                      ? 'Includes ${Format.duration(session.manualSleepMinutes)} of manually logged sleep. Stages are ring estimates.'
                      : 'Sleep stages are your ring’s best estimate.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Gap(28),
                // The totals are set as figures in the row below, so the legend
                // stays a colour key rather than repeating them.
                Hypnogram(
                  session: session,
                  height: 150,
                  legendDurations: false,
                ),
                const Gap(24),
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
              const Gap(12),
              DashboardPanel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: SettingRow(
                  icon: Icons.bedtime_outlined,
                  title: 'Sleep plan and patterns',
                  subtitle: 'Wake time, sleep goal and bedtime',
                  onTap: () => context.push(AppRoutes.schedule),
                ),
              ),
              const Gap(12),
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
                          '${Format.time(session.bedtime)} – '
                              '${Format.time(session.wakeTime)} · '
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
      if (delta.round() == 0) return 'Same as usual';
      return '${Format.signed(delta, unit: '%')} on your usual '
          '${baseline.typical.round()}%';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StageBar(
          segments: [
            for (final stage in _order)
              (color: colorFor(stage), minutes: session.minutesIn(stage)),
          ],
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < _order.length; i++) ...[
          if (i > 0) const Rule(indent: 20),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: colorFor(_order[i]),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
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
                          style: theme.textTheme.bodySmall,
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

class _BedtimeRegularity extends ConsumerWidget {
  const _BedtimeRegularity();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final history = ref.watch(historyProvider(14)).value ?? [];
    final nights = history
        .where((day) => day.hasSleep)
        .toList()
        .reversed
        .toList();

    if (nights.length < 3) {
      return const EmptyState(
        icon: Icons.schedule,
        title: 'Not enough nights yet',
        message:
            'Once a few nights are recorded, your bedtime pattern '
            'shows up here.',
      );
    }

    return DrawIn(
      duration: Motion.cascade,
      curve: Curves.linear,
      builder: (context, progress) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, night) in nights.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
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
                      start: night.sleep!.bedtime,
                      end: night.sleep!.wakeTime,
                      color: colors.sleep,
                      drawn: Motion.stagger(progress, index, nights.length),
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
      ),
    );
  }
}

class _NightBar extends StatelessWidget {
  const _NightBar({
    required this.start,
    required this.end,
    required this.color,
    required this.drawn,
  });

  final DateTime start;
  final DateTime end;
  final Color color;

  /// 0..1 of the night, from bedtime towards waking.
  final double drawn;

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
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            Positioned(
              left: left * constraints.maxWidth,
              width: width * constraints.maxWidth * drawn,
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
