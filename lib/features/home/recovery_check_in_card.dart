import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/widgets/entrance.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/domain/models/recovery_check_in.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/features/home/readiness_card.dart';

/// Check-in precedes the optional score, without claiming enforced blinding.
class RecoveryCheckInCard extends ConsumerStatefulWidget {
  const RecoveryCheckInCard({super.key});
  @override
  ConsumerState<RecoveryCheckInCard> createState() =>
      _RecoveryCheckInCardState();
}

class _RecoveryCheckInCardState extends ConsumerState<RecoveryCheckInCard> {
  DateTime? revealedDay;
  bool opening = false;
  @override
  Widget build(BuildContext context) {
    final day = ref.watch(todayDateProvider);
    final entries = ref.watch(recoveryCheckInsProvider);
    final existing = entries.value?.where((e) => e.day == day).firstOrNull;
    final scores = ref.watch(todayScoresProvider).value;
    final score = scores?[ScoreKind.readiness];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardPanel(
          padding: AppTheme.cardListPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How do you feel?',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                existing == null
                    ? 'A quick check-in, best done before you look at your readiness.'
                    : 'Thanks. Today’s check-in is saved.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.colors.inkMuted,
                ),
              ),
              if (entries.hasError)
                const Text('Check-ins could not be loaded. Try again.'),
              Wrap(
                spacing: 24,
                children: [
                  TextButton(
                    style: AppTheme.inlineAction,
                    onPressed: opening || entries.isLoading || entries.hasError
                        ? null
                        : () => _open(existing),
                    child: Text(
                      opening
                          ? 'Loading…'
                          : existing == null
                          ? 'Check in'
                          : 'Edit check-in',
                    ),
                  ),
                  if (existing == null && revealedDay != day)
                    TextButton(
                      style: AppTheme.inlineAction,
                      onPressed: () => setState(() => revealedDay = day),
                      child: const Text('View readiness'),
                    ),
                  if (entries.hasError)
                    TextButton(
                      style: AppTheme.inlineAction,
                      onPressed: () => ref.invalidate(recoveryCheckInsProvider),
                      child: const Text('Retry'),
                    ),
                ],
              ),
            ],
          ),
        ),
        // The score opens out under the check-in rather than pushing the day's
        // readings down in one jump.
        AnimatedSize(
          duration: Motion.scaled(context, Motion.transition),
          curve: Motion.transitionCurve,
          alignment: Alignment.topCenter,
          child: (existing != null || revealedDay == day) && score != null
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Entrance(child: ReadinessCard(score: score)),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Future<void> _open(RecoveryCheckIn? existing) async {
    setState(() => opening = true);
    try {
      final day = ref.read(todayDateProvider);
      final scores = await ref.read(todayScoresProvider.future);
      final metrics = await ref.read(dailyMetricsProvider(day).future);
      final baselines = await ref.read(baselinesProvider(day).future);
      final profile = await ref.read(userProfileProvider.future);
      final strain = await ref.read(strainReportProvider.future);
      final score = scores[ScoreKind.readiness];
      final baseline = baselines[BaselineMetric.restingHeartRate];
      final assessment = <String, dynamic>{
        'capturedAt': DateTime.now().toUtc().toIso8601String(),
        'algorithm': score?.algorithm,
        'readiness': score?.isReady == true ? score!.value : null,
        'scoreCalculatedAt': score?.calculatedAt?.toUtc().toIso8601String(),
        'evidence': score?.evidence?.toJson(),
        'contributors': [
          for (final c in score?.contributors ?? <ScoreContributor>[])
            {
              'label': c.label,
              'value': c.value,
              'baseline': c.baseline,
              'weight': c.weight,
              'earned': c.earned,
            },
        ],
        'sleepMinutes': metrics.sleep?.isUsable == true
            ? metrics.sleep!.asleepMinutes
            : null,
        'sleepGoalMinutes': profile.sleepGoalMinutes,
        'restingHeartRateDelta':
            metrics.restingHeartRate != null && baseline?.isUsable == true
            ? metrics.restingHeartRate! - baseline!.typical
            : null,
        'strain': strain.level.name,
        'strainAlgorithm': StrainWatch.algorithm,
      };
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        // Clear of the floating tab bar when opened from a tab.
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (_) => _CheckInSheet(
          day: day,
          assessment: assessment,
          existing: existing,
          wasRevealed: revealedDay == day,
        ),
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Couldn’t load today’s readiness. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }
}

class _CheckInSheet extends ConsumerStatefulWidget {
  const _CheckInSheet({
    required this.day,
    required this.assessment,
    this.existing,
    this.wasRevealed = false,
  });
  final DateTime day;
  final Map<String, dynamic> assessment;
  final RecoveryCheckIn? existing;
  final bool wasRevealed;
  @override
  ConsumerState<_CheckInSheet> createState() => _CheckInSheetState();
}

class _CheckInSheetState extends ConsumerState<_CheckInSheet> {
  int? fatigue, stress;
  bool? unwell, viewed;
  final contexts = <String>{};
  final note = TextEditingController();
  bool saving = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    fatigue = e?.fatigue;
    stress = e?.stress;
    unwell = e?.unwell;
    viewed = e?.viewedScore;
    contexts.addAll(e?.context ?? []);
    note.text = e?.note ?? '';
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Widget choices(
    String title,
    List<String> labels,
    int? selected,
    void Function(int) change,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 16),
      Text(title, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        children: [
          for (var i = 0; i < labels.length; i++)
            ChoiceChip(
              label: Text(labels[i]),
              selected: selected == i,
              onSelected: saving
                  ? null
                  : (_) {
                      Haptics.tap();
                      setState(() => change(i));
                    },
            ),
        ],
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: AppTheme.sheetPadding.add(
        EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Daily check-in', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'This won’t change your readiness score.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          choices(
            'Fatigue',
            ['None', 'Mild', 'Moderate', 'High'],
            fatigue,
            (v) => fatigue = v,
          ),
          choices(
            'Perceived stress',
            ['Low', 'Medium', 'High'],
            stress,
            (v) => stress = v,
          ),
          choices(
            'Feeling unwell?',
            ['No', 'Yes'],
            unwell == null
                ? null
                : unwell!
                ? 1
                : 0,
            (v) => unwell = v == 1,
          ),
          if (widget.existing == null && !widget.wasRevealed)
            choices(
              'Already seen today’s readiness? (optional)',
              ['No', 'Yes'],
              viewed == null
                  ? null
                  : viewed!
                  ? 1
                  : 0,
              (v) => viewed = v == 1,
            ),
          const SizedBox(height: 16),
          Text(
            'Context (optional)',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final label in [
                'Hard exercise',
                'Alcohol',
                'Late meal',
                'Travel',
                'Medication change',
                'Cycle changes',
              ])
                FilterChip(
                  label: Text(label),
                  selected: contexts.contains(label),
                  onSelected: saving
                      ? null
                      : (v) {
                          Haptics.tap();
                          setState(() {
                            v ? contexts.add(label) : contexts.remove(label);
                          });
                        },
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: note,
            maxLength: 500,
            maxLines: 2,
            enabled: !saving,
            decoration: const InputDecoration(
              labelText: 'Symptoms or other notes (optional)',
            ),
          ),
          if (widget.existing != null)
            const Text(
              'You can fix this later, but edited days aren’t used in the comparison.',
            ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed:
                saving || fatigue == null || stress == null || unwell == null
                ? null
                : _save,
            child: Text(saving ? 'Saving…' : 'Save check-in'),
          ),
        ],
      ),
    ),
  );
  Future<void> _save() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final now = DateTime.now();
      if (DateTime(now.year, now.month, now.day) != widget.day) {
        throw StateError('Day changed');
      }
      await ref
          .read(recoveryRepositoryProvider)
          .save(
            RecoveryCheckIn(
              recordedAt: now,
              day: widget.day,
              fatigue: fatigue!,
              stress: stress!,
              unwell: unwell!,
              viewedScore: widget.wasRevealed ? true : viewed,
              context: contexts.toList(),
              note: note.text.trim(),
              assessment: widget.assessment,
            ),
          );
      ref.invalidate(recoveryCheckInsProvider);
      Haptics.success();
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (mounted) {
        setState(() {
          saving = false;
          error =
              'Couldn’t save. Try again, or reopen the check-in if it’s a new day.';
        });
      }
    }
  }
}
