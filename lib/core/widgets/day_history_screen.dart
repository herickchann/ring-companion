import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';

/// The bar over any page that steps through the record: a title, the pager,
/// and an optional control between them.
AppBar historyAppBar(
  BuildContext context, {
  required String title,
  required Widget pager,
  PreferredSizeWidget? header,
  double? pagerHeight,
}) {
  pagerHeight ??= 52.0 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2);
  return AppBar(
    title: Text(title),
    bottom: PreferredSize(
      preferredSize: Size.fromHeight(
        pagerHeight + (header?.preferredSize.height ?? 0),
      ),
      child: Column(
        children: [
          ?header,
          SizedBox(
            height: pagerHeight,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: pager,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Calendar paging shared by every daily health history. The header stays
/// still while neighbouring days follow the finger, with their own scrolls.
class DayHistoryScreen extends ConsumerStatefulWidget {
  const DayHistoryScreen({
    super.key,
    required this.title,
    required this.initialDate,
    required this.dayBuilder,
    this.night = false,
    this.header,
    this.onDateChanged,
    this.pagerBuilder,
    this.pagerHeight,
  });

  final String title;
  final DateTime initialDate;
  final bool night;

  /// Held above the pager, for a page that offers more than single days.
  final PreferredSizeWidget? header;
  final ValueChanged<DateTime>? onDateChanged;

  /// Replaces the day pager, for a page that steps through days its own way.
  /// Give [pagerHeight] with it.
  final Widget Function(DateTime date, ValueChanged<DateTime> showDate)?
  pagerBuilder;
  final double? pagerHeight;

  final Widget Function(
    BuildContext context,
    DateTime date,
    ValueChanged<DateTime> showDate,
  )
  dayBuilder;

  @override
  ConsumerState<DayHistoryScreen> createState() => _DayHistoryScreenState();
}

class _DayHistoryScreenState extends ConsumerState<DayHistoryScreen> {
  late DateTime _date;
  late final PageController _pages;

  // Index in UTC, display in local calendar dates: DST must never skip a day.
  static int _pageFor(DateTime date) => DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(1970)).inDays;
  static DateTime _dateFor(int page) => DateTime(1970, 1, 1 + page);

  @override
  void initState() {
    super.initState();
    final page = _pageFor(
      widget.initialDate,
    ).clamp(0, _pageFor(ref.read(todayDateProvider)));
    _date = _dateFor(page);
    _pages = PageController(initialPage: page);
  }

  void _showDate(DateTime date) {
    final page = _pageFor(date).clamp(0, _pageFor(ref.read(todayDateProvider)));
    if (!_pages.hasClients) return;
    if (Motion.reduced(context) || (page - _pageFor(_date)).abs() > 1) {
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: historyAppBar(
      context,
      title: widget.title,
      header: widget.header,
      pagerHeight: widget.pagerHeight,
      pager:
          widget.pagerBuilder?.call(_date, _showDate) ??
          DayPager(date: _date, night: widget.night, onChanged: _showDate),
    ),
    body: FrostedBackdrop(
      child: PageView.builder(
        key: const ValueKey('day-history-pages'),
        controller: _pages,
        itemCount: _pageFor(ref.watch(todayDateProvider)) + 1,
        allowImplicitScrolling: true,
        onPageChanged: (page) {
          setState(() => _date = _dateFor(page));
          widget.onDateChanged?.call(_date);
        },
        itemBuilder: (context, page) =>
            widget.dayBuilder(context, _dateFor(page), _showDate),
      ),
    ),
  );
}

/// One day's independent scroll position, without another navigation header.
class DayHistoryContent extends StatelessWidget {
  const DayHistoryContent({
    super.key,
    required this.date,
    required this.children,
  });
  final DateTime date;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    key: PageStorageKey(date),
    primary: false,
    slivers: [
      ScreenContent(children: [const Gap(12), ...children]),
    ],
  );
}
