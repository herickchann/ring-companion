import 'package:ring_companion/core/motion/motion.dart';
import 'package:flutter/material.dart';

/// Settles its child into place once, without hiding readable content.
///
/// Used to stagger a screen's blocks by a beat each. The effect is only worth
/// having because it is cheap and brief — a page whose content arrives in
/// sequence reads as composed, while the same page arriving all at once reads
/// as a dump. Anything longer than this would read as waiting.
///
/// No opacity animation: readings are visible on the first frame.
class Entrance extends StatefulWidget {
  const Entrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.rise = 8,
    this.isActive,
  });

  final Widget child;
  final Duration delay;

  /// How far the child travels upward into place, in logical pixels.
  final double rise;

  /// Asked once, when the child is first built. False leaves it in place, for
  /// a list item reached by scrolling after the page has already arrived.
  final ValueGetter<bool>? isActive;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  static const _settle = Duration(milliseconds: 460);

  late final AnimationController _controller;
  late final Animation<double> _position;

  @override
  void initState() {
    super.initState();
    // The delay is part of the run rather than a timer, so nothing is left
    // pending when the page closes early.
    final total = widget.delay + _settle;
    _controller = AnimationController(vsync: this, duration: total);
    _position = _controller.drive(
      CurveTween(
        curve: Interval(
          widget.delay.inMicroseconds / total.inMicroseconds,
          1,
          curve: Motion.drawCurve,
        ),
      ),
    );
    if (widget.isActive?.call() ?? true) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, widget.rise * (1 - _position.value)),
        child: child,
      ),
      child: widget.child,
    );
  }
}
