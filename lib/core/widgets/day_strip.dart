import 'package:colmi_portal/core/feedback/haptics.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/core/theme/app_theme.dart';
import 'package:colmi_portal/data/local/app_database.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A scrolling run of recent days, newest on the right.
///
/// Every screen but Sleep could only ever show today — there was no control
/// anywhere in the app for opening yesterday, which made a month of stored
/// history unreachable from four of the five tabs. This is that control, and
/// it is deliberately quiet: a selected day is marked with a rule under its
/// numeral rather than a filled pill, because the strip sits directly beneath
/// a large title and two competing emphases there read as a toolbar.
class DayStrip extends StatefulWidget {
  const DayStrip({
    super.key,
    required this.selected,
    required this.onSelected,
    this.accent,
    this.days = 30,
  });

  final DateTime selected;
  final ValueChanged<DateTime> onSelected;
  final Color? accent;

  /// How far back the strip can be scrolled.
  final int days;

  @override
  State<DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<DayStrip> {
  static const _cellWidth = 46.0;

  late final ScrollController _controller = ScrollController(
    // Opens showing today at the right-hand edge rather than a month ago at
    // the left. Computed rather than jumped to after layout, so there is no
    // visible scroll on arrival.
    initialScrollOffset: _offsetFor(widget.days),
  );

  double _offsetFor(int days) {
    final total = days * _cellWidth + AppTheme.gutter * 2;
    final viewport = WidgetsBinding
            .instance.platformDispatcher.views.first.physicalSize.width /
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
    return (total - viewport).clamp(0.0, double.infinity);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = widget.accent ?? colors.ink;
    final today = startOfDay(DateTime.now());
    final selected = startOfDay(widget.selected);

    return SizedBox(
      height: 62,
      child: ListView.builder(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
        itemCount: widget.days,
        itemBuilder: (context, index) {
          final date = today.subtract(
            Duration(days: widget.days - 1 - index),
          );
          return _DayCell(
            date: date,
            width: _cellWidth,
            isSelected: date == selected,
            isToday: date == today,
            accent: accent,
            onTap: () {
              if (date == selected) return;
              Haptics.tap();
              widget.onSelected(date);
            },
          );
        },
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.width,
    required this.isSelected,
    required this.isToday,
    required this.accent,
    required this.onTap,
  });

  static final _initial = DateFormat('EEEEE');

  final DateTime date;
  final double width;
  final bool isSelected;
  final bool isToday;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    return Semantics(
      selected: isSelected,
      button: true,
      label: DateFormat('EEEE d MMMM').format(date),
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: width,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _initial.format(date).toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isSelected ? colors.inkMuted : colors.inkFaint,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '${date.day}',
                  style: AppTheme.numeral(theme.textTheme.titleMedium)
                      ?.copyWith(
                    color: isSelected ? colors.ink : colors.inkMuted,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                // The mark under the numeral carries two states at once: a
                // full rule for the day you are reading, a dot for today when
                // you have scrolled away from it.
                SizedBox(
                  height: 3,
                  child: isSelected
                      ? Container(
                          width: 18,
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        )
                      : isToday
                          ? Container(
                              width: 3,
                              decoration: BoxDecoration(
                                color: colors.inkFaint,
                                shape: BoxShape.circle,
                              ),
                            )
                          : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
