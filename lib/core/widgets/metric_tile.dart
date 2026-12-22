import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
import 'package:ring_companion/core/widgets/chart_marks.dart';
import 'package:ring_companion/core/widgets/sparkline.dart';
import 'package:flutter/material.dart';

/// A single number with its unit and one line of context.
///
/// Unboxed. The old tile put every figure in a bordered card, which made four
/// readings look like four separate documents; set as cells in a ruled grid
/// they read as one table, which is what they are.
///
/// The dash state is deliberate: a metric with no reading shows "—" and says
/// so, rather than a zero that reads as a measurement.
class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.detail,
    this.accent,
    this.onTap,
    this.goal,
    this.spark,
    this.sparkReplay,
    this.delta,
  });

  final String label;
  final String? value;
  final String? unit;
  final String? detail;
  final Color? accent;
  final VoidCallback? onTap;

  /// Progress toward a personal goal, as a fraction that may exceed one.
  /// Renders the bar in place of [detail]'s first line.
  final double? goal;

  /// Oldest first. A dozen or so points is plenty at this size.
  final List<double?>? spark;

  /// Draws [spark] again whenever this changes. See [Sparkline.replay].
  final Object? sparkReplay;

  /// Signed change against the personal baseline, already formatted.
  final String? delta;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final hasValue = value != null;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),
        // A figure that changes is handed over rather than swapped: the old
        // one lifts away as the new one settles up into its place.
        AnimatedSwitcher(
          duration: Motion.scaled(context, Motion.transition),
          switchInCurve: Motion.drawCurve,
          switchOutCurve: Curves.easeIn,
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [...previous, ?current],
          ),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: animation.drive(
                Tween(
                  begin: Offset(0, child.key == ValueKey(value) ? 0.3 : -0.3),
                  end: Offset.zero,
                ),
              ),
              child: child,
            ),
          ),
          child: Row(
            key: ValueKey(value),
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  hasValue ? value! : '—',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.numeral(
                    theme.textTheme.headlineSmall,
                  )?.copyWith(color: hasValue ? colors.ink : colors.inkFaint),
                ),
              ),
              if (unit != null && hasValue) ...[
                const SizedBox(width: 4),
                Text(unit!, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (spark != null && spark!.whereType<double>().length >= 2) ...[
          const SizedBox(height: 12),
          Sparkline(
            values: spark!,
            replay: sparkReplay,
            color: accent ?? colors.inkMuted,
            height: 26,
          ),
        ],
        if (goal != null) ...[
          const SizedBox(height: 12),
          GoalBar(progress: goal!, color: accent ?? colors.deep),
        ],
        if (delta != null) ...[
          const SizedBox(height: 8),
          Text(delta!, style: AppTheme.numeral(theme.textTheme.bodySmall)),
        ],
        if (detail != null) ...[
          const SizedBox(height: 4),
          Text(
            detail!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.inkFaint),
          ),
        ],
      ],
    );

    if (onTap == null) return body;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: body,
      ),
    );
  }
}

/// Metric cells laid out as a ruled table.
///
/// Hairlines between the cells and nothing around the outside — the grid is
/// held together by its own alignment, and an outer border would only draw a
/// box the eye already sees.
class StatGrid extends StatelessWidget {
  const StatGrid({
    super.key,
    required this.children,
    this.columns = 2,
    this.rowSpacing = 20,
  });

  final List<Widget> children;
  final int columns;

  /// Vertical air inside each cell, above and below the rule.
  final double rowSpacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
        final fittingColumns = (constraints.maxWidth / (104 * scale))
            .floor()
            .clamp(1, columns);
        return _grid(context, fittingColumns);
      },
    );
  }

  Widget _grid(BuildContext context, int columns) {
    final colors = context.colors;
    if (children.isEmpty) return const SizedBox.shrink();

    final rows = <List<Widget>>[];
    for (var i = 0; i < children.length; i += columns) {
      rows.add(children.sublist(i, (i + columns).clamp(0, children.length)));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) Divider(height: 1, thickness: 1, color: colors.line),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < columns; c++) ...[
                  if (c > 0)
                    VerticalDivider(width: 1, thickness: 1, color: colors.line),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: r == 0 ? 0 : rowSpacing,
                        bottom: r == rows.length - 1 ? 0 : rowSpacing,
                        left: c == 0 ? 0 : 16,
                        right: c == columns - 1 ? 0 : 16,
                      ),
                      child: c < rows[r].length
                          ? rows[r][c]
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Progress toward a personal goal, as a rule rather than a pill.
///
/// The app has stored a step, sleep and calorie goal since the first launch,
/// fed all three to the score engine, and shown the user nothing but the
/// words "Goal 8,000". A goal you cannot see yourself approaching is not a
/// goal, so every figure that has one now carries its own bar.
class GoalBar extends StatelessWidget {
  const GoalBar({
    super.key,
    required this.progress,
    required this.color,
    this.height = 4,
    this.caption,
  });

  /// 0..1 under the goal, above 1 past it.
  final double progress;
  final Color color;
  final double height;

  /// Set under the bar. Usually "of 8,000".
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final met = progress >= 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DrawIn(
          // The draw plays once; the tween carries later changes, so a sync
          // moves the bar on from where it stood.
          builder: (context, drawn) => TweenAnimationBuilder<double>(
            tween: Tween(end: progress.clamp(0.0, 1.0)),
            duration: Motion.scaled(context, Motion.scoreDraw),
            curve: Motion.drawCurve,
            builder: (context, value, _) =>
                MeterBar(value: value * drawn, color: color, height: height),
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(child: Text(caption!, style: theme.textTheme.bodySmall)),
              Text(
                met ? 'Met' : '${(progress * 100).round()}%',
                style: AppTheme.numeral(theme.textTheme.bodySmall)?.copyWith(
                  color: met ? color : colors.inkFaint,
                  fontWeight: met ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
