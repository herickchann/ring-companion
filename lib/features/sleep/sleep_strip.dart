import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/domain/models/sleep_history.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/features/sleep/sleep_period.dart';

/// The pager over the sleep page: a row of nights, weeks, months or years,
/// each with a small bar of how long it was asleep. Tap one to read it, or
/// swipe the row for the ones before.
///
/// It names what is shown above the row, and the bars let a short night be
/// spotted before it is opened.
class SleepStrip extends ConsumerStatefulWidget {
  const SleepStrip({
    super.key,
    required this.range,
    required this.date,
    required this.onChanged,
  });

  final SleepRange range;

  /// Any day inside the night or period being read.
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  static const _captionHeight = 36.0;
  static const _barHeight = 28.0;
  static const _labelHeight = 16.0;

  /// Kept with the text scale the strip allows itself, so the bar it sits in
  /// grows with it.
  static double _scale(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.4);

  /// The height the strip needs in the app bar, its space below included.
  static double heightFor(BuildContext context) {
    final scale = _scale(context);
    return (_captionHeight + _labelHeight * 2) * scale + _barHeight + 52;
  }

  @override
  ConsumerState<SleepStrip> createState() => _SleepStripState();
}

/// One night or period in the strip.
class _Slot {
  const _Slot({
    required this.period,
    required this.date,
    required this.top,
    required this.bottom,
    required this.description,
    required this.minutes,
    required this.enabled,
  });

  final SleepPeriod period;

  /// The day shown when the slot is chosen.
  final DateTime date;
  final String top;
  final String bottom;
  final String description;
  final int? minutes;
  final bool enabled;
}

class _SleepStripState extends ConsumerState<SleepStrip> {
  late final PageController _pages;

  DateTime get _today => ref.read(todayDateProvider);

  @override
  void initState() {
    super.initState();
    _pages = PageController(initialPage: _pageOf(widget.date, _today));
  }

  @override
  void didUpdateWidget(SleepStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    final page = _pageOf(widget.date, _today);
    if (!_pages.hasClients || _pages.page?.round() == page) return;
    if (Motion.reduced(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: Motion.transition,
        curve: Motion.transitionCurve,
      );
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  static int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  /// Pages count back from the newest, which holds today.
  int _pageOf(DateTime date, DateTime today) => switch (widget.range) {
    SleepRange.night => _daysBetween(date, today) ~/ 7,
    SleepRange.week => _daysBetween(date, today) ~/ 7 ~/ 4,
    SleepRange.month => today.year - date.year,
    SleepRange.year => (today.year - date.year) ~/ 5,
  };

  List<_Slot> _slots(
    int page,
    DateTime today,
    SleepHistory? history,
    int goalMinutes,
  ) {
    SleepPeriod period(DateTime date) =>
        SleepPeriod.containing(date, range: widget.range, today: today);
    final first = history?.firstDate;
    final List<SleepPeriod> periods = switch (widget.range) {
      SleepRange.night => [
        for (var i = 6; i >= 0; i--)
          period(DateTime(today.year, today.month, today.day - page * 7 - i)),
      ],
      SleepRange.week => [
        for (var i = 3; i >= 0; i--)
          period(
            DateTime(today.year, today.month, today.day - (page * 4 + i) * 7),
          ),
      ],
      SleepRange.month => [
        for (var month = 1; month <= 12; month++)
          period(DateTime(today.year - page, month)),
      ],
      SleepRange.year => [
        for (var i = 4; i >= 0; i--)
          period(DateTime(today.year - page * 5 - i)),
      ],
    };

    return [
      for (final period in periods)
        () {
          final started = !period.from.isAfter(today);
          final minutes = history == null || !started
              ? null
              : _averageMinutes(
                  history.between(
                    period.from,
                    period.to.isAfter(today) ? today : period.to,
                  ),
                );
          final name = switch (widget.range) {
            SleepRange.night => Format.weekdayDate(period.from),
            SleepRange.week =>
              '${Format.dayMonth(period.from)} – ${Format.dayMonth(period.to)}',
            SleepRange.month => Format.monthYear(period.from),
            SleepRange.year => '${period.from.year}',
          };
          return _Slot(
            period: period,
            date: period.to.isAfter(today) ? today : period.to,
            top: switch (widget.range) {
              SleepRange.night => Format.weekday(period.from)[0],
              SleepRange.week => Format.month(period.from).substring(0, 3),
              SleepRange.month => Format.month(period.from)[0],
              SleepRange.year => '${period.from.year}',
            },
            bottom: switch (widget.range) {
              SleepRange.night => '${period.from.day}',
              SleepRange.week => '${period.from.day}–${period.to.day}',
              SleepRange.month || SleepRange.year => '',
            },
            description: minutes == null
                ? '$name, not recorded'
                : '$name, ${Format.duration(minutes)} asleep',
            minutes: minutes,
            // Nights can be read before the first record, as the day pages
            // can. Longer periods stop at the record's start.
            enabled:
                started &&
                (widget.range == SleepRange.night ||
                    first == null ||
                    !period.to.isBefore(first)),
          );
        }(),
    ];
  }

  static int? _averageMinutes(List<SleepDay> days) {
    final usable = days.where((day) => day.isUsable);
    if (usable.isEmpty) return null;
    return (usable.fold(0, (sum, day) => sum + day.sleep!.asleepMinutes) /
            usable.length)
        .round();
  }

  void _choose(_Slot slot) {
    Haptics.tap();
    widget.onChanged(slot.date);
  }

  /// A swipe to other nights or periods reads the one in the same place, so
  /// a swipe back returns to where it began.
  void _swiped(int page, List<_Slot> slots) {
    final today = _today;
    if (page == _pageOf(widget.date, today)) return;
    final selected = SleepPeriod.containing(
      widget.date,
      range: widget.range,
      today: today,
    ).from;
    final oldSlots = _slots(_pageOf(widget.date, today), today, null, 0);
    final index = oldSlots
        .indexWhere((slot) => slot.period.from == selected)
        .clamp(0, slots.length - 1);
    final target = slots[index].enabled
        ? slots[index]
        : slots.lastWhere((slot) => slot.enabled, orElse: () => slots[index]);
    if (target.enabled) _choose(target);
  }

  Future<void> _pickNight() async {
    final day = await DayPager.choose(context, widget.date);
    if (day != null) widget.onChanged(day);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final today = ref.watch(todayDateProvider);
    final history = ref.watch(sleepHistoryProvider).value;
    final goalMinutes =
        (ref.watch(userProfileProvider).value ?? const UserProfile())
            .sleepGoalMinutes;
    final scale = SleepStrip._scale(context);
    final selected = SleepPeriod.containing(
      widget.date,
      range: widget.range,
      today: today,
    );
    final first = history?.firstDate;
    final pageCount =
        [
          _pageOf(widget.date, today),
          if (first != null) _pageOf(first, today),
        ].reduce((a, b) => a > b ? a : b) +
        1;

    final label = widget.range == SleepRange.night
        ? DayPager.labelFor(widget.date, night: true)
        : selected.labelFor(today);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
        child: Column(
          children: [
            SizedBox(
              height: SleepStrip._captionHeight * scale,
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (widget.range == SleepRange.night)
                    IconButton(
                      tooltip: 'Choose a night',
                      visualDensity: VisualDensity.compact,
                      onPressed: _pickNight,
                      icon: const Icon(Icons.calendar_today_outlined, size: 20),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                reverse: true,
                itemCount: pageCount,
                onPageChanged: (page) =>
                    _swiped(page, _slots(page, today, history, goalMinutes)),
                itemBuilder: (context, page) {
                  final slots = _slots(page, today, history, goalMinutes);
                  return Row(
                    children: [
                      for (final slot in slots)
                        Expanded(
                          child: _SlotCell(
                            slot: slot,
                            selected: slot.period.from == selected.from,
                            goalMinutes: goalMinutes,
                            onTap: slot.enabled ? () => _choose(slot) : null,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _SlotCell extends StatelessWidget {
  const _SlotCell({
    required this.slot,
    required this.selected,
    required this.goalMinutes,
    required this.onTap,
  });

  final _Slot slot;
  final bool selected;
  final int goalMinutes;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final ink = onTap == null
        ? colors.inkFaint.withValues(alpha: 0.5)
        : selected
        ? colors.accent
        : colors.inkMuted;
    final minutes = slot.minutes;
    // The goal sits three quarters up, so a night over it still has room.
    final fill = minutes == null
        ? 0.0
        : (minutes / (goalMinutes / 0.75)).clamp(0.12, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        button: true,
        selected: selected,
        enabled: onTap != null,
        label: slot.description,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppTheme.controlRadius),
            child: AnimatedContainer(
              duration: Motion.scaled(context, Motion.quick),
              decoration: BoxDecoration(
                color: selected ? colors.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(AppTheme.controlRadius),
              ),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  Text(
                    slot.top,
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(color: ink),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: SleepStrip._barHeight,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: minutes == null
                          ? Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: colors.lineStrong,
                                shape: BoxShape.circle,
                              ),
                            )
                          : AnimatedContainer(
                              duration: Motion.scaled(
                                context,
                                Motion.transition,
                              ),
                              curve: Motion.drawCurve,
                              width: 8,
                              height: SleepStrip._barHeight * fill,
                              decoration: BoxDecoration(
                                color: selected
                                    ? colors.sleep
                                    : colors.sleep.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    slot.bottom,
                    maxLines: 1,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: selected ? colors.accent : colors.ink,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
