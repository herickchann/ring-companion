import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:flutter/material.dart';

/// Everything a page knows beyond its headline, folded away until asked for.
///
/// Nothing the app used to show was removed to make the pages quiet; it was
/// moved here. The page answers the question it was opened for, and the
/// breakdowns, secondary charts and scores wait one tap away for whoever
/// wants them.
class MoreDetails extends StatefulWidget {
  const MoreDetails({super.key, required this.summary, required this.children});

  /// What is folded away, as a short list — so the row says what opening it
  /// will show rather than only that there is more.
  final String summary;

  final List<Widget> children;

  @override
  State<MoreDetails> createState() => _MoreDetailsState();
}

class _MoreDetailsState extends State<MoreDetails> {
  bool _open = false;

  void _toggle() {
    Haptics.tap();
    setState(() => _open = !_open);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final details = _open
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [const SizedBox(height: 12), ...widget.children],
          )
        : const SizedBox(width: double.infinity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: _open,
          child: GlassSurface(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _toggle,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: AppTheme.cardPadding,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _open ? 'Fewer details' : 'More details',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.summary,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: Motion.scaled(context, Motion.quick),
                        child: Icon(Icons.expand_more, color: colors.inkMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // An AnimatedSize given no time to run throws during layout.
        if (Motion.reduced(context))
          details
        else
          AnimatedSize(
            duration: Motion.transition,
            curve: Motion.transitionCurve,
            alignment: Alignment.topCenter,
            child: details,
          ),
      ],
    );
  }
}

/// A score, set down to one line that opens its breakdown.
///
/// The three scores used to lead Today at full size. They are derived from
/// the ring's readings rather than read off it, so they now sit inside the
/// page for the reading they summarise — still one tap from every
/// contributor behind them.
class ScoreRow extends StatelessWidget {
  const ScoreRow({
    super.key,
    required this.kind,
    required this.score,
    required this.color,
    required this.onTap,
  });

  final ScoreKind kind;
  final DailyScore? score;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final score = this.score;

    final trailing = switch (score?.availability) {
      ScoreAvailability.ready => Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${score!.value}',
              style: AppTheme.numeral(theme.textTheme.titleMedium),
            ),
            TextSpan(
              text: '  ${score.label}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        textAlign: TextAlign.end,
      ),
      ScoreAvailability.buildingBaseline => Text(
        'Learning your normal',
        textAlign: TextAlign.end,
        style: theme.textTheme.bodySmall,
      ),
      _ => Text(
        '—',
        textAlign: TextAlign.end,
        style: theme.textTheme.bodySmall,
      ),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: AppTheme.rowPadding,
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${kind.label} score',
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Expanded(child: trailing),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, size: 20, color: colors.inkFaint),
          ],
        ),
      ),
    );
  }
}
