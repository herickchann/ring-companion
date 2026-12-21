import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:flutter/material.dart';

/// The shell for the pages that open from a Today card.
///
/// A plain bar rather than [AppScreen]'s large title: the page opens on its
/// own figure, and a large title stacked over a large figure would put two
/// headlines at the top of one screen. The bar holds the way back and the day
/// being read, and nothing else.
class DetailScreen extends StatelessWidget {
  const DetailScreen({
    super.key,
    required this.title,
    this.pager,
    this.bottomBar,
    this.actions,
    this.onRefresh,
    required this.children,
  });

  final String title;

  /// Absent on a page that reads a span of days rather than one.
  final DayPager? pager;
  final List<Widget> children;
  final Widget? bottomBar;
  final List<Widget>? actions;

  /// When set, the whole page pulls to refresh.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final scroll = CustomScrollView(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverAppBar(
          pinned: true,
          title: Text(title),
          actions: actions,
          bottom: pager == null
              ? null
              : PreferredSize(
                  preferredSize: Size.fromHeight(
                    52 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: pager!,
                  ),
                ),
        ),
        ScreenContent(children: [const Gap(12), ...children]),
        if (bottomBar != null)
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
          ),
      ],
    );

    return Scaffold(
      extendBody: bottomBar != null,
      bottomNavigationBar: bottomBar,
      body: FrostedBackdrop(
        child: onRefresh == null
            ? scroll
            : PullToRefresh(
                onRefresh: onRefresh!,
                edgeOffset: MediaQuery.paddingOf(context).top + kToolbarHeight,
                child: scroll,
              ),
      ),
    );
  }
}

/// Steps the page a day at a time, and jumps anywhere from the label.
///
/// The chevrons alone could only walk back one day per tap, which is why the
/// day views once swapped them for a strip of dates. The label opens a date
/// picker instead, so any day in the record is still a single choice away
/// without a row of numerals across the top of every page.
class DayPager extends StatelessWidget {
  const DayPager({
    super.key,
    required this.date,
    required this.onChanged,
    this.night = false,
  });

  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  /// Names the day as the night that ended on it: "Last night" for today.
  final bool night;

  /// How far back the picker reaches.
  static const _reachDays = 365;

  static String labelFor(DateTime date, {bool night = false}) {
    final today = startOfDay(DateTime.now());
    final day = startOfDay(date);
    if (day == today) return night ? 'Last night' : 'Today';
    if (!night && day == DateTime(today.year, today.month, today.day - 1)) {
      return 'Yesterday';
    }
    return '${Format.weekday(day)} ${Format.dayMonth(day)}';
  }

  void _step(int days) {
    Haptics.tap();
    // Calendar arithmetic rather than a 24-hour Duration, which lands on the
    // wrong day across a daylight-saving change.
    onChanged(DateTime(date.year, date.month, date.day + days));
  }

  /// Asks for a day up to a year back, or null when the same day or none was
  /// chosen.
  static Future<DateTime?> choose(BuildContext context, DateTime date) async {
    final today = startOfDay(DateTime.now());
    final first = DateTime(today.year, today.month, today.day - _reachDays);
    final picked = await showDatePicker(
      context: context,
      // The chevrons can walk past the picker's reach, and a picker opened
      // on a day outside its own range asserts.
      initialDate: date.isBefore(first) ? first : date,
      firstDate: first,
      lastDate: today,
    );
    if (picked == null) return null;
    final day = startOfDay(picked);
    return day == startOfDay(date) ? null : day;
  }

  Future<void> _pick(BuildContext context) async {
    final day = await choose(context, date);
    if (day != null) onChanged(day);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final isToday = startOfDay(date) == startOfDay(DateTime.now());
    final noun = night ? 'night' : 'day';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Previous $noun',
          onPressed: () => _step(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        Tooltip(
          message: 'Choose a $noun',
          child: InkWell(
            onTap: () => _pick(context),
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 72, minHeight: 44),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    labelFor(date, night: night),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Next $noun',
          onPressed: isToday ? null : () => _step(1),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

/// The head of a detail page: what the figure is, the figure, and one
/// sentence on what it means.
class DetailHeadline extends StatelessWidget {
  const DetailHeadline({
    super.key,
    required this.eyebrow,
    required this.color,
    required this.figure,
    required this.sentence,
    this.meter,
  });

  final String eyebrow;
  final Color color;
  final Widget figure;
  final String sentence;

  /// Set directly under the figure, for a figure that has a goal to be read
  /// against.
  final Widget? meter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DashboardPanel(
      accent: color,
      ambient: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: theme.textTheme.titleSmall?.copyWith(color: color),
          ),
          const SizedBox(height: 12),
          figure,
          if (meter != null) ...[const SizedBox(height: 16), meter!],
          const SizedBox(height: 12),
          Text(sentence, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
