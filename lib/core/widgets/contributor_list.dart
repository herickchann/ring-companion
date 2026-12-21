import 'dart:math' as math;

import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
import 'package:ring_companion/core/widgets/chart_marks.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:flutter/material.dart';

/// The breakdown behind a score.
///
/// Every contributor shows the measured value, the personal baseline it was
/// compared against, and the share of its points earned. No black boxes.
class ContributorList extends StatelessWidget {
  const ContributorList({
    super.key,
    required this.contributors,
    required this.color,
  });

  final List<ScoreContributor> contributors;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (contributors.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < contributors.length; i++)
          Padding(
            padding: EdgeInsets.only(
              bottom: i == contributors.length - 1 ? 0 : 16,
            ),
            child: _ContributorRow(
              contributor: contributors[i],
              color: color,
              index: i,
            ),
          ),
      ],
    );
  }
}

class _ContributorRow extends StatelessWidget {
  const _ContributorRow({
    required this.contributor,
    required this.color,
    required this.index,
  });

  final ScoreContributor contributor;
  final Color color;

  /// Place in the list, so the bars fill one after another.
  final int index;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    return Semantics(
      label:
          '${contributor.title}. ${contributor.detail}. '
          '${(contributor.ratio * 100).round()} percent of available points.',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    contributor.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  '${contributor.earned.round()}'
                  '/${contributor.weight.round()}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DrawIn(
              replay: contributor.ratio,
              duration: Motion.cascade,
              curve: Interval(
                math.min(0.08 * index, 0.4),
                1,
                curve: Motion.drawCurve,
              ),
              builder: (context, drawn) => MeterBar(
                value: contributor.ratio * drawn,
                // Weak contributors are the ones worth noticing.
                color: contributor.ratio < 0.5 ? colors.awake : color,
                height: 5,
              ),
            ),
            const SizedBox(height: 4),
            Text(contributor.detail, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
