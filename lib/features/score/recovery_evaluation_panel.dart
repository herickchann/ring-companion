import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
import 'package:ring_companion/domain/services/recovery_evaluation.dart';

class RecoveryEvaluationPanel extends ConsumerWidget {
  const RecoveryEvaluationPanel({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(recoveryCheckInsProvider);
    if (entries.isLoading) return const SizedBox.shrink();
    if (entries.hasError) {
      return TextButton(
        onPressed: () => ref.invalidate(recoveryCheckInsProvider),
        child: const Text('Couldn’t load your check-ins. Try again'),
      );
    }
    final report = const RecoveryEvaluation().summarize(entries.value ?? []);
    final days = report['checkInDays'] as int;
    // Nothing to compare until the first check-in, which Today asks for.
    if (days == 0) return const SizedBox.shrink();
    final fatigue = report['sameDayFatigueAssociation'] as Map;
    final future = report['futureUnwellWithin3Days'] as Map;
    final onsets = report['unwellOnsets'] as Map;
    final excluded = report['excludedDays'] as int;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: DashboardDisclosure(
        title: 'Does it match how you feel?',
        subtitle: 'From $days check-in${days == 1 ? '' : 's'}',
        icon: Icons.favorite_outline,
        accent: context.colors.readiness,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FactList(
              rows: [
                (
                  'Readiness under 70',
                  _tired(fatigue['readinessBelow70'] as Map),
                ),
                (
                  'Over an hour short on sleep',
                  _tired(fatigue['sleepShortfallOver60Minutes'] as Map),
                ),
                (
                  'Heart rate up 3 bpm or more',
                  _tired(fatigue['restingHeartRateRiseAtLeast3'] as Map),
                ),
                (
                  'Unwell within 3 days of a warning',
                  _share(future, (count, total) => '$count of $total'),
                ),
                (
                  'Got ill without a warning',
                  '${onsets['missed']} of ${onsets['evaluable']}',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${excluded > 0 ? '$excluded day${excluded == 1 ? '' : 's'} couldn’t be compared fairly and ${excluded == 1 ? 'isn’t' : 'aren’t'} counted. ' : ''}'
              'This is a rough tally, not proof. Your data export has the full detail.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  static String _tired(Map signal) =>
      _share(signal, (count, total) => 'Tired $count of $total days');

  /// How often the signal was followed by what it hints at.
  static String _share(Map signal, String Function(int, int) describe) {
    final count = signal['positiveWithEvent'] as int;
    final total = count + (signal['positiveWithoutEvent'] as int);
    return total == 0 ? 'Hasn’t happened yet' : describe(count, total);
  }
}
