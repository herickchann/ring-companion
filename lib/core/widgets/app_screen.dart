import 'dart:math' as math;

import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/entrance.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:flutter/material.dart';

/// Shared scroll and safe-area behavior for the main tabs, which open on their
/// own `PageHeading`. Pages pushed over them use `DetailScreen`.
class AppScreen extends StatelessWidget {
  const AppScreen({super.key, required this.slivers, this.onRefresh});

  final List<Widget> slivers;

  /// When set, the whole page pulls to refresh.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final scroll = CustomScrollView(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      slivers: slivers,
    );

    return Scaffold(
      body: FrostedBackdrop(
        child: SafeArea(
          bottom: false,
          child: onRefresh == null
              ? scroll
              : PullToRefresh(onRefresh: onRefresh!, child: scroll),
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
