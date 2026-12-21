import 'package:flutter/material.dart';
import 'package:ring_companion/core/theme/app_colors.dart';

/// Light given off by a reading, always in the reading's own colour.
///
/// One strength for the whole app, so no chart outshines another. It carries
/// further on a dark page, stays a tint on a light one, and is off in
/// high-contrast mode, where a soft edge only costs legibility.
extension GlowContext on BuildContext {
  double get glow {
    if (MediaQuery.highContrastOf(this)) return 0;
    return Theme.of(this).brightness == Brightness.dark ? 0.5 : 0.26;
  }
}

/// The blurred underlay painted beneath a mark. [glow] is [GlowContext.glow].
Paint glowPaint(Color color, double glow, {double blur = 5}) => Paint()
  ..color = color.withValues(alpha: color.a * glow)
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

/// The same light, for a mark built from widgets.
List<BoxShadow> glowShadow(BuildContext context, Color color) => [
  BoxShadow(
    color: color.withValues(alpha: color.a * context.glow),
    blurRadius: 8,
  ),
];

/// The latest reading at the end of a line, swelling in as the line reaches
/// it.
void paintGlowPoint(
  Canvas canvas,
  Offset centre,
  Color color,
  double glow, {
  required double progress,
  double radius = 3,
}) {
  // The draw eases out, so this last sliver of the line is still a good part
  // of the run.
  const reached = 0.985;
  final arrival = ((progress - reached) / (1 - reached)).clamp(0.0, 1.0);
  if (arrival == 0) return;
  canvas
    ..drawCircle(centre, radius * 2.4 * arrival, glowPaint(color, glow))
    ..drawCircle(centre, radius * arrival, Paint()..color = color);
}

/// A horizontal meter with a lit fill.
class GlowBar extends StatelessWidget {
  const GlowBar({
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
        clipBehavior: Clip.none,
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
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: radius,
                  boxShadow: glowShadow(context, color),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
