import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/entrance.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Shared scroll and safe-area behavior for the main tabs, which open on their
/// own `PageHeading`. Pages pushed over them use `DetailScreen`.
///
/// The page scrolls up under the status bar rather than being cut off below
/// it. Once the heading has gone, a frosted bar carrying [title] takes its
/// place, so the tab keeps its name and the status bar keeps a surface.
class AppScreen extends StatefulWidget {
  const AppScreen({
    super.key,
    required this.title,
    required this.slivers,
    this.onRefresh,
  });

  /// The tab's name, as its `PageHeading` sets it.
  final String title;
  final List<Widget> slivers;

  /// When set, the whole page pulls to refresh.
  final Future<void> Function()? onRefresh;

  @override
  State<AppScreen> createState() => _AppScreenState();
}

class _AppScreenState extends State<AppScreen> {
  /// How far the heading travels before the bar starts to arrive, and how
  /// much further before it is fully there.
  static const _headingTravel = 40.0;
  static const _arrival = 24.0;

  /// 0 with the heading in view, 1 once the bar has replaced it.
  final _collapsed = ValueNotifier<double>(0);

  @override
  void dispose() {
    _collapsed.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    // Charts and pickers inside the page scroll too; only the page counts.
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _collapsed.value =
          ((notification.metrics.pixels - _headingTravel) / _arrival).clamp(
            0.0,
            1.0,
          );
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    final onRefresh = widget.onRefresh;
    final scroll = CustomScrollView(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: SizedBox(height: inset)),
        ...widget.slivers,
      ],
    );

    return Scaffold(
      body: FrostedBackdrop(
        child: Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: SafeArea(
                top: false,
                bottom: false,
                child: onRefresh == null
                    ? scroll
                    : PullToRefresh(
                        onRefresh: onRefresh,
                        edgeOffset: inset,
                        child: scroll,
                      ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _CollapsedTitleBar(
                title: widget.title,
                collapsed: _collapsed,
                inset: inset,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bar that stands in for a tab's heading once it has scrolled away.
class _CollapsedTitleBar extends StatelessWidget {
  const _CollapsedTitleBar({
    required this.title,
    required this.collapsed,
    required this.inset,
  });

  final String title;
  final ValueListenable<double> collapsed;
  final double inset;

  static const _height = 44.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final highContrast = MediaQuery.highContrastOf(context);
    final bar = Container(
      height: inset + _height,
      padding: EdgeInsets.only(top: inset),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.ground.withValues(alpha: highContrast ? 1 : 0.72),
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Text(
        title,
        style: Theme.of(context).appBarTheme.titleTextStyle,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      ),
    );

    // Nothing reads the heading out twice, and nothing under the bar is
    // kept from a finger: the page behind it still scrolls from here.
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ValueListenableBuilder<double>(
          valueListenable: collapsed,
          builder: (context, value, child) => value == 0
              ? const SizedBox.shrink()
              : Opacity(opacity: value, child: child),
          child: highContrast
              ? bar
              : ClipRect(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: bar,
                  ),
                ),
        ),
      ),
    );
  }
}

/// The app's pull to refresh, over a page that can always scroll.
class PullToRefresh extends StatelessWidget {
  const PullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.edgeOffset = 0,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  /// Where the page starts, when a pinned bar covers the top of it.
  final double edgeOffset;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    color: context.colors.accent,
    backgroundColor: context.colors.surface,
    edgeOffset: edgeOffset,
    onRefresh: () {
      // The pull is the request; the sync that ends it has its own success.
      Haptics.tap();
      return onRefresh();
    },
    child: child,
  );
}

/// Opts its child out of the page gutter so it can run to the screen edge.
///
/// Charts are the reason this exists. A 24-hour trace on a phone has barely
/// 350 logical pixels to work with, and spending 44 of them on symmetry costs
/// about an hour of the day at each end. Type stays in the gutter; marks do
/// not have to.
class FullBleed extends StatelessWidget {
  const FullBleed({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Lets a child that sits inside the gutter run to the screen edge anyway.
///
/// [FullBleed] works for a top-level child of [ScreenContent]; this works from
/// anywhere further down, which is what a chart nested under its own section
/// heading needs. The child is grown by a gutter on each side and centred, so
/// it lands exactly on the screen edges.
class EdgeToEdge extends StatelessWidget {
  const EdgeToEdge({
    super.key,
    required this.child,
    required this.height,
    this.gutter = AppTheme.gutter,
  });

  final Widget child;
  final double height;
  final double gutter;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth + gutter * 2;
          return OverflowBox(
            minWidth: width,
            maxWidth: width,
            minHeight: height,
            maxHeight: height,
            alignment: Alignment.center,
            child: child,
          );
        },
      ),
    );
  }
}

/// Page content at the standard gutter.
///
/// Children are guttered individually rather than the list as a whole, which
/// is what lets a single [FullBleed] chart sit between two guttered
/// paragraphs without the screen having to break itself into three slivers to
/// say so.
///
/// The bottom inset clears the navigation bar — content that stops exactly at
/// the last item reads as truncated on a scrolling page.
///
/// Blocks on screen when the page opens settle in one after another. Those
/// reached later by scrolling are already in place.
class ScreenContent extends StatefulWidget {
  const ScreenContent({super.key, required this.children});

  final List<Widget> children;

  @override
  State<ScreenContent> createState() => _ScreenContentState();
}

class _ScreenContentState extends State<ScreenContent> {
  static const _beat = Duration(milliseconds: 35);
  static const _maxBeats = 6;

  bool _opening = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _opening = false);
  }

  Widget _arriving(int index, Widget child) => child is Gap
      ? child
      : Entrance(
          // Every other child is a gap.
          delay: _beat * math.min(index ~/ 2, _maxBeats),
          isActive: () => _opening,
          child: child,
        );

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      // extendBody supplies the dock's actual height here, including the
      // system gesture inset and large labels. The final row can scroll clear.
      padding: EdgeInsets.only(
        top: 2,
        bottom: 24 + MediaQuery.paddingOf(context).bottom,
      ),
      sliver: SliverList.list(
        children: [
          for (final (index, child) in widget.children.indexed)
            if (child is FullBleed)
              child
            else
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.gutter,
                ),
                child: _arriving(index, child),
              ),
        ],
      ),
    );
  }
}

/// Vertical rhythm between blocks, so screens stop hand-picking gaps.
///
/// Editorial spacing is larger than card spacing: what separates two sections
/// on a page with no borders is the air between them, so there has to be
/// enough of it to do the work a border used to.
class Gap extends StatelessWidget {
  const Gap([this.size = 20, this.horizontal = false]) : super(key: null);

  /// Between two sections of a page.
  const Gap.section({super.key}) : size = 28, horizontal = false;

  /// Between a heading and the thing it heads.
  const Gap.tight({super.key}) : size = 12, horizontal = false;

  final double size;
  final bool horizontal;

  @override
  Widget build(BuildContext context) =>
      horizontal ? SizedBox(width: size) : SizedBox(height: size);
}
