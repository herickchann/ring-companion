import 'dart:math' as math;

import 'package:colmi_portal/core/format/formatters.dart';
import 'package:colmi_portal/core/motion/motion.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/domain/models/samples.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The day's 15-minute activity buckets.
///
/// Idle stretches during waking hours are shaded rather than left blank, so
/// the inactivity penalty on the activity score has a visible cause.
class DayBarChart extends StatefulWidget {
  const DayBarChart({
    super.key,
    required this.intervals,
    required this.color,
    this.height = 150,
    this.date,
  });

  final List<ActivityInterval> intervals;
  final Color color;
  final double height;

  /// The day charted. When it is today, the hours still to come are left
  /// unshaded — they are not idle, they have not happened yet.
  final DateTime? date;

  @override
  State<DayBarChart> createState() => _DayBarChartState();
}

class _DayBarChartState extends State<DayBarChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(
    vsync: this,
    duration: Motion.scoreDraw,
  )..forward();

  int? _selected;

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  void _select(Offset position, double width) {
    final index = ((position.dx / width) * 96).floor().clamp(0, 95);
    if (index != _selected) {
      HapticFeedback.selectionClick();
      setState(() => _selected = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    // Fill all 96 buckets so the axis is a real day, not just the busy parts.
    final buckets = List<int>.filled(96, 0);
    for (final interval in widget.intervals) {
      final index =
          (interval.timestamp.hour * 4) + (interval.timestamp.minute ~/ 15);
      if (index >= 0 && index < 96) buckets[index] += interval.steps;
    }
    final peak = buckets.isEmpty ? 0 : buckets.reduce(math.max);
    final now = DateTime.now();
    final elapsed =
        widget.date != null && DateUtils.isSameDay(widget.date, now)
            ? now.hour * 4 + now.minute ~/ 15
            : buckets.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 20,
          child: _selected == null
              ? Text(
                  peak == 0
                      ? 'No movement recorded yet'
                      : 'Busiest 15 min: ${Format.count(peak)} steps',
                  style: theme.textTheme.bodySmall,
                )
              : Text(
                  '${_labelFor(_selected!)} · '
                  '${Format.count(buckets[_selected!])} steps',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w500,
                  ),
                ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              onTapDown: (d) => _select(d.localPosition, width),
              onHorizontalDragUpdate: (d) =>
                  _select(d.localPosition, width),
              onHorizontalDragEnd: (_) => setState(() => _selected = null),
              child: Semantics(
                label: 'Activity through the day. '
                    '${Format.count(buckets.fold(0, (a, b) => a + b))} steps.',
                child: AnimatedBuilder(
                  animation: _grow,
                  builder: (context, _) => CustomPaint(
                    size: Size(width, widget.height),
                    painter: _DayBarPainter(
                      buckets: buckets,
                      elapsed: elapsed,
                      peak: peak,
                      grow: Motion.reduced(context) ? 1 : _grow.value,
                      color: widget.color,
                      idleColor: colors.line,
                      selected: _selected,
                      labelColor: colors.inkFaint,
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

  String _labelFor(int index) {
    final hour = index ~/ 4;
    final minute = (index % 4) * 15;
    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }
}

class _DayBarPainter extends CustomPainter {
  const _DayBarPainter({
    required this.buckets,
    required this.elapsed,
    required this.peak,
    required this.grow,
    required this.color,
    required this.idleColor,
    required this.selected,
    required this.labelColor,
  });

  final List<int> buckets;

  /// Quarters of the day that have already happened.
  final int elapsed;

  final int peak;
  final double grow;
  final Color color;
  final Color idleColor;
  final int? selected;
  final Color labelColor;

  /// Waking hours, matched to the inactivity penalty in the activity score.
  static const _wakingStart = 8;
  static const _wakingEnd = 22;

  @override
  void paint(Canvas canvas, Size size) {
    const gutter = 18.0;
    final chartHeight = size.height - gutter;
    final barWidth = size.width / buckets.length;
    final scale = peak <= 0 ? 0.0 : chartHeight / peak;

    for (var i = 0; i < buckets.length; i++) {
      final hour = i ~/ 4;
      final x = i * barWidth;
      final steps = buckets[i];

      // Shade idle waking quarters so the gaps are legible as gaps.
      if (steps < 20 &&
          i < elapsed &&
          hour >= _wakingStart &&
          hour < _wakingEnd) {
        canvas.drawRect(
          Rect.fromLTWH(x, 0, barWidth, chartHeight),
          Paint()..color = idleColor.withValues(alpha: 0.28),
        );
      }

      if (steps <= 0) continue;
      final height = (steps * scale * grow).clamp(1.5, chartHeight);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x + barWidth * 0.15,
            chartHeight - height,
            barWidth * 0.7,
            height,
          ),
          const Radius.circular(1.5),
        ),
        Paint()
          ..color = selected == null || selected == i
              ? color
              : color.withValues(alpha: 0.35),
      );
    }

    for (final hour in [0, 6, 12, 18]) {
      final painter = TextPainter(
        text: TextSpan(
          text: '${hour.toString().padLeft(2, '0')}:00',
          style: TextStyle(color: labelColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset((hour / 24) * size.width, chartHeight + 5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DayBarPainter old) =>
      old.grow != grow ||
      old.elapsed != elapsed ||
      old.selected != selected ||
      old.buckets != buckets;
}
