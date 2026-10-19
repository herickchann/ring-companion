import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/score_ring.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/domain/models/scores.dart';

class ReadinessCard extends StatelessWidget {
  const ReadinessCard({super.key, required this.score});
  final DailyScore score;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    return Material(
      color: Color.alphaBlend(
        colors.readiness.withValues(alpha: .09),
        colors.surface,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: colors.readiness.withValues(alpha: .22)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            context.push(AppRoutes.score(ScoreKind.readiness, score.date)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final text = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'YOUR DAILY READINESS',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.readiness,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    score.isReady
                        ? 'Make room for you.'
                        : 'Getting to know you.',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    score.summary.isNotEmpty
                        ? score.summary
                        : 'Wear your ring overnight. Your personal baseline builds with seven nights of sleep.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'See what goes into your score  →',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.readiness,
                    ),
                  ),
                ],
              );
              final dial = ScoreRing(
                score: score,
                color: colors.readiness,
                size:
                    112 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
                strokeWidth: 8,
                compact: true,
              );
              if (constraints.maxWidth < 310 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    text,
                    const SizedBox(height: 18),
                    Center(child: dial),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: text),
                  const SizedBox(width: 20),
                  dial,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
