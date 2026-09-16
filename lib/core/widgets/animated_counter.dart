import 'package:colmi_portal/core/motion/motion.dart';
import 'package:colmi_portal/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// A number that counts to its value instead of appearing at it.
///
/// Digits are tabular so the text doesn't shift width mid-animation.
class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({
    super.key,
    required this.value,
    this.style,
    this.duration = Motion.scoreDraw,
    this.curve = Motion.drawCurve,
    this.suffix = '',
    this.semanticsLabel,
  });

  final int value;
  final TextStyle? style;
  final Duration duration;
  final Curve curve;
  final String suffix;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final effective = AppTheme.numeral(
      style ?? Theme.of(context).textTheme.displaySmall,
    )?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

    return Semantics(
      label: semanticsLabel,
      liveRegion: false,
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.toDouble()),
          duration: Motion.scaled(context, duration),
          curve: curve,
          builder: (context, animated, _) => Text(
            '${animated.round()}$suffix',
            style: effective,
          ),
        ),
      ),
    );
  }
}
