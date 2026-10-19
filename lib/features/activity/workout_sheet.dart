import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/workout_icon.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/workout_classifier.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Says what a session was — or, for one already named, changes it.
///
/// This is the app's only source of ground truth about what the wearer does,
/// so it is built to cost as little as possible: a guess it is confident about
/// is one tap to confirm, and everything else is one tap to pick.
Future<void> showWorkoutSheet(BuildContext context, DetectedWorkout workout) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _WorkoutSheet(workout: workout),
  );
}

class _WorkoutSheet extends ConsumerWidget {
  const _WorkoutSheet({required this.workout});

  final DetectedWorkout workout;

  Future<void> _label(
    BuildContext context,
    WidgetRef ref,
    WorkoutKind kind,
  ) async {
    Haptics.tap();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await ref.read(workoutRepositoryProvider).confirm(workout.start, kind);
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Saved as ${kind.label.toLowerCase()}. The more you label, the '
          'better it knows your sessions.',
        ),
      ),
    );
  }

  Future<void> _dismiss(BuildContext context, WidgetRef ref) async {
    Haptics.tap();
    final navigator = Navigator.of(context);
    await ref.read(workoutRepositoryProvider).dismiss(workout.start);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final repository = ref.watch(workoutRepositoryProvider);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
        child: FutureBuilder<WorkoutGuess>(
          future: repository.guessFor(workout),
          builder: (context, snapshot) {
            final guess = snapshot.data;
            final suggestion =
                !workout.confirmed && guess != null && guess.confidence >= 0.5
                ? guess.kind
                : null;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  workout.confirmed ? workout.kind.label : 'What was this?',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(_summary(workout), style: theme.textTheme.bodySmall),
                if (workout.origin != WorkoutOrigin.recorded)
                  const Text(
                    'Detected times are approximate. Sparse history may not identify the activity; your correction is kept.',
                  ),
                const SizedBox(height: 4),
                Text(
                  workout.caloriesFromHeartRate
                      ? '${workout.calories} kcal, worked out from your heart '
                            'rate.'
                      : '${workout.calories} kcal, counted from steps — the '
                            'energy can vary with activity and sensor quality. '
                            '',
                  style: theme.textTheme.bodySmall,
                ),
                if (guess != null && !workout.confirmed) ...[
                  const SizedBox(height: 18),
                  Notice(
                    message: guess.reason,
                    accent: colors.awake,
                    icon: Icons.auto_awesome_outlined,
                  ),
                ],
                if (suggestion != null) ...[
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _label(context, ref, suggestion),
                      icon: Icon(suggestion.icon, size: 18),
                      label: Text(
                        'Yes, it was ${suggestion.label.toLowerCase()}',
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  suggestion != null
                      ? 'Something else?'
                      : workout.confirmed
                      ? 'Change it'
                      : 'Pick the closest',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  children: [
                    for (final kind in WorkoutKind.pickerOrder)
                      ChoiceChip(
                        selected: workout.confirmed && workout.kind == kind,
                        showCheckmark: false,
                        avatar: Icon(
                          kind.icon,
                          size: 16,
                          color: workout.confirmed && workout.kind == kind
                              ? colors.deep
                              : colors.inkMuted,
                        ),
                        label: Text(kind.label),
                        onSelected: (_) => _label(context, ref, kind),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Rule(),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () => _dismiss(context, ref),
                  icon: const Icon(Icons.block, size: 17),
                  label: const Text('Not a workout'),
                  style: TextButton.styleFrom(foregroundColor: colors.inkMuted),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _summary(DetectedWorkout workout) {
    final parts = <String>[
      '${Format.weekday(workout.start)} ${Format.time(workout.start)}',
      Format.duration(workout.duration.inMinutes),
      if (workout.steps > 0) '${Format.count(workout.steps)} steps',
      if (workout.averageHeartRate != null)
        'avg ${workout.averageHeartRate} bpm',
      if (workout.peakHeartRate != null) 'peak ${workout.peakHeartRate}',
    ];
    return parts.join(' · ');
  }
}
