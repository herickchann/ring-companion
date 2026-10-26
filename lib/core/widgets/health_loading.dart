import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';

/// A quiet breathing halo and six drifting motes. Only mounted while loading;
/// isolated from the surrounding readings and static with reduced motion.
class HealthLoading extends StatefulWidget {
  const HealthLoading({super.key, this.size = 48, this.color});

  final double size;
  final Color? color;

  @override
  State<HealthLoading> createState() => _HealthLoadingState();
}

class _HealthLoadingState extends State<HealthLoading>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: Motion.loadingBreath,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context) || !TickerMode.valuesOf(context).enabled) {
      _pulse.stop();
      _pulse.value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) => CustomPaint(
            painter: _HaloPainter(
              phase: _pulse.value,
              color: widget.color ?? context.colors.accent,
            ),
          ),
        ),
      ),
    ),
  );
}

class _HaloPainter extends CustomPainter {
  const _HaloPainter({required this.phase, required this.color});
  final double phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final breath = (1 - math.cos(phase * math.pi * 2)) / 2;
    final radius = size.shortestSide * (0.25 + breath * 0.025);
    canvas.drawCircle(
      center,
      size.shortestSide * 0.48,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.06 + breath * 0.07),
            color.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = color.withValues(alpha: 0.45 + breath * 0.25);
    canvas.drawCircle(center, radius, ring);
    for (var i = 0; i < 6; i++) {
      final angle = (i / 6 + phase * 0.18) * math.pi * 2;
      final orbit =
          size.shortestSide *
          (0.37 + 0.025 * math.sin(angle + phase * math.pi * 2));
      final point = center + Offset(math.cos(angle), math.sin(angle)) * orbit;
      canvas.drawCircle(
        point,
        1.0 + (i % 3) * 0.3,
        Paint()..color = color.withValues(alpha: 0.25 + (i % 3) * 0.15),
      );
    }
  }

  @override
  bool shouldRepaint(_HaloPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.color != color;
}
