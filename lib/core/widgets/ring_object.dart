import 'dart:math' as math;

import 'package:colmi_portal/core/feedback/haptics.dart';
import 'package:colmi_portal/core/motion/motion.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/core/theme/app_theme.dart';
import 'package:colmi_portal/core/widgets/animated_counter.dart';
import 'package:colmi_portal/domain/models/scores.dart';
import 'package:flutter/material.dart';

/// One object reporting the three things you open the app to find out.
///
/// A ring companion that buries the device is answering the wrong question
/// first. The outer hairline is the battery, the heavy inner arc is readiness,
/// and the crown tick is the link — breathing while a sync runs, solid when
/// connected, hollow when not. Three channels on one object, separated by
/// weight and radius rather than by colour, so they stay legible together and
/// the whole thing still reads at a glance.
class RingObject extends StatefulWidget {
  const RingObject({
    super.key,
    required this.score,
    this.battery,
    this.charging = false,
    this.connected = false,
    this.syncing = false,
    this.size = 236,
    this.onTap,
  });

  final DailyScore score;
  final int? battery;
  final bool charging;
  final bool connected;
  final bool syncing;
  final double size;
  final VoidCallback? onTap;

  @override
  State<RingObject> createState() => _RingObjectState();
}

class _RingObjectState extends State<RingObject>
    with TickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: Motion.scoreDraw,
  );

  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: Motion.sonar,
  );

  late final Animation<double> _bloom = CurvedAnimation(
    parent: _draw,
    curve: const Interval(0.7, 1, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _start();
      if (widget.syncing && !Motion.reduced(context)) _breath.repeat();
    });
  }

  Future<void> _start() async {
    final settled = Motion.spring(context, _draw);
    if (widget.score.availability != ScoreAvailability.ready) return;
    try {
      await settled.orCancel;
      if (mounted) Haptics.land();
    } on TickerCanceled {
      // Superseded by a newer value; that draw will land instead.
    }
  }

  @override
  void didUpdateWidget(covariant RingObject old) {
    super.didUpdateWidget(old);
    if (old.score.value != widget.score.value ||
        old.score.availability != widget.score.availability) {
      _draw.value = 0;
      _start();
    }
    if (old.syncing != widget.syncing) {
      if (widget.syncing && !Motion.reduced(context)) {
        _breath.repeat();
      } else {
        _breath.stop();
        _breath.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final reduced = Motion.reduced(context);
    final score = widget.score;

    final readiness = switch (score.availability) {
      ScoreAvailability.ready => score.value / 100,
      ScoreAvailability.buildingBaseline => score.nightsRequired == 0
          ? 0.0
          : score.nightsRecorded / score.nightsRequired,
      ScoreAvailability.noData => 0.0,
    };

    // The battery hairline earns its colour only when it is worth acting on.
    final batteryColor = switch (widget.battery) {
      null => colors.inkFaint,
      < 15 => colors.alert,
      < 30 => colors.awake,
      _ => colors.inkMuted,
    };

    return Semantics(
      button: widget.onTap != null,
      label: _semantics(score),
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: Listenable.merge([_draw, _breath]),
            builder: (context, child) {
              final t = reduced ? 1.0 : _draw.value;
              return CustomPaint(
                painter: _RingObjectPainter(
                  readiness: (readiness * t).clamp(0.0, 1.0),
                  battery: ((widget.battery ?? 0) / 100) * t,
                  hasBattery: widget.battery != null,
                  accent: colors.readiness,
                  batteryColor: batteryColor,
                  track: colors.line,
                  connected: widget.connected,
                  syncing: widget.syncing,
                  breath: reduced ? 0 : _breath.value,
                  bloom: reduced ? 0 : _bloom.value,
                  segments:
                      score.availability == ScoreAvailability.buildingBaseline
                          ? score.nightsRequired
                          : 0,
                ),
                child: child,
              );
            },
            child: Center(child: _centre(theme, colors, score)),
          ),
        ),
      ),
    );
  }

  Widget _centre(ThemeData theme, AppColors colors, DailyScore score) {
    return switch (score.availability) {
      ScoreAvailability.ready => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedCounter(
              value: score.value,
              style: AppTheme.numeral(theme.textTheme.displayLarge)?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1,
                fontSize: widget.size * 0.245,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              score.label.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.readiness,
                letterSpacing: 2.4,
              ),
            ),
          ],
        ),
      ScoreAvailability.buildingBaseline => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${score.nightsRecorded}',
              style: AppTheme.numeral(theme.textTheme.displayMedium)?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'of ${score.nightsRequired} nights',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ScoreAvailability.noData => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.remove, size: 30, color: colors.inkFaint),
            const SizedBox(height: 6),
            Text('No data yet', style: theme.textTheme.bodySmall),
          ],
        ),
    };
  }

  String _semantics(DailyScore score) => switch (score.availability) {
        ScoreAvailability.ready =>
          'Readiness ${score.value}, ${score.label}. '
              'Battery ${widget.battery ?? "unknown"} percent.',
        ScoreAvailability.buildingBaseline =>
          'Readiness building, ${score.nightsRecorded} of '
              '${score.nightsRequired} nights.',
        ScoreAvailability.noData => 'Readiness unavailable.',
      };
}

class _RingObjectPainter extends CustomPainter {
  const _RingObjectPainter({
    required this.readiness,
    required this.battery,
    required this.hasBattery,
    required this.accent,
    required this.batteryColor,
    required this.track,
    required this.connected,
    required this.syncing,
    required this.breath,
    required this.bloom,
    required this.segments,
  });

  final double readiness;
  final double battery;
  final bool hasBattery;
  final Color accent;
  final Color batteryColor;
  final Color track;
  final bool connected;
  final bool syncing;
  final double breath;
  final double bloom;
  final int segments;

  static const _start = -math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final extent = size.shortestSide;

    final outerR = extent * 0.430;
    final innerR = extent * 0.330;
    final outerStroke = extent * 0.013;
    final innerStroke = extent * 0.062;

    // A soft ground the arcs sit on, so the object reads as lit rather than
    // drawn. It grows a little as the score lands.
    canvas.drawCircle(
      centre,
      innerR * (1.02 + bloom * 0.05),
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: 0.11 + bloom * 0.06),
            accent.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: innerR * 1.1)),
    );

    // --- outer hairline: the device ---------------------------------------
    final outerRect = Rect.fromCircle(center: centre, radius: outerR);
    canvas.drawCircle(
      centre,
      outerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = outerStroke
        ..color = track,
    );
    if (hasBattery && battery > 0) {
      canvas.drawArc(
        outerRect,
        _start,
        2 * math.pi * battery.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = outerStroke
          ..color = batteryColor,
      );
    }

    // --- inner arc: you ----------------------------------------------------
    final innerRect = Rect.fromCircle(center: centre, radius: innerR);
    if (segments > 0) {
      _paintSegments(canvas, innerRect, innerStroke);
    } else {
      canvas.drawCircle(
        centre,
        innerR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = innerStroke
          ..color = track,
      );
      if (readiness > 0) {
        canvas.drawArc(
          innerRect,
          _start,
          2 * math.pi * readiness,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = innerStroke
            ..shader = SweepGradient(
              startAngle: _start,
              endAngle: _start + 2 * math.pi,
              colors: [
                accent.withValues(alpha: 0.5),
                accent,
                _leadingHue(accent),
              ],
              stops: const [0, 0.5, 1],
              transform: GradientRotation(_start),
            ).createShader(innerRect),
        );
      }
    }

    // --- crown tick: the link ---------------------------------------------
    final crown = Offset(centre.dx, centre.dy - outerR);
    final tickR = extent * 0.016;
    if (syncing) {
      // One breath per cycle while data is moving.
      final pulse = 0.55 + (math.sin(breath * 2 * math.pi) + 1) / 2 * 0.45;
      canvas.drawCircle(
        crown,
        tickR * 2.4 * pulse,
        Paint()
          ..color = accent.withValues(alpha: 0.22 * pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(crown, tickR * pulse, Paint()..color = accent);
    } else if (connected) {
      canvas.drawCircle(crown, tickR, Paint()..color = accent);
    } else {
      canvas.drawCircle(
        crown,
        tickR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = outerStroke * 1.3
          ..color = track,
      );
    }
  }

  void _paintSegments(Canvas canvas, Rect rect, double stroke) {
    const gap = 0.06;
    final sweep = (2 * math.pi / segments) - gap;
    final filled = (readiness * segments).round();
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
          ..strokeWidth = stroke
          ..color = i < filled ? accent : track,
      );
    }
  }

  static Color _leadingHue(Color color) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withHue((hsl.hue + 16) % 360)
        .withLightness((hsl.lightness + 0.07).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  bool shouldRepaint(covariant _RingObjectPainter old) =>
      old.readiness != readiness ||
      old.battery != battery ||
      old.breath != breath ||
      old.bloom != bloom ||
      old.connected != connected ||
      old.syncing != syncing ||
      old.segments != segments;
}
