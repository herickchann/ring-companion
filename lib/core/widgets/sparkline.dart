import 'dart:math' as math;

import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
import 'package:ring_companion/core/widgets/glow.dart';
import 'package:flutter/material.dart';

/// A compact trend line with an area fill, a faint baseline, and an
/// emphasised endpoint — the last value is the one being asked about.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    required this.color,
    this.height = 40,
    this.baseline,
  });

  /// Oldest first. Nulls are gaps and break the line rather than being
  /// interpolated away.
  final List<double?> values;
  final Color color;
  final double height;

  /// Personal baseline, drawn as a dashed rule behind the series.
  final double? baseline;

  @override
  Widget build(BuildContext context) {
    if (values.whereType<double>().length < 2) {
      return SizedBox(height: height);
    }
    return SizedBox(
      height: height,
      width: double.infinity,
      child: DrawIn(
        builder: (context, progress) => CustomPaint(
          painter: _SparklinePainter(
            progress: progress,
            values: values,
            color: color,
            glow: context.glow,
            baseline: baseline,
            gridColor: context.colors.line,
          ),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.progress,
    required this.values,
    required this.color,
    required this.glow,
    required this.baseline,
    required this.gridColor,
  });

  final List<double?> values;
  final Color color;
  final double glow;
  final double? baseline;
  final Color gridColor;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final present = values.whereType<double>().toList();
    if (present.length < 2) return;

    var minimum = present.reduce(math.min);
    var maximum = present.reduce(math.max);
    if (baseline != null) {
      minimum = math.min(minimum, baseline!);
      maximum = math.max(maximum, baseline!);
    }
    // A flat series still needs vertical room or it collapses to a line at
    // the top of the box.
    if (maximum - minimum < 1e-9) {
      maximum += 1;
      minimum -= 1;
    }

    final span = maximum - minimum;
    double yFor(double value) =>
        size.height - ((value - minimum) / span) * size.height;
    double xFor(int index) =>
        values.length == 1 ? 0 : (index / (values.length - 1)) * size.width;

    if (baseline != null) {
      _dashedLine(canvas, size, yFor(baseline!));
    }

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(0, -6, size.width * progress, size.height + 12),
    );
    final line = Path();
    final area = Path();
    final isolated = <Offset>[];
    Offset? lastPoint;

    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      if (value == null) continue;
      final point = Offset(xFor(i), yFor(value));
      final opens = i == 0 || values[i - 1] == null;
      final closes = i == values.length - 1 || values[i + 1] == null;
      if (opens) {
        line.moveTo(point.dx, point.dy);
        area
          ..moveTo(point.dx, size.height)
          ..lineTo(point.dx, point.dy);
      } else {
        line.lineTo(point.dx, point.dy);
        area.lineTo(point.dx, point.dy);
      }
      if (closes) {
        area
          ..lineTo(point.dx, size.height)
          ..close();
      }
      // A reading with a gap either side has no line to belong to.
      if (opens && closes) isolated.add(point);
      lastPoint = point;
    }

    if (lastPoint != null) {
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0.22),
              color.withValues(alpha: 0.0),
            ],
          ).createShader(Offset.zero & size),
      );
    }

    canvas.drawPath(
      line,
      glowPaint(color, glow, blur: 4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    for (final point in isolated) {
      canvas.drawCircle(point, 1.6, Paint()..color = color);
    }

    canvas.restore();
    // Outside the clip, which would cut the point in half at the right edge.
    if (lastPoint != null) {
      paintGlowPoint(canvas, lastPoint, color, glow, progress: progress);
    }
    if (progress > 0 && progress < 1) {
      final position = progress * (values.length - 1);
      final index = position.floor();
      final a = values[index];
      final b = values[math.min(index + 1, values.length - 1)];
      if (a != null && b != null) {
        final tip = Offset(
          size.width * progress,
          yFor(a + (b - a) * (position - index)),
        );
        canvas.drawCircle(
          tip,
          5,
          Paint()
            ..color = color.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
        canvas.drawCircle(tip, 2, Paint()..color = color);
      }
    }
  }

  void _dashedLine(Canvas canvas, Size size, double y) {
    const dash = 4.0;
    const gap = 4.0;
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, y), Offset(x + dash, y), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) =>
      old.progress != progress ||
      old.values != values ||
      old.color != color ||
      old.glow != glow ||
      old.baseline != baseline;
}
