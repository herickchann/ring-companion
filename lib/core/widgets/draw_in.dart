import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:ring_companion/core/motion/motion.dart';

/// Runs a chart's opening draw once it can be seen.
///
/// Started on build, a chart below the fold has finished by the time anyone
/// scrolls to it. This waits until the chart is on screen, then takes [builder]
/// from 0 to 1. With reduced motion it is built at 1 from the first frame.
class DrawIn extends StatefulWidget {
  const DrawIn({
    super.key,
    required this.builder,
    this.replay,
    this.duration = Motion.scoreDraw,
    this.curve = Motion.drawCurve,
  });

  final Widget Function(BuildContext context, double progress) builder;

  /// Draws again whenever this changes, for a chart that moves to another day
  /// without being rebuilt from scratch.
  final Object? replay;
  final Duration duration;
  final Curve curve;

  @override
  State<DrawIn> createState() => _DrawInState();
}

class _DrawInState extends State<DrawIn> with SingleTickerProviderStateMixin {
  /// How much of a tall chart has to show before it starts.
  static const _enough = 24.0;

  late final AnimationController _controller;
  final List<ScrollPosition> _positions = [];
  Size _screen = Size.zero;
  bool _seen = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final view = View.of(context);
    _screen = view.physicalSize / view.devicePixelRatio;
    if (Motion.reduced(context)) {
      _seen = true;
      _controller.value = 1;
    }
    _unwatch();
    if (_seen) return;
    // Every scrollable above, because a tab or a day also pages sideways.
    var scrollable = Scrollable.maybeOf(context);
    while (scrollable != null) {
      _positions.add(scrollable.position..addListener(_scheduleCheck));
      scrollable = scrollable.context
          .findAncestorStateOfType<ScrollableState>();
    }
  }

  @override
  void didUpdateWidget(covariant DrawIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    if (oldWidget.replay != widget.replay &&
        _seen &&
        !Motion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _unwatch();
    _controller.dispose();
    super.dispose();
  }

  void _unwatch() {
    for (final position in _positions) {
      position.removeListener(_scheduleCheck);
    }
    _positions.clear();
  }

  /// Positions are only settled once the frame has been laid out.
  void _scheduleCheck() {
    if (_seen || _checking) return;
    _checking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      if (!mounted || _seen || !_isOnScreen()) return;
      _seen = true;
      _unwatch();
      _controller.forward();
    });
  }

  bool _isOnScreen() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final bounds = box.localToGlobal(Offset.zero) & box.size;
    final needed = bounds.height < _enough ? bounds.height : _enough;
    return bounds.top + needed <= _screen.height &&
        bounds.bottom >= needed &&
        bounds.center.dx >= 0 &&
        bounds.center.dx <= _screen.width;
  }

  @override
  Widget build(BuildContext context) => _PaintProbe(
    onPaint: _scheduleCheck,
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) =>
            widget.builder(context, widget.curve.transform(_controller.value)),
      ),
    ),
  );
}

/// Reports each paint. Content above can shrink and bring a chart into view
/// without any scrolling, and a repaint is the only sign of it.
class _PaintProbe extends SingleChildRenderObjectWidget {
  const _PaintProbe({required this.onPaint, required super.child});

  final VoidCallback onPaint;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPaintProbe(onPaint);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderPaintProbe renderObject,
  ) => renderObject.onPaint = onPaint;
}

class _RenderPaintProbe extends RenderProxyBox {
  _RenderPaintProbe(this.onPaint);

  VoidCallback onPaint;

  @override
  void paint(PaintingContext context, Offset offset) {
    onPaint();
    super.paint(context, offset);
  }
}
