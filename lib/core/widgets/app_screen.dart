import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:flutter/material.dart';

/// The one page shell.
///
/// Every screen used to invent its own header — Today had a pinned sliver
/// bar, everything else a flat [AppBar] — so moving between tabs changed the
/// furniture as well as the content. One shell means the title lands in the
/// same place, the gutters match, and a screen's identity comes from what it
/// shows rather than from how it framed itself.
class AppScreen extends StatelessWidget {
  const AppScreen({
    super.key,
    required this.title,
    required this.slivers,
    this.actions,
    this.onRefresh,
    this.leading,
    this.compactHeader = false,
    this.headerSliver,
  });

  final String title;
  final List<Widget> slivers;
  final List<Widget>? actions;

  /// When set, the whole page pulls to refresh.
  final Future<void> Function()? onRefresh;

  final Widget? leading;
  final bool compactHeader;

  /// A page can supply a responsive header while keeping the shared scroll
  /// and refresh behavior.
  final Widget? headerSliver;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final scroll = CustomScrollView(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      slivers: [
        headerSliver ??
            SliverAppBar(
              pinned: true,
              leading: leading,
              expandedHeight: compactHeader ? 56 : 126,
              // Must not fall under the toolbar height the app bar is built at —
              // SliverAppBar asserts on it, and the default toolbar is 56.
              collapsedHeight: 56,
              actions: actions,
              title: compactHeader ? Text(title) : null,
              // The title starts large and shrinks into the bar as the page
              // scrolls, so the screen announces itself once and then gets out of
              // the way rather than holding a fixed band of chrome forever.
              flexibleSpace: compactHeader
                  ? null
                  : FlexibleSpaceBar(
                      // FlexibleSpaceBar keeps its own centreing and ignores the app
                      // bar theme's, so on macOS the large title drifted to the middle
                      // while every other heading on the page stayed left.
                      centerTitle: false,
                      expandedTitleScale: 2.05,
                      titlePadding: const EdgeInsets.fromLTRB(
                        AppTheme.gutter,
                        0,
                        AppTheme.gutter,
                        15,
                      ),
                      title: Text(title),
                    ),
            ),
        ...slivers,
      ],
    );

    return Scaffold(
      body: FrostedBackdrop(
        child: onRefresh == null
            ? scroll
            : RefreshIndicator(
                color: colors.deep,
                backgroundColor: colors.surface,
                onRefresh: onRefresh!,
                child: scroll,
              ),
      ),
    );
  }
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
class ScreenContent extends StatelessWidget {
  const ScreenContent({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.only(top: 2, bottom: 52),
      sliver: SliverList.list(
        children: [
          for (final child in children)
            if (child is FullBleed)
              child
            else
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.gutter,
                ),
                child: child,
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
  const Gap.section({super.key}) : size = 40, horizontal = false;

  /// Between a heading and the thing it heads.
  const Gap.tight({super.key}) : size = 12, horizontal = false;

  final double size;
  final bool horizontal;

  @override
  Widget build(BuildContext context) =>
      horizontal ? SizedBox(width: size) : SizedBox(height: size);
}
