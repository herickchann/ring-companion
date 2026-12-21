import 'package:ring_companion/features/score/recovery_evaluation_panel.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/contributor_list.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
import 'package:ring_companion/domain/services/score_engine.dart';
import 'package:ring_companion/core/widgets/score_ring.dart';
import 'package:ring_companion/core/widgets/sparkline.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The breakdown behind one score.
///
/// This is the one screen where the dial earns its two hundred pixels. On the
/// day views a score is one figure among several and is set as type; here the
/// number *is* the screen, and the arc gives the eye somewhere to land while
/// it reads the contributors underneath. How the number was reached is folded
/// away at the end.
class ScoreDetailScreen extends ConsumerWidget {
  const ScoreDetailScreen({super.key, required this.kind, this.date});

  final ScoreKind kind;

  /// The day being studied. Null means today — the screen used to assume
  /// that unconditionally, so opening a score from a night three days back
  /// silently showed this morning's number instead.
  final DateTime? date;

  Color _colorFor(AppColors colors) => switch (kind) {
    ScoreKind.readiness => colors.readiness,
    ScoreKind.sleep => colors.sleep,
    ScoreKind.activity => colors.activity,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final color = _colorFor(colors);

    final day = startOfDay(date ?? DateTime.now());
    final isToday = day == startOfDay(DateTime.now());
    final scoresState = ref.watch(scoresProvider(day));
    final scores = scoresState.value;
    final score = scores?.where((s) => s.kind == kind).firstOrNull;
    final allHistory =
        ref.watch(scoreHistoryProvider(kind)).value ?? <DailyScore>[];
    // A change of algorithm is a break in the series, not a physiological jump.
    final history = allHistory
        .where((s) => s.algorithm == score?.algorithm)
        .toList();

    return DetailScreen(
      title: '${kind.label} score',
      children: [
        DataStatus(
          value: scoresState,
          label: '${kind.label.toLowerCase()} score',
          onRetry: () => ref.invalidate(scoresProvider(day)),
        ),
        if (scoresState.hasValue) ...[
          Center(
            child: Text(
              isToday ? 'Today' : Format.longDate(day),
              style: theme.textTheme.bodySmall,
            ),
          ),
          const Gap(16),
          Center(
            child: ScoreRing(
              score:
                  score ??
                  DailyScore.unavailable(
                    kind: kind,
                    date: day,
                    availability: ScoreAvailability.noData,
                  ),
              color: color,
              size: 168,
              strokeWidth: 12,
            ),
          ),
          if (score != null && score.summary.isNotEmpty) ...[
            const Gap(20),
            Text(
              score.summary,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ],
          const Gap(24),
          if (score == null)
            const EmptyState(
              icon: Icons.remove,
              title: 'Nothing recorded for this day',
              message: 'Wear the ring and sync to fill the gap.',
            )
          else if (score.contributors.isNotEmpty)
            DashboardPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('What shaped it', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 16),
                  ContributorList(
                    contributors: score.contributors,
                    color: color,
                  ),
                  if (score.evidence?.missing case final missing?
                      when missing.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Not counted: ${missing.map(ScoreContributor.titleOf).join(', ').toLowerCase()}.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          if (history.length >= 3) ...[
            const Gap(12),
            DashboardPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Last 30 days',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        'Average ${_average(history)?.round() ?? '—'}',
                        style: AppTheme.numeral(theme.textTheme.bodySmall),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Sparkline(
                    values: history
                        .map(
                          (entry) =>
                              entry.isReady ? entry.value.toDouble() : null,
                        )
                        .toList(),
                    color: color,
                    height: 56,
                    baseline: _average(history),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        Format.dayMonth(history.first.date),
                        style: AppTheme.numeral(theme.textTheme.bodySmall),
                      ),
                      Text(
                        Format.dayMonth(history.last.date),
                        style: AppTheme.numeral(theme.textTheme.bodySmall),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (kind == ScoreKind.readiness) const RecoveryEvaluationPanel(),
          if (score != null) ...[
            const Gap(12),
            DashboardDisclosure(
              title: 'How it’s worked out',
              icon: Icons.tune,
              accent: color,
              child: _Method(score: score),
            ),
          ],
        ],
      ],
    );
  }

  double? _average(List<DailyScore> history) {
    final values = history
        .where((entry) => entry.isReady)
        .map((entry) => entry.value)
        .toList();
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }
}

/// The working behind a score, for whoever wants to check it.
class _Method extends StatelessWidget {
  const _Method({required this.score});

  final DailyScore score;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    final evidence = score.evidence;
    final sleepEnd = evidence?.sleepEnd;
    final calculatedAt = score.calculatedAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FactList(
          rows: [
            if (evidence != null) ...[
              (
                'Readings used',
                '${ScoreEngine.readinessWeights.length - evidence.missing.length}'
                    ' of ${ScoreEngine.readinessWeights.length}',
              ),
              ('Compared with', '${evidence.baselineDays} earlier days'),
            ],
            if (sleepEnd != null) ('Woke up', Format.time(sleepEnd)),
            if (calculatedAt != null)
              ('Updated', Format.dateTime(calculatedAt)),
          ],
        ),
        for (final line in [
          if (evidence != null) ...[
            if (evidence.provisional)
              'Still early days. Expect this to shift as it learns your normal.',
            ?evidence.heartCoverage,
            ...evidence.coverage,
            ...evidence.notes,
          ],
          'This is an experimental score, not medical advice. If it doesn’t '
              'match how you feel, trust how you feel.',
          'Version ${score.algorithm}',
        ]) ...[const SizedBox(height: 8), Text(line, style: style)],
      ],
    );
  }
}
