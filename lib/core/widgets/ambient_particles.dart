import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';

/// Sparse, slow-moving light behind the glass. Only this paint layer ticks;
/// content never rebuilds with it. Motion pauses with the app and hidden tabs.
class AmbientParticles extends StatefulWidget {
  const AmbientParticles({super.key});

  @override
  State<AmbientParticles> createState() => _AmbientParticlesState();
}

class _AmbientParticlesState extends State<AmbientParticles>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 48),
  );
  bool _foreground = true;
  bool _motionEnabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionEnabled =
        !Motion.reduced(context) && TickerMode.valuesOf(context).enabled;
    _updateMotion();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _updateMotion();
  }

  void _updateMotion() {
    if (_foreground && _motionEnabled) {
      if (!_drift.isAnimating) _drift.repeat();
    } else {
      _drift.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ParticlePainter(
            drift: _drift,
            color: context.colors.accent,
            dark: Theme.of(context).brightness == Brightness.dark,
          ),
          size: Size.infinite,
        ),
      ),
    ),
  );
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter({
    required this.drift,
    required this.color,
    required this.dark,
  }) : super(repaint: drift);

  final Animation<double> drift;
  final Color color;
  final bool dark;

  // Fixed seeds keep theme changes, navigation and screenshots consistent.
  static final _seeds = List.generate(22, (index) {
    final random = math.Random(71 + index * 53);
    return (
      x: random.nextDouble(),
      y: random.nextDouble(),
      radius: 0.8 + random.nextDouble() * 1.4,
      phase: random.nextDouble() * math.pi * 2,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final angle = drift.value * math.pi * 2;
    final paint = Paint();
    for (final seed in _seeds) {
      final point = Offset(
        seed.x * size.width + math.sin(angle + seed.phase) * 14,
        seed.y * size.height + math.cos(angle + seed.phase) * 24,
      );
      // Soft halos, without expensive per-particle image filters or sparkles.
      paint.color = color.withValues(alpha: dark ? 0.025 : 0.015);
      canvas.drawCircle(point, seed.radius * 4, paint);
      paint.color = color.withValues(alpha: dark ? 0.16 : 0.09);
      canvas.drawCircle(point, seed.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter old) =>
      old.color != color || old.dark != dark || old.drift != drift;
}
