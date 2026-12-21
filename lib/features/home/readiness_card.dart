import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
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
    return Semantics(
      button: true,
      child: DashboardPanel(
        accent: colors.readiness,
        ambient: true,
        padding: EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            side: BorderSide(color: colors.readiness.withValues(alpha: .22)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () =>
                context.push(AppRoutes.score(ScoreKind.readiness, score.date)),
            child: Padding(
              padding: AppTheme.cardPadding,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final text = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily readiness',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.readiness,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(switch (score.availability) {
                        ScoreAvailability.ready => 'Your recovery today',
                        ScoreAvailability.buildingBaseline =>
                          'Learning your normal',
                        ScoreAvailability.noData => 'No readiness yet',
                      }, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        score.summary.isNotEmpty
                            ? score.summary
                            : 'Wear your ring overnight. It takes seven nights to learn your normal.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'See why  →',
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
                        84 *
                        MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
                    strokeWidth: 8,
                    compact: true,
                  );
                  if (constraints.maxWidth < 260 ||
                      MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        text,
                        const SizedBox(height: 12),
                        Center(child: dial),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: text),
                      const SizedBox(width: 12),
                      dial,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
