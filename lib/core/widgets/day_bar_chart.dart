import 'dart:math' as math;

import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
import 'package:ring_companion/core/widgets/glow.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The day's activity buckets, at whatever length the ring logged them.
///
/// Idle stretches during waking hours are shaded rather than left blank, so
/// the inactivity penalty on the activity score has a visible cause.
///
/// The chart used to assume quarter-hours. The R09 logs whole hours, so each
/// hour's steps landed in its first quarter and the other three were shaded
/// as idle: every active hour read as three-quarters still. The slot length
/// now follows the log's own bucket length.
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

class _DayBarChartState extends State<DayBarChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant DayBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.date != widget.date ||
        oldWidget.intervals.bucketSpan != widget.intervals.bucketSpan) {
      _selected = null;
    }
  }

  /// Minutes each bar covers: an hour for an hourly log, otherwise the
  /// quarter-hour the protocol indexes by.
  int get _slotMinutes => widget.intervals.bucketSpan.inMinutes >= 45 ? 60 : 15;

  int get _slotCount => Duration.minutesPerDay ~/ _slotMinutes;

  void _select(Offset position, double width) {
    if (width <= 0) return;
    final index = ((position.dx / width) * _slotCount).floor().clamp(
      0,
      _slotCount - 1,
    );
    if (index != _selected) {
      HapticFeedback.selectionClick();
      setState(() => _selected = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    final slotMinutes = _slotMinutes;
    int slotOf(DateTime time) => (time.hour * 60 + time.minute) ~/ slotMinutes;

    // Fill every slot so the axis is a real day, not just the busy parts.
    final buckets = List<int>.filled(_slotCount, 0);
    for (final interval in widget.intervals) {
      final index = slotOf(interval.timestamp);
      if (index >= 0 && index < buckets.length) {
        buckets[index] += interval.steps;
      }
    }
    final peak = buckets.isEmpty ? 0 : buckets.reduce(math.max);
    final now = DateTime.now();
    final elapsed = widget.date != null && DateUtils.isSameDay(widget.date, now)
        ? slotOf(now)
        : buckets.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 20),
          child: _selected == null
              ? Text(
                  peak == 0
                      ? 'No movement recorded yet'
                      : 'Busiest ${slotMinutes == 60 ? 'hour' : '15 min'}: '
                            '${Format.count(peak)} steps',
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
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              onTapDown: (d) => _select(d.localPosition, width),
              onHorizontalDragUpdate: (d) => _select(d.localPosition, width),
              onHorizontalDragEnd: (_) => setState(() => _selected = null),
              onHorizontalDragCancel: () => setState(() => _selected = null),
              child: Semantics(
                label:
                    'Activity through the day. '
                    '${Format.count(buckets.fold(0, (a, b) => a + b))} steps.',
                child: DrawIn(
                  replay: (widget.date, widget.intervals.isEmpty),
                  duration: Motion.cascade,
                  curve: Curves.linear,
                  builder: (context, grow) => CustomPaint(
                    size: Size(width, widget.height),
                    painter: _DayBarPainter(
                      buckets: buckets,
                      slotMinutes: slotMinutes,
                      elapsed: elapsed,
                      peak: peak,
                      grow: grow,
                      color: widget.color,
                      glow: context.glow,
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
    final minutes = index * _slotMinutes;
    return '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
        '${(minutes % 60).toString().padLeft(2, '0')}';
  }
}

class _DayBarPainter extends CustomPainter {
  const _DayBarPainter({
    required this.buckets,
    required this.slotMinutes,
    required this.elapsed,
    required this.peak,
    required this.grow,
    required this.color,
    required this.glow,
    required this.idleColor,
    required this.selected,
    required this.labelColor,
  });

  final List<int> buckets;
  final int slotMinutes;

  /// Slots of the day that have already happened.
  final int elapsed;

  final int peak;
  final double grow;
  final Color color;
  final double glow;
  final Color idleColor;
  final int? selected;
  final Color labelColor;

  /// Waking hours, matched to the inactivity penalty in the activity score.
  static const _wakingStart = 8;
  static const _wakingEnd = 22;

  /// Steps in an hour below which it counts as idle — the activity score's
  /// own threshold, scaled to the slot.
  static const _idleStepsPerHour = 50;

  @override
  void paint(Canvas canvas, Size size) {
    const gutter = 18.0;
    final chartHeight = size.height - gutter;
    final barWidth = size.width / buckets.length;
    final scale = peak <= 0 ? 0.0 : chartHeight / peak;

    for (var i = 0; i < buckets.length; i++) {
      final hour = i * slotMinutes ~/ 60;
      final x = i * barWidth;
      final steps = buckets[i];

      // Shade idle waking slots so the gaps are legible as gaps.
      if (steps < _idleStepsPerHour * slotMinutes / 60 &&
          i < elapsed &&
          hour >= _wakingStart &&
          hour < _wakingEnd) {
        canvas.drawRect(
          Rect.fromLTWH(x, 0, barWidth, chartHeight),
          Paint()..color = idleColor.withValues(alpha: 0.28),
        );
      }

      if (steps <= 0) continue;
      final localGrow = Motion.stagger(grow, i, buckets.length);
      if (localGrow == 0) continue;
      final height = (steps * scale * localGrow).clamp(1.5, chartHeight);
      final bar = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x + barWidth * 0.15,
          chartHeight - height,
          barWidth * 0.7,
          height,
        ),
        const Radius.circular(2),
      );
      final lit = selected == null || selected == i;
      if (lit) canvas.drawRRect(bar, glowPaint(color, glow, blur: 4));
      canvas.drawRRect(
        bar,
        Paint()..color = lit ? color : color.withValues(alpha: 0.35),
      );
    }

    for (final hour in [0, 6, 12, 18]) {
      final painter = TextPainter(
        text: TextSpan(
          text: '${hour.toString().padLeft(2, '0')}:00',
          style: TextStyle(
            color: labelColor,
            fontFamily: AppTheme.family,
            fontSize: AppTheme.chartLabelSize,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset((hour / 24) * size.width, chartHeight + 5));
    }
  }

  @override
  bool shouldRepaint(covariant _DayBarPainter old) =>
      old.grow != grow ||
      old.color != color ||
      old.glow != glow ||
      old.elapsed != elapsed ||
      old.selected != selected ||
      old.slotMinutes != slotMinutes ||
      old.buckets != buckets;
}
