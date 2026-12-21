import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// One number and its unit, as a pair of strings.
class FigurePart {
  const FigurePart(this.number, [this.unit, this.joined = false]);

  final String number;
  final String? unit;

  /// Set tight against the number rather than after a space — the h and m of
  /// a duration, as opposed to the word "steps".
  final bool joined;
}

/// A measurement set large: numerals in the figure face, each unit a step
/// down in the interface face and muted.
///
/// Setting "7h 12m" all at one size makes it read as a six-character code.
/// Dropping the units back lets the eye take in the two numbers first and the
/// units after them, which is the order they matter in.
class HeroFigure extends StatelessWidget {
  const HeroFigure({super.key, required this.parts, this.size = cardSize});

  /// A figure with at most one unit after it: `56 bpm`. A null [value] draws
  /// the dash, never a zero that would read as a measurement.
  HeroFigure.value(
    String? value, {
    Key? key,
    String? unit,
    double size = cardSize,
  }) : this(
         key: key,
         parts: value == null ? const [] : [FigurePart(value, unit)],
         size: size,
       );

  /// Hours and minutes: `7h 12m`, or `42m` under an hour.
  factory HeroFigure.duration(
    int? minutes, {
    Key? key,
    double size = cardSize,
  }) {
    if (minutes == null || minutes <= 0) {
      return HeroFigure(key: key, parts: const [], size: size);
    }
    final hours = minutes ~/ 60;
    return HeroFigure(
      key: key,
      size: size,
      parts: [
        if (hours > 0) FigurePart('$hours', 'h', true),
        FigurePart('${minutes % 60}', 'm', true),
      ],
    );
  }

  /// On a Today card.
  static const cardSize = 40.0;

  /// At the head of a page.
  static const pageSize = 60.0;

  final List<FigurePart> parts;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    final numeral = AppTheme.numeral(theme.textTheme.displaySmall)?.copyWith(
      fontSize: size,
      fontWeight: FontWeight.w500,
      letterSpacing: -size * 0.045,
      height: 1.05,
      color: colors.ink,
    );

    if (parts.isEmpty) {
      return Text('—', style: numeral?.copyWith(color: colors.inkFaint));
    }

    final unit = theme.textTheme.titleMedium?.copyWith(
      fontFamily: AppTheme.family,
      fontSize: size * 0.42,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: colors.inkMuted,
    );

    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < parts.length; i++) ...[
            // The gap between two parts is set at the unit's size: a space
            // in the figure face is as wide as a digit, which pushes the
            // minutes half a word away from the hours.
            if (i > 0) TextSpan(text: '  ', style: unit),
            TextSpan(text: parts[i].number, style: numeral),
            if (parts[i].unit != null)
              TextSpan(
                text: parts[i].joined ? parts[i].unit : ' ${parts[i].unit}',
                style: unit,
              ),
          ],
        ],
      ),
      softWrap: true,
      // Already display size; scaled further, a long number breaks mid-figure
      // on a narrow phone.
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
    );
  }
}

/// Counts total minutes, so minutes roll naturally into hours. The final
/// figure reserves its space and is the only value exposed to screen readers.
class AnimatedSleepDuration extends StatelessWidget {
  const AnimatedSleepDuration({
    super.key,
    required this.minutes,
    this.size = HeroFigure.cardSize,
  });

  final int? minutes;
  final double size;

  @override
  Widget build(BuildContext context) {
    final target = minutes;
    if (target == null || target <= 0) {
      return HeroFigure.duration(null, size: size);
    }
    return Semantics(
      label: '${target ~/ 60} hours ${target % 60} minutes asleep',
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: target.toDouble()),
          duration: Motion.scaled(context, Motion.sleepCount),
          curve: Motion.drawCurve,
          builder: (context, value, _) {
            final count = value.round();
            return Stack(
              children: [
                Opacity(
                  opacity: 0,
                  child: HeroFigure.duration(target, size: size),
                ),
                HeroFigure(
                  size: size,
                  parts: [
                    if (target >= 60) FigurePart('${count ~/ 60}', 'h', true),
                    FigurePart('${count % 60}', 'm', true),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A running total that counts up to where it stands. Kept to totals: a heart
/// rate climbing from zero would pass through readings nobody had.
class AnimatedTotal extends StatelessWidget {
  const AnimatedTotal({
    super.key,
    required this.value,
    this.unit,
    this.size = HeroFigure.cardSize,
  });

  final int? value;
  final String? unit;
  final double size;

  @override
  Widget build(BuildContext context) {
    final target = value;
    if (target == null) return HeroFigure.value(null, size: size);
    final settled = HeroFigure.value(
      Format.count(target),
      unit: unit,
      size: size,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target.toDouble()),
      duration: Motion.scaled(context, Motion.sleepCount),
      curve: Motion.drawCurve,
      builder: (context, count, _) => count.round() == target
          ? settled
          : Stack(
              children: [
                // Holds the final width, and is all a screen reader hears.
                Opacity(
                  opacity: 0,
                  alwaysIncludeSemantics: true,
                  child: settled,
                ),
                ExcludeSemantics(
                  child: HeroFigure.value(
                    Format.count(count.round()),
                    unit: unit,
                    size: size,
                  ),
                ),
              ],
            ),
    );
  }
}
