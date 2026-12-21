import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/domain/services/sleep_debt_service.dart';
import 'package:ring_companion/features/sleep/sleep_debt_card.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/domain/models/journal_entry.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:drift/drift.dart' show Value;

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheduleState = ref.watch(sleepScheduleProvider);
    final schedule = scheduleState.value;
    final settings = ref.watch(routineSettingsProvider).value ?? {};
    final profile = ref.watch(userProfileProvider).value;
    final entries = ref.watch(journalEntriesProvider).value ?? [];
    final history = ref.watch(historyProvider(28)).value ?? [];
    final workFree = SleepScheduleService.workFreeMidpointDifference(history, {
      for (final e in entries.where((e) => e.kind == JournalKind.dayType))
        e.recordedDay: e.note,
    });
    String time(DateTime t) => Format.time(t);
    Future<void> save(String key, Object? value) async {
      await ref.read(appDatabaseProvider).patchDocument('routine-settings', {
        key: value,
      }, healthData: false);
    }

    Future<void> pick(String key, int initial) async {
      final selected = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
      );
      if (selected != null) {
        await save(key, selected.hour * 60 + selected.minute);
      }
    }

    Future<void> pickGoal() async {
      var goal = (profile?.sleepGoalMinutes ?? 480).clamp(300, 660);
      final selected = await showDialog<int>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Sleep goal'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(Format.duration(goal)),
                Slider(
                  value: goal.toDouble(),
                  min: 300,
                  max: 660,
                  divisions: 24,
                  label: Format.duration(goal),
                  semanticFormatterCallback: (v) => Format.duration(v.round()),
                  onChanged: (v) => setState(() => goal = v.round()),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, goal),
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      );
      if (selected == null || !context.mounted) return;
      final database = ref.read(appDatabaseProvider);
      final repository = ref.read(ringRepositoryProvider);
      final dataVersion = ref.read(dataVersionProvider.notifier);
      await database.savePreferences(
        PreferencesCompanion(sleepGoalMinutes: Value(selected)),
      );
      await repository.recomputeScores();
      dataVersion.state++;
    }

    return DetailScreen(
      title: 'Sleep plan',
      children: [
        DataStatus(
          value: scheduleState,
          label: 'sleep plan',
          onRetry: () => ref.invalidate(sleepScheduleProvider),
        ),
        if (scheduleState.hasValue) ...[
          const Text(
            'Set a wake time and a goal, and we’ll suggest when to go to bed.',
          ),
          const SizedBox(height: 8),
          Text(
            'Changes save as you make them.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          Text(
            schedule == null
                ? 'Loading your sleep plan'
                : '${schedule.hasPersonalPlan ? 'Next bedtime' : 'Suggested bedtime'}: ${time(schedule.bedtime)}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          if (schedule != null)
            Text(
              'Wind down around ${time(schedule.windDown)}.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              schedule?.learnedWake == true
                  ? 'Learned wake time · tap to set a target'
                  : 'Target wake time',
            ),
            subtitle: Text(
              Format.clockTime(
                settings['wakeMinutes'] as int? ?? schedule?.wakeMinutes ?? 420,
              ),
            ),
            trailing: const Icon(Icons.edit_outlined, size: 20),
            onTap: () => pick(
              'wakeMinutes',
              settings['wakeMinutes'] as int? ?? schedule?.wakeMinutes ?? 420,
            ),
          ),
          const Rule(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sleep goal'),
            subtitle: Text(Format.duration(profile?.sleepGoalMinutes ?? 480)),
            trailing: const Icon(Icons.edit_outlined, size: 20),
            onTap: profile == null ? null : pickGoal,
          ),
          const Rule(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Bedtime'),
            subtitle: Text(
              settings['bedtimeMinutes'] == null
                  ? 'Calculated from wake time and your sleep goal'
                  : Format.clockTime(settings['bedtimeMinutes'] as int),
            ),
            onTap: () => pick(
              'bedtimeMinutes',
              settings['bedtimeMinutes'] as int? ??
                  (schedule == null
                      ? 1380
                      : schedule.bedtime.hour * 60 + schedule.bedtime.minute),
            ),
            trailing: const Icon(Icons.edit_outlined, size: 20),
          ),
          if (settings['bedtimeMinutes'] != null)
            TextButton(
              style: AppTheme.inlineAction,
              onPressed: () => save('bedtimeMinutes', null),
              child: const Text('Use calculated bedtime'),
            ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            itemHeight: null,
            style: Theme.of(context).textTheme.bodyLarge,
            initialValue: settings['scheduleType'] as String? ?? 'regular',
            decoration: const InputDecoration(labelText: 'Schedule'),
            items: const [
              DropdownMenuItem(
                value: 'regular',
                child: Text('Regular schedule'),
              ),
              DropdownMenuItem(value: 'shift', child: Text('Shift work')),
              DropdownMenuItem(
                value: 'flexible',
                child: Text('Flexible schedule'),
              ),
            ],
            onChanged: (v) => save('scheduleType', v),
          ),
          const SizedBox(height: 16),
          DisclosureRow(
            storageKey: 'sleep-patterns',
            title: 'Your sleep patterns',
            subtitle: schedule?.recordedDays == 0
                ? 'Builds as sleep is recorded'
                : '${schedule?.recordedDays ?? 0} of the past 7 days recorded',
            children: [
              Text(
                workFree == null
                    ? 'Log work and free days in Habits to compare them. It takes 3 nights of each.'
                    : 'On free days, the middle of your sleep is ${workFree.abs().round()} min ${workFree >= 0 ? 'later' : 'earlier'} than on workdays.',
              ),
              if (schedule != null) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sleep debt'),
                  subtitle: Text(
                    schedule.debt.isReady
                        ? '${Format.duration(schedule.debt.minutes)} over the past ${SleepDebtService.windowDays} nights'
                        : SleepDebtBadge.learning(schedule.debt),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.sleepDebt),
                ),
                const SizedBox(height: 12),
                Text(
                  'Bedtime spread: ${schedule.bedtimeSpread == null ? 'Learning' : '${schedule.bedtimeSpread!.round()} min'}',
                ),
                Text(
                  'Wake-time spread: ${schedule.wakeSpread == null ? 'Learning' : '${schedule.wakeSpread!.round()} min'}',
                ),
                Text(
                  'Midpoint spread: ${schedule.midpointSpread == null ? 'Learning' : '${schedule.midpointSpread!.round()} min'}',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Spread is how much your times vary from night to night.',
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
