import 'package:ring_companion/domain/models/journal_entry.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(sleepScheduleProvider).value;
    final settings = ref.watch(routineSettingsProvider).value ?? {};
    final profile = ref.watch(userProfileProvider).value;
    final entries = ref.watch(journalEntriesProvider).value ?? [];
    final history = ref.watch(historyProvider(28)).value ?? [];
    final workFree = SleepScheduleService.workFreeMidpointDifference(history, {
      for (final e in entries.where((e) => e.kind == JournalKind.dayType))
        e.recordedDay: e.note,
    });
    String time(DateTime t) => TimeOfDay.fromDateTime(t).format(context);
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

    return Scaffold(
      appBar: AppBar(title: const Text('Sleep routine')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            schedule == null
                ? 'Learning your routine'
                : 'Next bedtime: ${time(schedule.bedtime)}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          if (schedule != null)
            Text(
              'Wind down around ${time(schedule.windDown)}. A 30-minute window either side is a planning guide, not a measured body clock.',
            ),
          ListTile(
            title: Text(
              schedule?.learnedWake == true
                  ? 'Learned wake time · tap to set a target'
                  : 'Target wake time',
            ),
            subtitle: Text(
              TimeOfDay(
                hour:
                    (settings['wakeMinutes'] as int? ??
                        schedule?.wakeMinutes ??
                        420) ~/
                    60,
                minute:
                    (settings['wakeMinutes'] as int? ??
                        schedule?.wakeMinutes ??
                        420) %
                    60,
              ).format(context),
            ),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () =>
                pick('wakeMinutes', settings['wakeMinutes'] as int? ?? 420),
          ),
          ListTile(
            title: const Text('Bedtime override'),
            subtitle: Text(
              settings['bedtimeMinutes'] == null
                  ? 'Calculated from wake time and your sleep goal'
                  : TimeOfDay(
                      hour: (settings['bedtimeMinutes'] as int) ~/ 60,
                      minute: (settings['bedtimeMinutes'] as int) % 60,
                    ).format(context),
            ),
            onTap: () => pick(
              'bedtimeMinutes',
              settings['bedtimeMinutes'] as int? ?? 1380,
            ),
          ),
          if (settings['bedtimeMinutes'] != null)
            TextButton(
              onPressed: () => save('bedtimeMinutes', null),
              child: const Text('Use calculated bedtime'),
            ),
          DropdownButtonFormField<String>(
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
          const Divider(height: 32),
          Text(
            workFree == null
                ? 'Work/free-day comparison needs at least 3 recorded sleeps in each group. Log day types in Habits.'
                : 'Free-day sleep midpoint is ${workFree.abs().round()} min ${workFree >= 0 ? 'later' : 'earlier'} than workdays. This describes your schedule, not a measured chronotype.',
          ),
          if (schedule != null) ...[
            Text(
              schedule.recordedDays == 0
                  ? 'Sleep-goal shortfall: unavailable'
                  : 'Recorded sleep-goal shortfall: ${schedule.shortfallMinutes ~/ 60}h ${schedule.shortfallMinutes % 60}m',
            ),
            Text(
              '${schedule.recordedDays} of the past 7 days recorded · goal ${profile?.sleepGoalMinutes ?? 480} min',
            ),
            const Text(
              'Missing days stay unknown. Confirmed naps count once; extra sleep does not automatically erase prior shortfall. This compares with your chosen goal, not measured sleep need.',
            ),
            const SizedBox(height: 20),
            Text(
              'Bedtime spread: ${schedule.bedtimeSpread == null ? 'Learning' : '${schedule.bedtimeSpread!.round()} min'}',
            ),
            Text(
              'Wake-time spread: ${schedule.wakeSpread == null ? 'Learning' : '${schedule.wakeSpread!.round()} min'}',
            ),
            Text(
              'Midpoint spread: ${schedule.midpointSpread == null ? 'Learning' : '${schedule.midpointSpread!.round()} min'}',
            ),
            const Text(
              'Spread uses recorded sleep times around the 24-hour clock. Shift and daytime sleep are supported without a nighttime penalty.',
            ),
          ],
        ],
      ),
    );
  }
}
