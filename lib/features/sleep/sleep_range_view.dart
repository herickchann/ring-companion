import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/widgets/day_history_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/domain/models/sleep_history.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';
import 'package:ring_companion/features/sleep/sleep_bar_chart.dart';
import 'package:ring_companion/features/sleep/sleep_period.dart';

/// A week, month or year of sleep on one page, so a trend can be read without
/// stepping through it a night at a time.
class SleepRangeView extends ConsumerWidget {
  const SleepRangeView({
    super.key,
    required this.date,
    required this.range,
    required this.header,
    required this.onDateChanged,
    required this.onMonthOpened,
  });

  /// Any day inside the period shown.
  final DateTime date;
  final SleepRange range;
  final PreferredSizeWidget header;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<DateTime> onMonthOpened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyState = ref.watch(sleepHistoryProvider);
    final history = historyState.value;
    final profile = ref.watch(userProfileProvider).value ?? const UserProfile();
    final today = ref.watch(todayDateProvider);
    final period = SleepPeriod.containing(date, range: range, today: today);
    final first = history?.firstDate;

    return Scaffold(
      appBar: historyAppBar(
        context,
        title: 'Sleep',
        header: header,
        pager: _PeriodPager(
          label: period.labelFor(today),
          noun: range.label.toLowerCase(),
          onPrevious: first != null && first.isBefore(period.from)
              ? () => onDateChanged(period.dayBefore)
              : null,
          onNext: period.to.isBefore(today)
              ? () => onDateChanged(
                  period.dayAfter.isAfter(today) ? today : period.dayAfter,
                )
              : null,
        ),
      ),
      body: FrostedBackdrop(
        child: CustomScrollView(
          key: PageStorageKey((range, period.from)),
          slivers: [
            ScreenContent(
              children: [
                const Gap(12),
                DataStatus(
                  value: historyState,
                  onRetry: () => ref.invalidate(sleepHistoryProvider),
                  label: 'sleep history',
                ),
                if (history != null)
                  if (range == SleepRange.year)
                    _YearSummary(
                      period: period,
                      history: history,
                      today: today,
                      goalMinutes: profile.sleepGoalMinutes,
                      onMonthOpened: onMonthOpened,
                    )
                  else
                    _NightsSummary(
                      period: period,
                      history: history,
                      today: today,
                      goalMinutes: profile.sleepGoalMinutes,
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodPager extends StatelessWidget {
  const _PeriodPager({
    required this.label,
    required this.noun,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final String noun;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  VoidCallback? _withHaptics(VoidCallback? action) => action == null
      ? null
      : () {
          Haptics.tap();
          action();
        };

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        tooltip: 'Previous $noun',
        onPressed: _withHaptics(onPrevious),
        icon: const Icon(Icons.chevron_left),
      ),
      Flexible(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 136),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.colors.ink,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
      IconButton(
        tooltip: 'Next $noun',
        onPressed: _withHaptics(onNext),
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
}

int? _averageMinutes(Iterable<SleepDay> days) {
  final usable = days.where((day) => day.isUsable);
  if (usable.isEmpty) return null;
  return (usable.fold(0, (sum, day) => sum + day.sleep!.asleepMinutes) /
          usable.length)
      .round();
}

/// How far apart two averages are, in words. Under five minutes is noise.
String _comparison(int average, int? previous, String name) {
  if (previous == null) return 'Nothing recorded in $name to compare with.';
  final difference = average - previous;
  if (difference.abs() < 5) return 'About the same as $name.';
  return '${Format.duration(difference.abs())} '
      '${difference > 0 ? 'more' : 'less'} than $name.';
}

/// The scale shared by every length-of-sleep chart.
({double maximum, List<SleepGridLine> lines}) _durationScale(
  Iterable<int> minutes,
  int goalMinutes,
) => (
  maximum: minutes.fold(goalMinutes, math.max) * 1.08,
  lines: [
    (value: 240, label: '4h', goal: false),
    (
      value: goalMinutes.toDouble(),
      label: Format.compactDuration(goalMinutes),
      goal: true,
    ),
  ],
);

class _ChartPanel extends StatelessWidget {
  const _ChartPanel({required this.title, required this.chart, this.note});

  final String title;
  final Widget chart;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          chart,
          if (note != null) ...[
            const Gap(8),
            Text(note!, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _NoSleep extends StatelessWidget {
  const _NoSleep();

  @override
  Widget build(BuildContext context) => const EmptyState(
    icon: Icons.bedtime_outlined,
    title: 'No sleep to show here',
    message:
        'No fully recorded nights in this period. Wear the ring to bed and '
        'sync in the morning.',
  );
}

/// A week or month, one bar per night.
class _NightsSummary extends StatelessWidget {
  const _NightsSummary({
    required this.period,
    required this.history,
    required this.today,
    required this.goalMinutes,
  });

  final SleepPeriod period;
  final SleepHistory history;
  final DateTime today;
  final int goalMinutes;

  /// Minutes from noon the day before, so a night that crosses midnight is
  /// one unbroken span. Negated because earlier sits higher on the chart.
  static double _clockPosition(DateTime time, DateTime night) =>
      -DateTime.utc(time.year, time.month, time.day, time.hour, time.minute)
          .difference(DateTime.utc(night.year, night.month, night.day - 1, 12))
          .inMinutes
          .toDouble();

  static String _averageClock(Iterable<DateTime> times) => Format.clockTime(
    SleepScheduleService.circularMean(
          times.map(
            (time) => SleepScheduleService.minuteOfDay(time).toDouble(),
          ),
        ).round() %
        1440,
  );

  String? _axisLabel(DateTime date) => period.range == SleepRange.week
      ? Format.weekday(date)
      : date.day % 7 == 1
      ? '${date.day}'
      : null;

  List<SleepBar> _bars(
    BuildContext context,
    List<SleepDay> days,
    SleepBar Function(SleepDay day, VoidCallback open) usable,
  ) => [
    for (final day in days)
      if (day.date.isAfter(today))
        SleepBar.upcoming(axisLabel: _axisLabel(day.date))
      else if (day.isUsable)
        usable(day, () => context.push(AppRoutes.sleep(day.date)))
      else
        SleepBar(
          description:
              '${Format.weekdayDate(day.date)} · '
              '${day.sleep == null ? 'not recorded' : 'partly recorded'}',
          axisLabel: _axisLabel(day.date),
          onOpen: day.sleep == null
              ? null
              : () => context.push(AppRoutes.sleep(day.date)),
        ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final days = history.between(period.from, period.to);
    final usable = days.where((day) => day.isUsable).toList();
    final average = _averageMinutes(usable);
    if (average == null) return const _NoSleep();

    final previous = SleepPeriod.containing(
      period.dayBefore,
      range: period.range,
      today: today,
    );
    final scale = _durationScale(
      usable.map((day) => day.sleep!.asleepMinutes),
      goalMinutes,
    );
    final earliest = usable
        .map((day) => _clockPosition(day.sleep!.bedtime, day.date))
        .reduce(math.max);
    final latest = usable
        .map((day) => _clockPosition(day.sleep!.wakeTime, day.date))
        .reduce(math.min);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DetailHeadline(
          eyebrow: 'Average asleep',
          color: colors.sleep,
          figure: HeroFigure.duration(average, size: HeroFigure.pageSize),
          sentence: _comparison(
            average,
            _averageMinutes(history.between(previous.from, previous.to)),
            previous.asComparison,
          ),
        ),
        const Gap(12),
        _ChartPanel(
          title: 'Time asleep',
          note:
              'The dashed line is your '
              '${Format.compactDuration(goalMinutes)} goal. A dot is a night '
              'without a full recording.',
          chart: SleepBarChart(
            key: ValueKey(('asleep', period.from)),
            bars: _bars(
              context,
              days,
              (day, open) => SleepBar(
                description:
                    '${Format.weekdayDate(day.date)} · '
                    '${Format.duration(day.sleep!.asleepMinutes)}',
                from: 0,
                to: day.sleep!.asleepMinutes.toDouble(),
                axisLabel: _axisLabel(day.date),
                onOpen: open,
              ),
            ),
            minimum: 0,
            maximum: scale.maximum,
            lines: scale.lines,
            color: colors.sleep,
            hint: 'Tap a night for details',
            openLabel: 'Open night',
            semanticLabel:
                'Time asleep each night. ${usable.length} nights, averaging '
                '${Format.duration(average)}.',
          ),
        ),
        const Gap(12),
        FactRow(
          facts: [
            Fact(
              label: 'Goal met',
              value:
                  '${usable.where((day) => day.sleep!.asleepMinutes >= goalMinutes).length}'
                  ' of ${usable.length}',
            ),
            Fact(
              label: 'Bedtime',
              value: _averageClock(usable.map((day) => day.sleep!.bedtime)),
            ),
            Fact(
              label: 'Wake-up',
              value: _averageClock(usable.map((day) => day.sleep!.wakeTime)),
            ),
          ],
        ),
        const Gap(12),
        _ChartPanel(
          title: 'Bedtime to wake-up',
          chart: SleepBarChart(
            key: ValueKey(('schedule', period.from)),
            bars: _bars(
              context,
              days,
              (day, open) => SleepBar(
                description:
                    '${Format.weekdayDate(day.date)} · '
                    '${Format.time(day.sleep!.bedtime)} – '
                    '${Format.time(day.sleep!.wakeTime)}',
                from: _clockPosition(day.sleep!.bedtime, day.date),
                to: _clockPosition(day.sleep!.wakeTime, day.date),
                axisLabel: _axisLabel(day.date),
                onOpen: open,
              ),
            ),
            minimum: latest - 45,
            maximum: earliest + 30,
            lines: _clockLines(earliest, latest),
            color: colors.sleep,
            hint: 'Level bars mean a regular schedule',
            openLabel: 'Open night',
            semanticLabel: 'Bedtime and wake-up time each night.',
          ),
        ),
      ],
    );
  }

  /// Whole hours between the earliest bedtime and the latest wake-up.
  static List<SleepGridLine> _clockLines(double earliest, double latest) {
    final step = earliest - latest > 16 * 60 ? 6 : 4;
    return [
      for (
        var hour = (-earliest / 60 / step).ceil() * step;
        hour <= -latest / 60;
        hour += step
      )
        (
          value: -hour * 60.0,
          label: Format.clockTime((hour + 12) % 24 * 60),
          goal: false,
        ),
    ];
  }
}

/// A calendar year, one bar per month.
class _YearSummary extends StatelessWidget {
  const _YearSummary({
    required this.period,
    required this.history,
    required this.today,
    required this.goalMinutes,
    required this.onMonthOpened,
  });

  final SleepPeriod period;
  final SleepHistory history;
  final DateTime today;
  final int goalMinutes;
  final ValueChanged<DateTime> onMonthOpened;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final usable = history
        .between(period.from, period.to)
        .where((day) => day.isUsable)
        .toList();
    final average = _averageMinutes(usable);
    if (average == null) return const _NoSleep();

    final months = [
      for (var month = 1; month <= 12; month++)
        (
          date: DateTime(period.from.year, month),
          minutes: _averageMinutes(
            usable.where((day) => day.date.month == month),
          ),
        ),
    ];
    final recorded = months.where((month) => month.minutes != null).toList();
    final longest = recorded.reduce((a, b) => b.minutes! > a.minutes! ? b : a);
    final shortest = recorded.reduce((a, b) => b.minutes! < a.minutes! ? b : a);
    final scale = _durationScale(
      recorded.map((month) => month.minutes!),
      goalMinutes,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DetailHeadline(
          eyebrow: 'Average asleep',
          color: colors.sleep,
          figure: HeroFigure.duration(average, size: HeroFigure.pageSize),
          sentence: recorded.length == 1
              ? 'Only ${Format.month(longest.date)} has recorded nights so far.'
              : 'Longest in ${Format.month(longest.date)}, shortest in '
                    '${Format.month(shortest.date)}.',
        ),
        const Gap(12),
        _ChartPanel(
          title: 'Monthly average',
          note:
              'The dashed line is your '
              '${Format.compactDuration(goalMinutes)} goal. A dot is a month '
              'with no recorded nights.',
          chart: SleepBarChart(
            key: ValueKey(('months', period.from)),
            bars: [
              for (final month in months)
                if (month.date.isAfter(today))
                  SleepBar.upcoming(axisLabel: Format.month(month.date)[0])
                else
                  SleepBar(
                    description:
                        '${Format.month(month.date)} · '
                        '${month.minutes == null ? 'not recorded' : Format.duration(month.minutes!)}',
                    from: month.minutes == null ? null : 0,
                    to: month.minutes?.toDouble(),
                    axisLabel: Format.month(month.date)[0],
                    onOpen: month.minutes == null
                        ? null
                        : () => onMonthOpened(month.date),
                  ),
            ],
            minimum: 0,
            maximum: scale.maximum,
            lines: scale.lines,
            color: colors.sleep,
            hint: 'Tap a month for details',
            openLabel: 'Open month',
            semanticLabel:
                'Average time asleep each month of ${period.from.year}.',
          ),
        ),
        const Gap(12),
        FactRow(
          facts: [
            Fact(label: 'Longest', value: Format.duration(longest.minutes!)),
            Fact(label: 'Shortest', value: Format.duration(shortest.minutes!)),
            Fact(label: 'Nights', value: '${usable.length}'),
          ],
        ),
      ],
    );
  }
}
