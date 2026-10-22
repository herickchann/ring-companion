import 'dart:math' as math;

import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// The dial a timed measurement runs inside.
///
/// A raw sensor reading is a poor thing to look at on its own: the ring's
/// first packets swing hard — 71, 95, 130, 119 — before the sensor settles,
/// so a bare live number reads as broken even when it is working. Giving the
/// reading a visible start, a filling arc and an end turns that noise into
/// progress, and earns the app the right to report one settled figure instead
/// of whichever sample happened to arrive last.
class MeasurementDial extends StatefulWidget {
  const MeasurementDial({
    super.key,
    required this.progress,
    required this.color,
    this.value,
    this.unit,
    this.pulseBpm,
    this.size = 210,
  });

  /// 0 to 1 through the measurement window.
  final double progress;

  final Color color;

  /// The figure at the centre. Null shows a dash.
  final String? value;
  final String? unit;

  /// When set, the centre thumps once per beat at this rate — the reading
  /// made physical, which is the whole reason a pulse is worth animating.
  final int? pulseBpm;

  final double size;

  @override
  State<MeasurementDial> createState() => _MeasurementDialState();
}

class _MeasurementDialState extends State<MeasurementDial>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: _beatPeriod,
  );

  /// One cycle per beat, clamped so an implausible reading cannot drive the
  /// animation into a strobe.
  Duration get _beatPeriod {
    final bpm = widget.pulseBpm;
    if (bpm == null || bpm <= 0) return const Duration(milliseconds: 1500);
    return Duration(milliseconds: (60000 / bpm).round().clamp(320, 2000));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant MeasurementDial old) {
    super.didUpdateWidget(old);
    if (old.pulseBpm != widget.pulseBpm) {
      _syncPulse();
    }
  }

  void _syncPulse() {
    _pulse.duration = _beatPeriod;
    if ((widget.pulseBpm ?? 0) > 0 && !Motion.reduced(context)) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final reduced = Motion.reduced(context);

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          // A heartbeat is a sharp contraction and a slow relax, not a sine
          // wave — cubing the falling edge is what makes it read as a thump.
          final beat = reduced ? 0.0 : math.pow(1 - _pulse.value, 3).toDouble();
          return CustomPaint(
            painter: _DialPainter(
              progress: widget.progress.clamp(0.0, 1.0),
              color: widget.color,
              trackColor: colors.line,
              beat: beat,
              glowing: widget.pulseBpm != null,
            ),
            child: child,
          );
        },
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.value ?? '—',
                style:
                    AppTheme.numeral(
                      // A small dial cannot carry the display step without the
                      // numerals colliding with their own track.
                      widget.size < 165
                          ? theme.textTheme.headlineMedium
                          : theme.textTheme.displayMedium,
                    )?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1,
                      color: widget.value == null
                          ? colors.inkFaint
                          : colors.ink,
                    ),
              ),
              if (widget.unit != null) ...[
                const SizedBox(height: 4),
                Text(widget.unit!, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.beat,
    required this.glowing,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double beat;
  final bool glowing;

  static const _start = -math.pi / 2;
  static const _stroke = 11.0;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    // The stroke scales with the dial so a compact one does not look like a
    // thick washer next to its full-size sibling.
    final stroke = (size.shortestSide * 0.052).clamp(6.0, _stroke);
    final radius = (size.shortestSide - stroke) / 2;

    // The beat, as light rather than as movement — scaling the numerals
    // themselves would make the figure hard to read at exactly the moment
    // the user is trying to read it.
    if (glowing && beat > 0) {
      canvas.drawCircle(
        centre,
        radius * (0.70 + beat * 0.06),
        Paint()
          ..color = color.withValues(alpha: 0.05 + beat * 0.13)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
      );
    }

    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = trackColor,
    );

    if (progress <= 0) return;

    final rect = Rect.fromCircle(center: centre, radius: radius);
    canvas.drawArc(
      rect,
      _start,
      2 * math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke
        ..shader = SweepGradient(
          startAngle: _start,
          endAngle: _start + 2 * math.pi,
          colors: [color.withValues(alpha: 0.45), color, _leadingHue(color)],
          stops: const [0, 0.5, 1],
          transform: GradientRotation(_start),
        ).createShader(rect),
    );
  }

  /// Matches the score rings: the arc travels a little in hue as it sweeps,
  /// so light appears to move along it.
  static Color _leadingHue(Color color) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withHue((hsl.hue + 16) % 360)
        .withLightness((hsl.lightness + 0.07).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) =>
      old.progress != progress ||
      old.beat != beat ||
      old.color != color ||
      old.glowing != glowing;
}
