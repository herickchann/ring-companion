import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/metric_tile.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:flutter/material.dart';

/// The few facts that sit under a page's chart, ruled above and below.
///
/// Three is the budget. A detail page leads with one figure and one chart;
/// these are what that chart cannot show on its own, and anything past three
/// belongs behind "More details" rather than in this row.
class FactRow extends StatelessWidget {
  const FactRow({super.key, required this.facts});

  final List<Fact> facts;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, thickness: 1, color: colors.line),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: StatGrid(columns: facts.length, children: facts),
        ),
        Divider(height: 1, thickness: 1, color: colors.line),
      ],
    );
  }
}

/// One cell of a [FactRow]: a plain label over a figure.
class Fact extends StatelessWidget {
  const Fact({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.color,
  });

  final String label;

  /// Null draws the dash.
  final String? value;
  final String? unit;

  /// A key swatch before the label, for a fact that names a colour in the
  /// chart above it.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final figure = AppTheme.numeral(theme.textTheme.titleLarge)?.copyWith(
      fontSize: 20,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.4,
      color: value == null ? colors.inkFaint : colors.ink,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (color != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: value ?? '—', style: figure),
              if (value != null && unit != null)
                TextSpan(text: ' $unit', style: theme.textTheme.bodySmall),
            ],
          ),
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.fade,
        ),
      ],
    );
  }
}

/// Label-and-value lines, one per row, for the facts that only matter once
/// someone has asked for more.
class FactList extends StatelessWidget {
  const FactList({super.key, required this.rows});

  final List<(String label, String value)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const Rule(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    rows[i].$1,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: context.colors.inkMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Flexible so a value carrying its comparison ("54 bpm ·
                // usual 52") wraps on a narrow phone instead of overflowing.
                Flexible(
                  child: Text(
                    rows[i].$2,
                    textAlign: TextAlign.end,
                    style: AppTheme.numeral(
                      theme.textTheme.bodyLarge,
                    )?.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
