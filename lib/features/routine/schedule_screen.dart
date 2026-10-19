import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';

final localDocumentsProvider = StreamProvider(
  (ref) => ref.watch(appDatabaseProvider).watchDocuments(),
);
final routineSettingsProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  ref.watch(localDocumentsProvider);
  return await ref.watch(appDatabaseProvider).document('routine-settings') ??
      {};
});
final sleepScheduleProvider = FutureProvider<SleepSchedule>((ref) async {
  final history = await ref.watch(historyProvider(14).future);
  final profile = await ref.watch(userProfileProvider.future);
  final settings = await ref.watch(routineSettingsProvider.future);
  return const SleepScheduleService().analyze(
    history,
    now: DateTime.now(),
    goalMinutes: profile.sleepGoalMinutes,
    wakeMinutes: settings['wakeMinutes'] as int? ?? 420,
    bedtimeOverride: settings['bedtimeMinutes'] as int?,
  );
});

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(sleepScheduleProvider).value;
    final settings = ref.watch(routineSettingsProvider).value ?? {};
    final profile = ref.watch(userProfileProvider).value;
    String time(DateTime t) => TimeOfDay.fromDateTime(t).format(context);
    Future<void> save(String key, Object? value) async {
      await ref.read(appDatabaseProvider).putDocument('routine-settings', {
        ...settings,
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
            title: const Text('Target wake time'),
            subtitle: Text(
              TimeOfDay(
                hour: (settings['wakeMinutes'] as int? ?? 420) ~/ 60,
                minute: (settings['wakeMinutes'] as int? ?? 420) % 60,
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
          if (schedule != null) ...[
            Text(
              'Recorded sleep-goal shortfall: ${schedule.shortfallMinutes ~/ 60}h ${schedule.shortfallMinutes % 60}m',
            ),
            Text(
              '${schedule.recordedDays} of the past 7 days recorded · goal ${profile?.sleepGoalMinutes ?? 480} min',
            ),
            const Text(
              'Missing days stay unknown. Confirmed naps count once; extra sleep does not automatically erase prior shortfall. This compares with your chosen goal, not measured sleep need.',
            ),
            const SizedBox(height: 20),
            Text(
              'Bedtime spread: ${schedule.bedtimeSpread?.round().toString() ?? 'Learning'} min',
            ),
            Text(
              'Wake-time spread: ${schedule.wakeSpread?.round().toString() ?? 'Learning'} min',
            ),
            Text(
              'Midpoint spread: ${schedule.midpointSpread?.round().toString() ?? 'Learning'} min',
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
