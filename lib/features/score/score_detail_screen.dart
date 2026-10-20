import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/contributor_list.dart';
import 'package:ring_companion/core/widgets/section.dart';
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
/// it reads the contributors underneath.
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
    final scores = ref.watch(scoresProvider(day)).value;
    final score = scores?.where((s) => s.kind == kind).firstOrNull;
    final history = ref.watch(scoreHistoryProvider(kind)).value ?? [];

    return AppScreen(
      title: kind.label,
      slivers: [
        if (scores == null)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          )
        else
          ScreenContent(
            children: [
              Center(
                child: Text(
                  isToday ? 'Today' : Format.longDate(day),
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const Gap(20),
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
                  size: 196,
                  strokeWidth: 13,
                ),
              ),
              if (score != null && score.summary.isNotEmpty) ...[
                const Gap(26),
                Text(
                  score.summary,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 16.5,
                    height: 1.5,
                  ),
                ),
              ],
              const Gap(20),
              Text(
                'An experimental wellness estimate from your ring readings. These weights are transparent, but have not been clinically validated and are not Oura or Ultrahuman scores.',
                style: theme.textTheme.bodySmall,
              ),
              if (score != null)
                Text(
                  'Algorithm: ${score.algorithm} · ${Format.longDate(day)} · contributions exclude unavailable inputs',
                  style: theme.textTheme.bodySmall,
                ),
              const Gap.section(),
              if (score == null)
                const EmptyState(
                  icon: Icons.remove,
                  title: 'Nothing recorded for this day',
                  message: 'Wear the ring and sync to fill the gap.',
                )
              else if (score.availability ==
                  ScoreAvailability.buildingBaseline) ...[
                const SectionHeader('Building your baseline', rule: false),
                Text(
                  'This score compares each night against your own normal, '
                  'so it needs ${score.nightsRequired} nights before it '
                  'means anything. ${score.nightsRecorded} recorded so far.',
                  style: theme.textTheme.bodyMedium,
                ),
              ] else if (score.contributors.isNotEmpty) ...[
                const SectionHeader(
                  'Contributors',
                  rule: false,
                  subtitle:
                      'Every input, with the value measured and the '
                      'personal baseline it was weighed against.',
                ),
                ContributorList(contributors: score.contributors, color: color),
              ],
              if (history.length >= 3) ...[
                const Gap.section(),
                SectionHeader(
                  'Last 30 days',
                  trailing: Text(
                    'Average ${_average(history)?.round() ?? '—'}',
                    style: AppTheme.numeral(theme.textTheme.bodySmall),
                  ),
                ),
                Sparkline(
                  values: history
                      .map(
                        (entry) =>
                            entry.isReady ? entry.value.toDouble() : null,
                      )
                      .toList(),
                  color: color,
                  height: 72,
                  baseline: _average(history),
                ),
                const SizedBox(height: 10),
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
            ],
          ),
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
