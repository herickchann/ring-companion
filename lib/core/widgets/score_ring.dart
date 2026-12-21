import 'dart:math' as math;
import 'package:ring_companion/core/theme/app_theme.dart';

import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/animated_counter.dart';
import 'package:ring_companion/core/widgets/glow.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:flutter/material.dart';

/// The headline score dial.
///
/// Three states, and the difference between them matters: a real score sweeps
/// its arc; a score still gathering history shows a segmented arc filling one
/// notch per night recorded; a stream with no data shows an empty track and
/// says why rather than displaying a zero.
class ScoreRing extends StatefulWidget {
  const ScoreRing({
    super.key,
    required this.score,
    required this.color,
    this.size = 180,
    this.strokeWidth = 12,
    this.delay = Duration.zero,
    this.onTap,
    this.compact = false,
  });

  final DailyScore score;
  final Color color;
  final double size;
  final double strokeWidth;
  final Duration delay;
  final VoidCallback? onTap;

  /// Compact rings drop the label line and shrink the numeral.
  final bool compact;

  @override
  State<ScoreRing> createState() => _ScoreRingState();
}

class _ScoreRingState extends State<ScoreRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.scoreDraw,
  );

  /// The controller drives the sweep directly: the spring supplies the
  /// easing, and layering a curve on top of it would ease an already-eased
  /// motion into mush.
  Animation<double> get _sweep => _controller;

  /// A short outward glow as the arc lands, so completion is felt rather than
  /// just observed.
  late final Animation<double> _bloom = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.72, 1, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    // Deferred a frame: the spring asks MediaQuery whether the platform wants
    // reduced motion, which is not safe to read during initState.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  Future<void> _start() async {
    if (widget.delay > Duration.zero) {
      await Future<void>.delayed(widget.delay);
      if (!mounted) return;
    }
    final settled = Motion.spring(context, _controller);

    // Only the headline ring reports its landing. The Today screen draws
    // three at once, and three impacts in half a second is a buzz, not
    // feedback.
    if (widget.compact ||
        widget.score.availability != ScoreAvailability.ready) {
      return;
    }
    try {
      await settled.orCancel;
      if (mounted) Haptics.land();
    } on TickerCanceled {
      // A newer score superseded this draw; that one will land instead.
    }
  }

  @override
  void didUpdateWidget(covariant ScoreRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.score.value != widget.score.value ||
        oldWidget.score.availability != widget.score.availability) {
      _controller.value = 0;
      _start();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduced = Motion.reduced(context);
    final score = widget.score;

    final progress = switch (score.availability) {
      ScoreAvailability.ready => score.value / 100,
      ScoreAvailability.buildingBaseline =>
        score.nightsRequired == 0
            ? 0.0
            : score.nightsRecorded / score.nightsRequired,
      ScoreAvailability.noData => 0.0,
    };

    return Semantics(
      button: widget.onTap != null,
      label: _semanticsLabel(score),
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final t = reduced ? 1.0 : _sweep.value;
              return CustomPaint(
                painter: _ScoreRingPainter(
                  progress: (progress * t).clamp(0.0, 1.0),
                  color: widget.color,
                  trackColor: colors.line,
                  strokeWidth: widget.strokeWidth,
                  bloom: reduced ? 0 : _bloom.value,
                  glow: context.glow,
                  segments:
                      score.availability == ScoreAvailability.buildingBaseline
                      ? score.nightsRequired
                      : 0,
                ),
                child: child,
              );
            },
            child: Center(child: _centre(context, score, colors)),
          ),
        ),
      ),
    );
  }

  Widget _centre(BuildContext context, DailyScore score, AppColors colors) {
    final theme = Theme.of(context);

    return switch (score.availability) {
      ScoreAvailability.ready => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedCounter(
            value: score.value,
            style: AppTheme.numeral(
              widget.compact
                  ? theme.textTheme.headlineMedium
                  : theme.textTheme.displaySmall,
            )?.copyWith(fontWeight: FontWeight.w700, height: 1),
          ),
          if (!widget.compact) ...[
            const SizedBox(height: 2),
            Text(
              score.label,
              style: theme.textTheme.labelSmall?.copyWith(color: widget.color),
            ),
          ],
        ],
      ),
      ScoreAvailability.buildingBaseline => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${score.nightsRecorded}',
              style: AppTheme.numeral(
                theme.textTheme.headlineMedium,
              )?.copyWith(fontWeight: FontWeight.w700, height: 1),
            ),
            Text(
              'of ${score.nightsRequired} nights',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
      ScoreAvailability.noData => Icon(
        Icons.remove,
        color: colors.inkFaint,
        size: widget.compact ? 20 : 28,
      ),
    };
  }

  String _semanticsLabel(DailyScore score) => switch (score.availability) {
    ScoreAvailability.ready =>
      '${score.kind.label} score ${score.value}, ${score.label}',
    ScoreAvailability.buildingBaseline =>
      '${score.kind.label} still learning your normal, '
          '${score.nightsRecorded} of ${score.nightsRequired} nights',
    ScoreAvailability.noData => '${score.kind.label}, no data yet',
  };
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
    required this.bloom,
    required this.glow,
    required this.segments,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;
  final double bloom;
  final double glow;

  /// Non-zero draws a segmented track, one notch per required night.
  final int segments;

  static const _start = -math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: centre, radius: radius);

    if (segments > 0) {
      _paintSegmented(canvas, rect);
      return;
    }

    // A halo just outside the track. It is what stops a flat stroked circle
    // reading as a progress bar bent into a loop — the dial appears to sit in
    // its own light rather than on the page.
    if (progress > 0) {
      final haloR = radius * 1.24;
      canvas.drawCircle(
        centre,
        haloR,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0),
              color.withValues(alpha: 0.13 + bloom * 0.05),
            ],
            stops: const [0.62, 1],
          ).createShader(Rect.fromCircle(center: centre, radius: haloR)),
      );
    }

    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = trackColor,
    );

    if (progress <= 0) return;

    // A soft bloom of the domain colour behind the arc as it completes.
    if (bloom > 0) {
      canvas.drawArc(
        rect,
        _start,
        2 * math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = strokeWidth + (bloom * 10)
          ..color = color.withValues(alpha: 0.16 * (1 - bloom))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 + bloom * 8),
      );
    }

    canvas.drawArc(
      rect,
      _start,
      2 * math.pi * progress,
      false,
      glowPaint(color, glow, blur: strokeWidth * 0.6)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth,
    );
    canvas.drawArc(
      rect,
      _start,
      2 * math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth
        // A diagonal wash rather than a sweep. The arc travels through two
        // neighbouring hues on its way round — teal to cyan to blue for
        // readiness — so the stroke reads as a lit surface instead of a
        // painted line. Derived from the domain colour, so activity's amber
        // and sleep's violet each travel through their own neighbours.
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color,
            _shiftHue(color, 22, 0.02),
            _shiftHue(color, 48, 0.04),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );
  }

  /// Moves a colour along the wheel without leaving its family.
  static Color _shiftHue(Color color, double degrees, double lighten) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withHue((hsl.hue + degrees) % 360)
        .withLightness((hsl.lightness + lighten).clamp(0.0, 1.0))
        .toColor();
  }

  void _paintSegmented(Canvas canvas, Rect rect) {
    const gap = 0.055;
    final sweep = (2 * math.pi / segments) - gap;
    final filled = (progress * segments).round();

    for (var i = 0; i < segments; i++) {
      final angle = _start + i * (2 * math.pi / segments) + gap / 2;
      canvas.drawArc(
        rect,
        angle,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = strokeWidth
          ..color = i < filled ? color : trackColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter old) =>
      old.progress != progress ||
      old.bloom != bloom ||
      old.glow != glow ||
      old.color != color ||
      old.segments != segments;
}
