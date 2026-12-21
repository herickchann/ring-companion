import 'dart:math' as math;

import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
import 'package:ring_companion/core/widgets/glow.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SeriesPoint {
  const SeriesPoint({
    required this.time,
    required this.value,
    this.low,
    this.high,
  });

  final DateTime time;
  final double value;

  /// When set, a band is drawn between [low] and [high] behind the line —
  /// this is how hourly SpO2 min/max is shown without pretending it was a
  /// point measurement.
  final double? low;
  final double? high;
}

/// A scrubbable time series over one night or one day.
class SeriesChart extends StatefulWidget {
  const SeriesChart({
    super.key,
    required this.points,
    required this.color,
    required this.unit,
    this.height = 130,
    this.referenceLine,
    this.referenceLabel,
    this.decimals = 0,
  });

  final List<SeriesPoint> points;
  final Color color;
  final String unit;
  final double height;

  /// Personal baseline or a clinical threshold, drawn dashed behind.
  final double? referenceLine;
  final String? referenceLabel;
  final int decimals;

  @override
  State<SeriesChart> createState() => _SeriesChartState();
}

class _SeriesChartState extends State<SeriesChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant SeriesChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points.length != widget.points.length ||
        oldWidget.points.firstOrNull?.time != widget.points.firstOrNull?.time ||
        oldWidget.points.lastOrNull?.time != widget.points.lastOrNull?.time) {
      _selected = null;
    }
  }

  void _select(Offset position, double width) {
    if (widget.points.isEmpty || width <= 0) return;
    final index = ((position.dx / width) * (widget.points.length - 1))
        .round()
        .clamp(0, widget.points.length - 1);
    if (index != _selected) {
      HapticFeedback.selectionClick();
      setState(() => _selected = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    if (widget.points.length < 2) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            'Not enough readings to chart',
            style: theme.textTheme.bodySmall,
          ),
        ),
      );
    }

    final selected = _selected == null ? null : widget.points[_selected!];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 20),
          child: selected == null
              ? (widget.referenceLabel == null
                    ? const SizedBox.shrink()
                    : Text(
                        widget.referenceLabel!,
                        style: theme.textTheme.bodySmall,
                      ))
              : Text(
                  '${Format.time(selected.time)} · '
                  '${selected.value.toStringAsFixed(widget.decimals)}'
                  '${widget.unit}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w500,
                  ),
                ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              onTapDown: (d) => _select(d.localPosition, width),
              onHorizontalDragUpdate: (d) => _select(d.localPosition, width),
              onHorizontalDragEnd: (_) => setState(() => _selected = null),
              onHorizontalDragCancel: () => setState(() => _selected = null),
              child: DrawIn(
                replay: widget.points.first.time,
                builder: (context, progress) => CustomPaint(
                  size: Size(width, widget.height),
                  painter: _SeriesPainter(
                    points: widget.points,
                    // A finger on the chart wants the whole line.
                    progress: _selected == null ? progress : 1,
                    color: widget.color,
                    glow: context.glow,
                    gridColor: colors.line,
                    scrubColor: colors.ink,
                    selected: _selected,
                    referenceLine: widget.referenceLine,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SeriesPainter extends CustomPainter {
  const _SeriesPainter({
    required this.points,
    required this.progress,
    required this.color,
    required this.glow,
    required this.gridColor,
    required this.scrubColor,
    required this.selected,
    required this.referenceLine,
  });

  final List<SeriesPoint> points;
  final double progress;
  final Color color;
  final double glow;
  final Color gridColor;
  final Color scrubColor;
  final int? selected;
  final double? referenceLine;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final values = <double>[
      for (final point in points) ...[
        point.value,
        if (point.low != null) point.low!,
        if (point.high != null) point.high!,
      ],
      ?referenceLine,
    ];

    var minimum = values.reduce(math.min);
    var maximum = values.reduce(math.max);
    // Breathing room so the line never touches the frame.
    final pad = math.max((maximum - minimum) * 0.12, 1.0);
    minimum -= pad;
    maximum += pad;
    final span = maximum - minimum;

    double yFor(double value) =>
        size.height - ((value - minimum) / span) * size.height;
    double xFor(int index) => (index / (points.length - 1)) * size.width;

    if (referenceLine != null) {
      _dashed(canvas, size, yFor(referenceLine!));
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));

    // Min/max band, drawn first so the mean line sits on top of it.
    final hasBand = points.any((p) => p.low != null && p.high != null);
    if (hasBand) {
      final band = Path();
      for (var i = 0; i < points.length; i++) {
        final high = points[i].high ?? points[i].value;
        final point = Offset(xFor(i), yFor(high));
        i == 0
            ? band.moveTo(point.dx, point.dy)
            : band.lineTo(point.dx, point.dy);
      }
      for (var i = points.length - 1; i >= 0; i--) {
        final low = points[i].low ?? points[i].value;
        band.lineTo(xFor(i), yFor(low));
      }
      band.close();
      canvas.drawPath(band, Paint()..color = color.withValues(alpha: 0.16));
    }

    final line = Path();
    for (var i = 0; i < points.length; i++) {
      final point = Offset(xFor(i), yFor(points[i].value));
      i == 0
          ? line.moveTo(point.dx, point.dy)
          : line.lineTo(point.dx, point.dy);
    }

    if (!hasBand) {
      final area = Path.from(line)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.20), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    }

    canvas.drawPath(
      line,
      glowPaint(color, glow)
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
    canvas.restore();

    if (selected == null) {
      paintGlowPoint(
        canvas,
        Offset(size.width, yFor(points.last.value)),
        color,
        glow,
        progress: progress,
      );
    }
    if (progress > 0 && progress < 1 && selected == null) {
      final position = progress * (points.length - 1);
      final left = position.floor();
      final right = math.min(left + 1, points.length - 1);
      final value =
          points[left].value +
          (points[right].value - points[left].value) * (position - left);
      final tip = Offset(size.width * progress, yFor(value));
      canvas.drawCircle(
        tip,
        5,
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(tip, 2, Paint()..color = color);
    }

    final index = selected;
    if (index != null) {
      final x = xFor(index);
      final y = yFor(points[index].value);
      canvas
        ..drawLine(
          Offset(x, 0),
          Offset(x, size.height),
          Paint()
            ..color = scrubColor.withValues(alpha: 0.45)
            ..strokeWidth = 1.2,
        )
        ..drawCircle(Offset(x, y), 9, glowPaint(color, glow))
        ..drawCircle(Offset(x, y), 4, Paint()..color = color);
    }
  }

  void _dashed(Canvas canvas, Size size, double y) {
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, y), Offset(x + 4, y), paint);
      x += 8;
    }
  }

  @override
  bool shouldRepaint(covariant _SeriesPainter old) =>
      old.progress != progress ||
      old.selected != selected ||
      old.color != color ||
      old.glow != glow ||
      old.points != points;
}

/// Stacked proportions of one night's sleep, with the personal baseline
/// ghosted behind each segment.
class StageBar extends StatelessWidget {
  const StageBar({super.key, required this.segments, this.height = 12});

  final List<({Color color, int minutes})> segments;
  final double height;

  @override
  Widget build(BuildContext context) {
    final total = segments.fold<int>(0, (sum, s) => sum + s.minutes);
    if (total <= 0) return SizedBox(height: height);

    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: DrawIn(
          builder: (context, t) => Row(
            // Stretched, or the segments — boxes with no child of their own —
            // are given no height and the bar draws nothing at all.
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final segment in segments)
                Expanded(
                  flex: math.max(1, (segment.minutes * t * 100).round()),
                  child: ColoredBox(color: segment.color),
                ),
              // Collapses to nothing once the bar is fully grown.
              Expanded(
                flex: math.max(1, ((1 - t) * total * 100).round()),
                child: const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
