import 'package:flutter/material.dart';
import 'package:ring_companion/core/theme/app_colors.dart';

/// The latest reading at the end of a line, growing in as the line reaches
/// it rather than appearing once the draw has finished.
void paintEndPoint(
  Canvas canvas,
  Offset centre,
  Color color, {
  required double progress,
  double radius = 3,
}) {
  // The draw eases out, so this last sliver of the line is still a good part
  // of the run.
  const reached = 0.985;
  final arrival = ((progress - reached) / (1 - reached)).clamp(0.0, 1.0);
  if (arrival == 0) return;
  canvas.drawCircle(centre, radius * arrival, Paint()..color = color);
}

/// A horizontal meter: a track with a rounded fill.
class MeterBar extends StatelessWidget {
  const MeterBar({
    super.key,
    required this.value,
    required this.color,
    required this.height,
  });

  /// 0..1 of the full width.
  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height / 2);
    // Full width and a full-height fill. Left to size itself, the stack takes
    // its width from the fill, and the fill, having no child, takes no height.
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.colors.surfaceRaised,
                borderRadius: radius,
              ),
            ),
          ),
          if (value > 0)
            FractionallySizedBox(
              widthFactor: value,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: color, borderRadius: radius),
              ),
            ),
        ],
      ),
    );
  }
}
