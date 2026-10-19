import 'package:ring_companion/core/motion/motion.dart';
import 'package:flutter/material.dart';

/// Fades and lifts its child into place once, on a spring.
///
/// Used to stagger a screen's blocks by a beat each. The effect is only worth
/// having because it is cheap and brief — a page whose content arrives in
/// sequence reads as composed, while the same page arriving all at once reads
/// as a dump. Anything longer than this would read as waiting.
///
/// The child is laid out and painted from the first frame either way, so a
/// screenshot, a reduced-motion setting, or a rebuild mid-flight all show the
/// finished thing rather than an empty box.
class Entrance extends StatefulWidget {
  const Entrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.rise = 14,
  });

  final Widget child;
  final Duration delay;

  /// How far the child travels upward into place, in logical pixels.
  final double rise;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (Motion.reduced(context)) {
        _controller.value = 1;
        return;
      }
      if (widget.delay > Duration.zero) {
        await Future<void>.delayed(widget.delay);
        if (!mounted) return;
      }
      Motion.spring(context, _controller, description: Motion.gentle);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, widget.rise * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
