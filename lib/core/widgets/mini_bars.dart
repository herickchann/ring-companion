import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';

/// A handful of days as bars with no axes: the shape of a week at a glance.
///
/// Heights are spread across the run's own range rather than from zero. Seven
/// resting heart rates drawn from zero are seven identical bars; the point of
/// the picture is which days stood out. The last bar is the latest day and
/// takes the full colour, and a day without a reading keeps its place as a
/// stub rather than closing the gap.
class MiniBars extends StatelessWidget {
  const MiniBars({
    super.key,
    required this.values,
    required this.color,
    this.height = 28,
  });

  /// Oldest first.
  final List<double?> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: DrawIn(
      duration: Motion.cascade,
      // Each bar eases on its own. See [Motion.stagger].
      curve: Curves.linear,
      builder: (context, progress) => CustomPaint(
        painter: _MiniBarsPainter(
          values: values,
          color: color,
          empty: context.colors.lineStrong,
          progress: progress,
        ),
      ),
    ),
  );
}

class _MiniBarsPainter extends CustomPainter {
  const _MiniBarsPainter({
    required this.values,
    required this.color,
    required this.empty,
    required this.progress,
  });

  final List<double?> values;
  final Color color;
  final Color empty;
  final double progress;

  static const _gap = 3.0;
  static const _stub = 2.0;

  /// The shortest a recorded day is drawn, as a share of the height.
  static const _floor = 0.3;

  @override
  void paint(Canvas canvas, Size size) {
    final count = values.length;
    if (count == 0) return;
    final present = values.whereType<double>();
    final low = present.isEmpty ? 0.0 : present.reduce(math.min);
    final high = present.isEmpty ? 0.0 : present.reduce(math.max);
    final span = high - low;
    final width = (size.width - _gap * (count - 1)) / count;
    final radius = Radius.circular(math.min(width / 2, 3));

    for (var i = 0; i < count; i++) {
      final value = values[i];
      final share = value == null
          ? null
          // A flat run sits mid-height rather than filling the box.
          : span < 1e-9
          ? 0.65
          : _floor + (1 - _floor) * (value - low) / span;
      final barHeight = share == null
          ? _stub
          : math.max(
              _stub,
              size.height * share * Motion.stagger(progress, i, count),
            );
      final left = i * (width + _gap);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, size.height - barHeight, width, barHeight),
          radius,
        ),
        Paint()
          ..color = share == null
              ? empty
              : i == count - 1
              ? color
              : color.withValues(alpha: 0.42),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniBarsPainter old) =>
      old.progress != progress ||
      old.values != values ||
      old.color != color ||
      old.empty != empty;
}
