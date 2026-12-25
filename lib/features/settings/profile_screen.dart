import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/app_segmented_control.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => const DetailScreen(
    title: 'Profile and goals',
    children: [DashboardPanel(child: _Profile())],
  );
}

class _Profile extends ConsumerWidget {
  const _Profile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final database = ref.watch(appDatabaseProvider);
    final repository = ref.watch(ringRepositoryProvider);
    final profile = ref.watch(userProfileProvider).value;
    if (profile == null) return const SizedBox.shrink();

    Future<void> save(PreferencesCompanion companion) async {
      await database.savePreferences(companion);
      // The ring's own calorie maths depends on these, so push them across.
      await repository.pushProfileToRing();
      await repository.recomputeScores();
      ref.read(dataVersionProvider.notifier).state++;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _NumberRow(
          label: 'Height',
          value: profile.heightCm,
          unit: 'cm',
          min: 120,
          max: 220,
          onChanged: (value) =>
              save(PreferencesCompanion(heightCm: Value(value))),
        ),
        const Rule(),
        _NumberRow(
          label: 'Weight',
          value: profile.weightKg,
          unit: 'kg',
          min: 35,
          max: 200,
          onChanged: (value) =>
              save(PreferencesCompanion(weightKg: Value(value))),
        ),
        const Rule(),
        _NumberRow(
          label: 'Age',
          value: profile.age,
          unit: 'years',
          min: 12,
          max: 100,
          onChanged: (value) => save(PreferencesCompanion(age: Value(value))),
        ),
        const Gap(16),
        Text('Goals', style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        _NumberRow(
          label: 'Steps',
          value: profile.stepGoal,
          unit: 'steps',
          min: 2000,
          max: 25000,
          step: 500,
          onChanged: (value) =>
              save(PreferencesCompanion(stepGoal: Value(value))),
        ),
        const Rule(),
        _NumberRow(
          label: 'Sleep',
          value: profile.sleepGoalMinutes,
          unit: 'min',
          min: 300,
          max: 660,
          step: 15,
          onChanged: (value) =>
              save(PreferencesCompanion(sleepGoalMinutes: Value(value))),
        ),
        const Rule(),
        _NumberRow(
          label: 'Active calories',
          value: profile.calorieGoal,
          unit: 'kcal',
          min: 100,
          max: 1500,
          step: 50,
          onChanged: (value) =>
              save(PreferencesCompanion(calorieGoal: Value(value))),
        ),
        const Gap(16),
        Text('Sex', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        AppSegmentedControl<BiologicalSex>(
          segments: const [
            ButtonSegment(value: BiologicalSex.female, label: Text('Female')),
            ButtonSegment(value: BiologicalSex.male, label: Text('Male')),
          ],
          selected: {profile.sex},
          onSelectionChanged: (selection) =>
              save(PreferencesCompanion(sex: Value(selection.first.index))),
        ),
      ],
    );
  }
}

class _NumberRow extends StatelessWidget {
  const _NumberRow({
    required this.label,
    required this.value,
    required this.unit,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1,
  });

  final String label;
  final int value;
  final String unit;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: value - step >= min
                ? () {
                    Haptics.tap();
                    onChanged(value - step);
                  }
                : null,
          ),
          SizedBox(
            width: 92,
            child: Text(
              '$value $unit',
              textAlign: TextAlign.center,
              style: AppTheme.numeral(
                theme.textTheme.bodyMedium,
              )?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: value + step <= max
                ? () {
                    Haptics.tap();
                    onChanged(value + step);
                  }
                : null,
          ),
        ],
      ),
    );
  }
}
