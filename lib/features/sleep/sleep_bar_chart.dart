import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
import 'package:ring_companion/core/widgets/glow.dart';

/// One night or month. Null bounds draw a dot: the slot exists, the reading
/// does not.
class SleepBar {
  const SleepBar({
    required this.description,
    this.from,
    this.to,
    this.axisLabel,
    this.faded = false,
    this.onOpen,
  });

  /// A slot still to come, which takes up room and shows nothing.
  const SleepBar.upcoming({this.axisLabel})
    : description = null,
      from = null,
      to = null,
      faded = false,
      onOpen = null;

  final String? description;
  final double? from;
  final double? to;
  final String? axisLabel;
  final bool faded;

  /// Opens the page behind the bar, when it has one.
  final VoidCallback? onOpen;
}

typedef SleepGridLine = ({double value, String label, bool goal});

/// Bars that share one scale, chosen by tapping or dragging across them.
class SleepBarChart extends StatefulWidget {
  const SleepBarChart({
    super.key,
    required this.bars,
    required this.minimum,
    required this.maximum,
    required this.lines,
    required this.color,
    required this.hint,
    required this.openLabel,
    required this.semanticLabel,
    this.height = 150,
  });

  final List<SleepBar> bars;
  final double minimum;
  final double maximum;
  final List<SleepGridLine> lines;
  final Color color;

  /// Stands in for the readout until a bar is chosen.
  final String hint;
  final String openLabel;
  final String semanticLabel;
  final double height;

  @override
  State<SleepBarChart> createState() => _SleepBarChartState();
}

class _SleepBarChartState extends State<SleepBarChart> {
  static const _axisHeight = 22.0;

  int? _selected;

  @override
  void didUpdateWidget(covariant SleepBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bars.length != widget.bars.length) _selected = null;
  }

  void _select(int index) {
    if (index == _selected || widget.bars[index].description == null) return;
    Haptics.tap();
    setState(() => _selected = index);
  }

  void _selectAt(Offset position, double plotWidth) {
    if (plotWidth <= 0) return;
    _select(
      (position.dx / plotWidth * widget.bars.length).floor().clamp(
        0,
        widget.bars.length - 1,
      ),
    );
  }

  /// The next bar with something to say in [direction], for screen readers.
  int? _neighbour(int direction) {
    final start = _selected ?? (direction > 0 ? -1 : widget.bars.length);
    for (
      var i = start + direction;
      i >= 0 && i < widget.bars.length;
      i += direction
    ) {
      if (widget.bars[i].description != null) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final selected = _selected == null ? null : widget.bars[_selected!];
    final next = _neighbour(1);
    final previous = _neighbour(-1);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final labelStyle = theme.textTheme.bodySmall!.copyWith(
      fontSize: AppTheme.chartLabelSize,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selected?.description ?? widget.hint,
                  style: selected == null
                      ? theme.textTheme.bodySmall
                      : theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                ),
              ),
              if (selected?.onOpen != null)
                TextButton(
                  onPressed: selected!.onOpen,
                  child: Text(widget.openLabel),
                ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final gutter = _gutterFor(labelStyle, scaler);
            final plotWidth = constraints.maxWidth - gutter;
            return Semantics(
              label: widget.semanticLabel,
              value: selected?.description ?? widget.hint,
              increasedValue: next == null
                  ? null
                  : widget.bars[next].description,
              decreasedValue: previous == null
                  ? null
                  : widget.bars[previous].description,
              onIncrease: next == null ? null : () => _select(next),
              onDecrease: previous == null ? null : () => _select(previous),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _selectAt(d.localPosition, plotWidth),
                onHorizontalDragUpdate: (d) =>
                    _selectAt(d.localPosition, plotWidth),
                child: DrawIn(
                  replay: (
                    widget.bars.length,
                    widget.bars.firstOrNull?.description,
                  ),
                  duration: Motion.cascade,
                  curve: Curves.linear,
                  builder: (context, grow) => CustomPaint(
                    size: Size(
                      constraints.maxWidth,
                      widget.height + _axisHeight,
                    ),
                    painter: _SleepBarPainter(
                      bars: widget.bars,
                      minimum: widget.minimum,
                      maximum: widget.maximum,
                      lines: widget.lines,
                      color: widget.color,
                      glow: context.glow,
                      colors: colors,
                      labelStyle: labelStyle,
                      scaler: scaler,
                      gutter: gutter,
                      axisHeight: _axisHeight,
                      selected: _selected,
                      grow: grow,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// Room beside the plot for the widest line label.
  double _gutterFor(TextStyle style, TextScaler scaler) {
    var widest = 0.0;
    for (final line in widget.lines) {
      final painter = TextPainter(
        text: TextSpan(text: line.label, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    return widest + 8;
  }
}

class _SleepBarPainter extends CustomPainter {
  const _SleepBarPainter({
    required this.bars,
    required this.minimum,
    required this.maximum,
    required this.lines,
    required this.color,
    required this.glow,
    required this.colors,
    required this.labelStyle,
    required this.scaler,
    required this.gutter,
    required this.axisHeight,
    required this.selected,
    required this.grow,
  });

  final List<SleepBar> bars;
  final double minimum;
  final double maximum;
  final List<SleepGridLine> lines;
  final Color color;
  final double glow;
  final AppColors colors;
  final TextStyle labelStyle;
  final TextScaler scaler;
  final double gutter;
  final double axisHeight;
  final int? selected;
  final double grow;

  static const _maxBarWidth = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width - gutter;
    final height = size.height - axisHeight;
    double yFor(double value) =>
        height * (1 - (value - minimum) / (maximum - minimum));

    for (final line in lines.where((line) => !line.goal)) {
      final y = yFor(line.value);
      canvas.drawLine(
        Offset(0, y),
        Offset(width, y),
        Paint()..color = colors.line,
      );
    }

    final slot = width / bars.length;
    final barWidth = math.min(slot * 0.72, _maxBarWidth);
    for (var i = 0; i < bars.length; i++) {
      final bar = bars[i];
      final centre = slot * (i + 0.5);
      if (bar.axisLabel != null) {
        final label = _text(bar.axisLabel!, colors.inkFaint);
        label.paint(
          canvas,
          Offset(
            (centre - label.width / 2).clamp(0, width - label.width),
            height + 6,
          ),
        );
        label.dispose();
      }
      if (bar.description == null) continue;
      final alpha =
          (bar.faded ? 0.45 : 1.0) *
          (selected == null || selected == i ? 1.0 : 0.4);
      if (bar.from == null || bar.to == null) {
        canvas.drawCircle(
          Offset(centre, height - 6),
          2,
          Paint()..color = colors.inkMuted.withValues(alpha: alpha),
        );
        continue;
      }
      final start = yFor(bar.from!);
      final grown = Motion.stagger(grow, i, bars.length);
      if (grown == 0) continue;
      final mark = RRect.fromRectAndRadius(
        Rect.fromPoints(
          Offset(centre - barWidth / 2, start),
          Offset(
            centre + barWidth / 2,
            start + (yFor(bar.to!) - start) * grown,
          ),
        ),
        Radius.circular(math.min(4, barWidth / 2)),
      );
      final fill = color.withValues(alpha: alpha);
      canvas
        ..drawRRect(mark, glowPaint(fill, glow))
        ..drawRRect(mark, Paint()..color = fill);
    }

    // The goal sits over the bars, so which ones reach it is plain to see.
    for (final line in lines.where((line) => line.goal)) {
      final y = yFor(line.value);
      final paint = Paint()
        ..color = colors.inkMuted
        ..strokeWidth = 1.5;
      for (var x = 0.0; x < width; x += 10) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 6, width), y), paint);
      }
    }
    for (final line in lines) {
      final label = _text(line.label, line.goal ? colors.ink : colors.inkFaint);
      label.paint(
        canvas,
        Offset(width + 8, yFor(line.value) - label.height / 2),
      );
      label.dispose();
    }
  }

  TextPainter _text(String text, Color color) => TextPainter(
    text: TextSpan(
      text: text,
      style: labelStyle.copyWith(color: color),
    ),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout();

  @override
  bool shouldRepaint(covariant _SleepBarPainter old) =>
      old.grow != grow ||
      old.color != color ||
      old.glow != glow ||
      old.selected != selected ||
      old.bars != bars ||
      old.colors != colors ||
      old.scaler != scaler;
}
