import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/domain/services/recovery_evaluation.dart';

class RecoveryEvaluationPanel extends ConsumerWidget {
  const RecoveryEvaluationPanel({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(recoveryCheckInsProvider);
    if (entries.isLoading) return const Text('Loading personal comparison…');
    if (entries.hasError) {
      return TextButton(
        onPressed: () => ref.invalidate(recoveryCheckInsProvider),
        child: const Text('Retry personal comparison'),
      );
    }
    final report = const RecoveryEvaluation().summarize(entries.value ?? []);
    final fatigue = report['sameDayFatigueAssociation'] as Map;
    final readiness = fatigue['readinessBelow70'] as Map;
    final future = report['futureUnwellWithin3Days'] as Map;
    final onsets = report['unwellOnsets'] as Map;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: const Text('Personal comparison'),
      subtitle: Text(
        '${report['checkInDays']} check-in days · ${readiness['n']} comparable days',
      ),
      children: [
        const Text(
          'Exploratory counts, not validated accuracy. We compare the saved assessment with your check-in; later syncs do not rewrite it. Same-day fatigue is an association, not a forecast.',
        ),
        const SizedBox(height: 12),
        for (final item in [
          ('Readiness below 70', fatigue['readinessBelow70'] as Map),
          (
            'Sleep more than 1 hour short',
            fatigue['sleepShortfallOver60Minutes'] as Map,
          ),
          (
            'Resting heart rate up 3 bpm',
            fatigue['restingHeartRateRiseAtLeast3'] as Map,
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${item.$1}: ${item.$2['positiveWithEvent']} signals with moderate/high fatigue, '
                '${item.$2['positiveWithoutEvent']} without; ${item.$2['negativeWithEvent']} fatigue days without a signal.',
              ),
            ),
          ),
        Text(
          '${report['excludedDays']} days excluded because timing, score version, score exposure or corrections made comparison unsuitable. Missing inputs can further reduce paired days.',
        ),
        const SizedBox(height: 12),
        Text(
          'Future unwell reports: ${future['n']} fully labelled 3-day windows; '
          '${future['positiveWithEvent']} warnings followed by an unwell report, '
          '${future['positiveWithoutEvent']} without; ${future['negativeWithEvent']} unwell windows without a warning.',
        ),
        const SizedBox(height: 8),
        Text(
          '${onsets['evaluable']} unwell onsets had three healthy, fully observed prior days; ${onsets['missed']} had no preceding warning. Lead days for observed warnings: ${(onsets['leadCalendarDays'] as List).join(', ')}.',
        ),
        const Text(
          'Windows overlap and are not independent illness episodes. These are self-reports, not diagnoses. Use Settings → Export for the saved records and evaluation details.',
        ),
      ],
    );
  }
}
