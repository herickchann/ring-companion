import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/core/theme/app_theme.dart';

Future<void> showMovementControlsSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SingleChildScrollView(
        padding: AppTheme.sheetPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Movement goals',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            const MovementControls(),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );

class MovementControls extends ConsumerStatefulWidget {
  const MovementControls({super.key});

  @override
  ConsumerState<MovementControls> createState() => _MovementControlsState();
}

class _MovementControlsState extends ConsumerState<MovementControls> {
  bool _saving = false;

  Future<void> _save(String key, Object? value) async {
    if (_saving) return;
    final database = ref.read(appDatabaseProvider);
    final repository = ref.read(ringRepositoryProvider);
    final dataVersion = ref.read(dataVersionProvider.notifier);
    final now = DateTime.now();
    setState(() => _saving = true);
    try {
      await database.patchDocument('routine-settings', {
        key: value,
        if (key == 'goalOverrideSteps')
          'goalOverrideDate': DateTime(
            now.year,
            now.month,
            now.day,
          ).toIso8601String(),
      }, healthData: false);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save your movement settings. Try again.'),
          ),
        );
      }
      return;
    }
    try {
      await repository.recomputeScores();
      dataVersion.state++;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Settings saved. Scores will update after the next sync.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickGoal(int initial) async {
    final value = await showDialog<int>(
      context: context,
      builder: (_) => _StepGoalDialog(initial: initial),
    );
    if (value != null && mounted) await _save('goalOverrideSteps', value);
  }

  @override
  Widget build(BuildContext context) {
    final settingsState = ref.watch(routineSettingsProvider);
    final settings = settingsState.value ?? {};
    final goalState = ref.watch(movementGoalProvider);
    final goal = goalState.value;
    final today = ref.watch(todayDateProvider);
    final overrideDate = DateTime.tryParse(
      settings['goalOverrideDate'] as String? ?? '',
    );
    final hasOverride =
        settings['goalOverrideSteps'] != null &&
        overrideDate != null &&
        DateUtils.isSameDay(overrideDate, today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DataStatus(
          value: settingsState,
          label: 'movement settings',
          onRetry: () => ref.invalidate(routineSettingsProvider),
        ),
        if (settingsState.hasValue) ...[
          SettingSwitch(
            title: 'Rest mode',
            subtitle: 'Keep tracking and pause movement goals',
            value: settings['restMode'] == true,
            enabled: !_saving,
            onChanged: (value) => _save('restMode', value),
          ),
          DataStatus(
            value: goalState,
            label: 'step goal',
            onRetry: () => ref.invalidate(movementGoalProvider),
          ),
          if (goal != null)
            Text(goal.reason, style: Theme.of(context).textTheme.bodySmall),
          if (goal?.steps != null)
            SettingRow(
              title: 'Today’s step goal',
              subtitle: hasOverride
                  ? 'Your chosen target for today'
                  : 'Adjusted to how you’ve recovered',
              value: '${Format.count(goal!.steps!)} steps',
              icon: Icons.directions_walk,
              enabled: !_saving,
              onTap: () => _pickGoal(goal.steps!),
            ),
          if (hasOverride && goal?.steps != null)
            TextButton(
              style: AppTheme.inlineAction,
              onPressed: _saving
                  ? null
                  : () => _save('goalOverrideSteps', null),
              child: const Text('Use suggested goal'),
            ),
        ],
      ],
    );
  }
}

/// Owns its controller until the dialog route has actually unmounted.
class _StepGoalDialog extends StatefulWidget {
  const _StepGoalDialog({required this.initial});
  final int initial;
  @override
  State<_StepGoalDialog> createState() => _StepGoalDialogState();
}

class _StepGoalDialogState extends State<_StepGoalDialog> {
  late final _controller = TextEditingController(text: '${widget.initial}');
  final _formKey = GlobalKey<FormState>();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Today’s step goal'),
    content: Form(
      key: _formKey,
      child: TextFormField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Steps',
          helperText: 'Choose 1,000 to 100,000 steps',
        ),
        validator: (text) {
          final steps = int.tryParse(text?.replaceAll(',', '') ?? '');
          return steps == null || steps < 1000 || steps > 100000
              ? 'Enter 1,000 to 100,000 steps'
              : null;
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (_formKey.currentState!.validate()) {
            Navigator.pop(
              context,
              int.parse(_controller.text.replaceAll(',', '')),
            );
          }
        },
        child: const Text('Save'),
      ),
    ],
  );
}
