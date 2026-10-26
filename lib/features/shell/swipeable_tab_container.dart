import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/motion/motion.dart';

/// Keeps the router's branch navigators mounted as horizontally paged tabs.
/// Both dock taps and drags use the same controller and preserve tab state.
class SwipeableTabContainer extends StatefulWidget {
  const SwipeableTabContainer({
    super.key,
    required this.navigationShell,
    required this.children,
  });

  final StatefulNavigationShell navigationShell;
  final List<Widget> children;

  @override
  State<SwipeableTabContainer> createState() => _SwipeableTabContainerState();
}

class _SwipeableTabContainerState extends State<SwipeableTabContainer> {
  late final PageController _pages;
  late int _visibleIndex;
  late int _targetIndex;
  int _transition = 0;
  bool _movingToTab = false;

  @override
  void initState() {
    super.initState();
    _visibleIndex = _targetIndex = widget.navigationShell.currentIndex;
    _pages = PageController(initialPage: _visibleIndex);
  }

  @override
  void didUpdateWidget(covariant SwipeableTabContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = widget.navigationShell.currentIndex;
    if (target != _targetIndex) {
      _targetIndex = target;
      if (target != _visibleIndex || _movingToTab) _showTab(target);
    }
  }

  Future<void> _showTab(int index) async {
    final transition = ++_transition;
    _movingToTab = true;
    if (Motion.reduced(context)) {
      _pages.jumpToPage(index);
    } else {
      await _pages.animateToPage(
        index,
        duration: Motion.transition,
        curve: Motion.transitionCurve,
      );
    }
    if (mounted && transition == _transition) _movingToTab = false;
  }

  bool _onScroll(ScrollNotification notification) {
    // A finger can take over a dock animation. From then on the page under
    // that finger, rather than the original destination, owns the route.
    if (notification.depth == 0 &&
        notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _transition++;
      _movingToTab = false;
    }
    if (notification.depth == 0 &&
        notification is ScrollEndNotification &&
        !_movingToTab) {
      _selectVisibleTab();
    }
    return false;
  }

  void _selectVisibleTab() {
    if (_visibleIndex == widget.navigationShell.currentIndex) return;
    _targetIndex = _visibleIndex;
    Haptics.tap();
    widget.navigationShell.goBranch(_visibleIndex);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: PageView(
          key: const ValueKey('main-tab-pages'),
          controller: _pages,
          allowImplicitScrolling: true,
          onPageChanged: (index) {
            _visibleIndex = index;
            if (!_movingToTab) _selectVisibleTab();
          },
          children: [
            for (var i = 0; i < widget.children.length; i++)
              TickerMode(
                enabled: i == widget.navigationShell.currentIndex,
                child: ExcludeFocus(
                  excluding: i != widget.navigationShell.currentIndex,
                  child: widget.children[i],
                ),
              ),
          ],
        ),
      );
}
