import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';

class MovementControls extends ConsumerWidget {
  const MovementControls({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(routineSettingsProvider).value ?? {};
    final goal = ref.watch(movementGoalProvider).value;
    Future<void> save(String key, Object? value) async {
      await ref.read(appDatabaseProvider).putDocument('routine-settings', {
        ...settings,
        key: value,
        if (key == 'goalOverrideSteps')
          'goalOverrideDate': DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
          ).toIso8601String(),
      }, healthData: false);
      await ref.read(ringRepositoryProvider).recomputeScores();
      ref.read(dataVersionProvider.notifier).state++;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Rest mode'),
          subtitle: const Text('Keep tracking and pause movement goals'),
          value: settings['restMode'] == true,
          onChanged: (v) => save('restMode', v),
        ),
        if (goal != null) Text(goal.reason),
        if (goal?.steps != null)
          TextButton(
            onPressed: () async {
              final controller = TextEditingController(text: '${goal.steps}');
              final value = await showDialog<int>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Choose today’s goal'),
                  content: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Steps (1000–100000)',
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () {
                        final v = int.tryParse(controller.text);
                        if (v != null && v >= 1000 && v <= 100000) {
                          Navigator.pop(context, v);
                        }
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
              );
              controller.dispose();
              if (value != null) await save('goalOverrideSteps', value);
            },
            child: Text('Suggested target: ${goal!.steps} steps · change'),
          ),
        if (settings['goalOverrideSteps'] != null)
          TextButton(
            onPressed: () => save('goalOverrideSteps', null),
            child: const Text('Use automatic suggestion'),
          ),
      ],
    );
  }
}
