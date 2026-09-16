import 'package:colmi_portal/core/motion/motion.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/core/theme/app_theme.dart';
import 'package:colmi_portal/core/widgets/animated_counter.dart';
import 'package:colmi_portal/domain/models/scores.dart';
import 'package:flutter/material.dart';

/// A score set as a figure rather than a dial.
///
/// A ring spends a 200-pixel square saying one number, and three of them
/// stacked was most of the first screenful of this app. Set as type — an
/// eyebrow, the numeral, a fine rule carrying the same proportion the arc
/// carried, and the verdict word — the same three scores take a third of the
/// height and read in the order they should be read. The dial still earns its
/// place on the detail screen, where studying the number is the point.
///
/// Three states, and the difference between them matters: a real score draws
/// its rule; a score still gathering history draws one notch per night
/// recorded; a stream with no data draws an empty track and says why rather
/// than displaying a zero.
class ScoreFigure extends StatelessWidget {
  const ScoreFigure({
    super.key,
    required this.score,
    required this.color,
    this.compact = false,
    this.delay = Duration.zero,
    this.onTap,
  });

  final DailyScore score;
  final Color color;

  /// Compact figures flank the hero and drop to a smaller numeral.
  final bool compact;

  final Duration delay;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    final numeralStyle = AppTheme.numeral(
      compact ? theme.textTheme.headlineMedium : theme.textTheme.displayLarge,
    )?.copyWith(height: 0.95);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          score.kind.label.toUpperCase(),
          style: theme.textTheme.labelSmall,
        ),
        SizedBox(height: compact ? 8 : 12),
        switch (score.availability) {
          ScoreAvailability.ready => AnimatedCounter(
              value: score.value,
              duration: Motion.scoreDraw,
              style: numeralStyle,
              semanticsLabel:
                  '${score.kind.label} score ${score.value}, ${score.label}',
            ),
          ScoreAvailability.buildingBaseline => Text(
              '${score.nightsRecorded}',
              style: numeralStyle?.copyWith(color: colors.inkMuted),
            ),
          ScoreAvailability.noData => Text(
              '—',
              style: numeralStyle?.copyWith(color: colors.inkFaint),
            ),
        },
        SizedBox(height: compact ? 10 : 14),
        _ScoreRule(score: score, color: color, delay: delay),
        SizedBox(height: compact ? 8 : 10),
        Text(
          switch (score.availability) {
            ScoreAvailability.ready => score.label,
            ScoreAvailability.buildingBaseline =>
              'of ${score.nightsRequired} nights',
            ScoreAvailability.noData => 'No data yet',
          },
          style: (compact
                  ? theme.textTheme.bodySmall
                  : theme.textTheme.titleMedium)
              ?.copyWith(
            color: score.isReady ? color : colors.inkFaint,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );

    if (onTap == null) return body;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: body,
    );
  }
}

/// The proportion the arc used to carry, straightened out.
class _ScoreRule extends StatelessWidget {
  const _ScoreRule({
    required this.score,
    required this.color,
    required this.delay,
  });

  final DailyScore score;
  final Color color;
  final Duration delay;

  static const _height = 3.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (score.availability == ScoreAvailability.buildingBaseline) {
      // One notch per night required, filled as they are recorded — the same
      // information the segmented dial carried, and legible at a glance
      // rather than needing to be counted around a circle.
      final total = score.nightsRequired == 0 ? 1 : score.nightsRequired;
      return SizedBox(
        height: _height,
        child: Row(
          children: [
            for (var i = 0; i < total; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: i < score.nightsRecorded
                        ? color
                        : colors.surfaceRaised,
                    borderRadius: BorderRadius.circular(_height / 2),
                  ),
                  child: const SizedBox(height: _height),
                ),
              ),
            ],
          ],
        ),
      );
    }

    final target = score.isReady ? score.value / 100 : 0.0;
    final draw = Motion.scaled(context, Motion.scoreDraw);
    // The stagger is part of the animation, so it goes away with it. Adding
    // the delay unconditionally would leave a reduced-motion figure still
    // sliding for the length of its own offset.
    final stagger = draw == Duration.zero ? Duration.zero : delay;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: draw + stagger,
      curve: stagger == Duration.zero
          ? Motion.drawCurve
          // The stagger is spent inside the curve rather than on a timer, so
          // three figures arriving together cost three tweens and no futures.
          : Interval(
              (stagger.inMilliseconds /
                      (draw.inMilliseconds + stagger.inMilliseconds))
                  .clamp(0.0, 0.9),
              1,
              curve: Motion.drawCurve,
            ),
      builder: (context, value, _) => ClipRRect(
        borderRadius: BorderRadius.circular(_height / 2),
        child: SizedBox(
          height: _height,
          child: Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(color: colors.surfaceRaised),
              ),
              FractionallySizedBox(
                widthFactor: value.clamp(0.0, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    // The rule travels through two neighbouring hues on its
                    // way across, so it reads as a lit edge rather than a
                    // painted bar.
                    gradient: LinearGradient(
                      colors: [color, _shiftHue(color, 26, 0.03)],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Moves a colour along the wheel without leaving its family.
  static Color _shiftHue(Color color, double degrees, double lighten) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withHue((hsl.hue + degrees) % 360)
        .withLightness((hsl.lightness + lighten).clamp(0.0, 1.0))
        .toColor();
  }
}
