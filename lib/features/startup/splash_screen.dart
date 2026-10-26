import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';

/// A quiet breath, with the app's mint ring at the centre of daily wellbeing.
/// The three satellites are decorative, never simulated health readings.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.onRetry});

  final VoidCallback? onRetry;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6400),
  );
  bool? _reduced;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = Motion.reduced(context);
    if (_reduced == reduced) return;
    _reduced = reduced;
    if (reduced) {
      _entrance.value = 1;
      _breath.stop();
      _breath.value = 0;
    } else {
      _entrance.forward();
      _breath.repeat();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: colors.ground,
          ),
      child: Material(
        color: colors.ground,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.1, -0.25),
                  radius: 0.85,
                  colors: [
                    colors.accent.withValues(alpha: dark ? 0.10 : 0.07),
                    colors.ground.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxHeight < 560;
                  final artSize = math.min(
                    compact ? 190.0 : 270.0,
                    constraints.maxWidth * 0.72,
                  );
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 24,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ExcludeSemantics(
                            child: RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: Listenable.merge([
                                  _entrance,
                                  _breath,
                                ]),
                                builder: (context, _) => CustomPaint(
                                  size: Size.square(artSize),
                                  painter: _WellbeingPainter(
                                    progress: Curves.easeOutCubic.transform(
                                      _entrance.value,
                                    ),
                                    phase: _breath.value,
                                    colors: colors,
                                    dark: dark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? 12 : 22),
                          _arrive(
                            start: 0.12,
                            child: Text(
                              'RingBuddy',
                              textAlign: TextAlign.center,
                              style: text.headlineLarge?.copyWith(
                                fontSize: compact ? 32 : 38,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -1.6,
                                color: colors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _arrive(
                            start: 0.28,
                            child: Text(
                              'Small steps. Better days.',
                              textAlign: TextAlign.center,
                              style: text.bodyLarge?.copyWith(
                                color: colors.inkMuted,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? 24 : 36),
                          _arrive(
                            start: 0.42,
                            child: widget.onRetry != null
                                ? Column(
                                    children: [
                                      Semantics(
                                        liveRegion: true,
                                        child: Text(
                                          'Couldn’t get RingBuddy ready.',
                                          textAlign: TextAlign.center,
                                          style: text.bodyMedium,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextButton(
                                        onPressed: widget.onRetry,
                                        child: const Text('Try again'),
                                      ),
                                    ],
                                  )
                                : Text(
                                    'Your ring. Your data. Your buddy.',
                                    textAlign: TextAlign.center,
                                    style: text.bodySmall?.copyWith(
                                      color: colors.inkFaint,
                                      fontSize: 12,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _arrive({required double start, required Widget child}) {
    return AnimatedBuilder(
      animation: _entrance,
      child: child,
      builder: (context, child) {
        final t = Interval(
          start,
          1,
          curve: Curves.easeOutCubic,
        ).transform(_entrance.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

class _WellbeingPainter extends CustomPainter {
  const _WellbeingPainter({
    required this.progress,
    required this.phase,
    required this.colors,
    required this.dark,
  });

  final double progress;
  final double phase;
  final AppColors colors;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final unit = size.shortestSide / 270;
    final breath = (1 - math.cos(phase * 2 * math.pi)) / 2;
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.scale(unit * (0.94 + 0.06 * progress));

    // Wide, softly tinted fields keep the mark airy without a raster asset.
    canvas.drawCircle(
      Offset.zero,
      122,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colors.accent.withValues(alpha: (0.10 + breath * 0.04) * progress),
            colors.accent.withValues(alpha: 0),
          ],
        ).createShader(const Rect.fromLTWH(-122, -122, 244, 244)),
    );
    for (final radius in [98.0, 125.0]) {
      canvas.drawCircle(
        Offset.zero,
        radius + breath * 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = colors.accent.withValues(alpha: 0.10 * progress),
      );
    }

    final ringRadius = 65 + breath * 1.5;
    final ringRect = Rect.fromCircle(center: Offset.zero, radius: ringRadius);
    const start = -67 * math.pi / 180;
    const sweep = 315 * math.pi / 180;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 19
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? const [Color(0xFFB6F4DC), Color(0xFF5DD7BA), Color(0xFF278F91)]
            : const [Color(0xFF69CDB1), Color(0xFF199D83), Color(0xFF237B7C)],
      ).createShader(ringRect);
    canvas.drawArc(ringRect, start, sweep * progress, false, ringPaint);

    // The warm dot is the same companion accent as the launcher icon.
    final dotAngle = -math.pi / 2 + math.sin(phase * 2 * math.pi) * 0.10;
    canvas.drawCircle(
      Offset(math.cos(dotAngle), math.sin(dotAngle)) * ringRadius,
      8 * progress,
      Paint()..color = const Color(0xFFF3D99A),
    );

    // A single soft pulse through the centre suggests a rhythm, not a reading.
    final rhythm = Path()
      ..moveTo(-29, 1)
      ..lineTo(-15, 1)
      ..cubicTo(-12, 1, -10, -12, -7, -12)
      ..cubicTo(-4, -12, -2, 16, 2, 16)
      ..cubicTo(5, 16, 7, -5, 10, -5)
      ..cubicTo(12, -5, 14, 1, 17, 1)
      ..lineTo(29, 1);
    canvas.drawPath(
      rhythm,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = colors.accent.withValues(
          alpha: (0.5 + breath * 0.2) * progress,
        ),
    );

    final orbit = math.sin(phase * 2 * math.pi) * 0.035;
    _satellite(
      canvas,
      -145 * math.pi / 180 + orbit,
      colors.sleep,
      Icons.bedtime_outlined,
    );
    _satellite(
      canvas,
      -28 * math.pi / 180 + orbit,
      colors.alert,
      Icons.favorite_border_rounded,
    );
    _satellite(
      canvas,
      80 * math.pi / 180 + orbit,
      colors.activity,
      Icons.directions_walk_rounded,
    );
    canvas.restore();
  }

  void _satellite(Canvas canvas, double angle, Color color, IconData icon) {
    final position = Offset(math.cos(angle), math.sin(angle)) * 112;
    canvas.drawCircle(
      position,
      17 * progress,
      Paint()
        ..color = Color.alphaBlend(
          color.withValues(alpha: dark ? 0.12 : 0.07),
          colors.ground,
        ).withValues(alpha: progress),
    );
    final glyph = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          fontSize: 16,
          color: color.withValues(alpha: 0.85 * progress),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    glyph.paint(canvas, position - Offset(glyph.width / 2, glyph.height / 2));
    glyph.dispose();
  }

  @override
  bool shouldRepaint(covariant _WellbeingPainter old) =>
      old.progress != progress ||
      old.phase != phase ||
      old.colors != colors ||
      old.dark != dark;
}
