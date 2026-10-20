import 'package:ring_companion/features/routine/movement_controls.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/domain/models/journal_entry.dart';
import 'package:ring_companion/domain/services/caffeine_service.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(journalEntriesProvider).value ?? [];
    final settings = ref.watch(routineSettingsProvider).value ?? {};
    final schedule = ref.watch(sleepScheduleProvider).value;
    final now = ref.watch(minuteClockProvider).value ?? DateTime.now();
    final halfLife = (settings['caffeineHalfLife'] as num?)?.toDouble() ?? 5;
    final lead = (settings['caffeineLeadHours'] as num?)?.toDouble() ?? 9;
    final estimate = const CaffeineService().estimate(
      entries,
      now,
      halfLifeHours: halfLife,
    );
    Future<void> saveSetting(String key, Object? value) => ref
        .read(appDatabaseProvider)
        .patchDocument('routine-settings', {key: value}, healthData: false);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Habits'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Journal'),
              Tab(text: 'Caffeine'),
              Tab(text: 'Breathe'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const MovementControls(),
                TextButton(
                  onPressed: () => context.push('/experiments'),
                  child: const Text('Personal experiments'),
                ),
                FilledButton.icon(
                  onPressed: () => editJournalEntry(context, ref),
                  icon: const Icon(Icons.add),
                  label: const Text('Log an event'),
                ),
                const SizedBox(height: 12),
                if (entries.isEmpty)
                  const Text(
                    'Record caffeine, meals, period starts, energy, how rested you feel, or work/free days. Day tags already recorded in Trends remain unchanged.',
                  ),
                for (final entry in entries.take(150))
                  ListTile(
                    title: Text(
                      '${entry.kind.name}${entry.amount == null ? '' : ' · ${entry.amount!.round()}${entry.kind == JournalKind.caffeine ? ' mg' : ''}'}',
                    ),
                    subtitle: Text(
                      '${entry.at.toLocal()}${entry.note.isEmpty ? '' : '\n${entry.note}'}',
                    ),
                    onTap: () =>
                        editJournalEntry(context, ref, existing: entry),
                    trailing: IconButton(
                      tooltip: 'Delete entry',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () =>
                          ref.read(journalRepositoryProvider).delete(entry.id),
                    ),
                  ),
              ],
            ),
            ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  entries.any((e) => e.kind == JournalKind.caffeine)
                      ? 'About ${estimate.milligrams.round()} mg remaining'
                      : 'No caffeine logged',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  'Model range: ${estimate.low.round()}–${estimate.high.round()} mg',
                ),
                const Text(
                  'Estimated from your logs. The ring does not measure caffeine or your metabolism. The range reflects different half-life assumptions, not a personal confidence interval.',
                ),
                if (schedule != null) ...[
                  const SizedBox(height: 18),
                  Text(
                    'At bedtime: about ${const CaffeineService().estimate(entries, schedule.bedtime, halfLifeHours: halfLife).milligrams.round()} mg',
                  ),
                  Text(
                    'Planning cutoff: ${TimeOfDay.fromDateTime(const CaffeineService().cutoff(schedule.bedtime, leadHours: lead)).format(context)}',
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final preset in [
                      ('Coffee', 100.0),
                      ('Tea', 40.0),
                      ('Decaf', 5.0),
                    ])
                      ActionChip(
                        label: Text('${preset.$1} · ${preset.$2.round()} mg'),
                        onPressed: () =>
                            editJournalEntry(context, ref, presetMg: preset.$2),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Assumed half-life: ${halfLife.toStringAsFixed(1)} hours'),
                Slider(
                  value: halfLife,
                  min: 1.5,
                  max: 9.5,
                  divisions: 16,
                  onChanged: (v) => saveSetting('caffeineHalfLife', v),
                ),
                Text(
                  'Cutoff lead before bed: ${lead.toStringAsFixed(1)} hours',
                ),
                Slider(
                  value: lead,
                  min: 4,
                  max: 12,
                  divisions: 16,
                  onChanged: (v) => saveSetting('caffeineLeadHours', v),
                ),
                SwitchListTile(
                  title: const Text('Caffeine cutoff reminder'),
                  value: settings['caffeineReminder'] == true,
                  onChanged: (v) async {
                    if (v &&
                        !await ref
                            .read(notificationServiceProvider)
                            .requestPermission()) {
                      return;
                    }
                    await saveSetting('caffeineReminder', v);
                  },
                ),
                const Text(
                  'A cutoff is an editable planning choice, not a guarantee of unaffected sleep. Scheduled reminders are refreshed when the app runs.',
                ),
              ],
            ),
            const _BreathingSession(),
          ],
        ),
      ),
    );
  }
}

Future<void> editJournalEntry(
  BuildContext context,
  WidgetRef ref, {
  JournalEntry? existing,
  double? presetMg,
}) async {
  var kind = existing?.kind ?? JournalKind.caffeine;
  var at = existing?.at.toLocal() ?? DateTime.now();
  final amount = TextEditingController(
    text: (existing?.amount ?? presetMg ?? 100).round().toString(),
  );
  final note = TextEditingController(text: existing?.note ?? '');
  var dayType = ['work', 'free', 'shift'].contains(existing?.note)
      ? existing!.note
      : 'work';
  String? error;
  try {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(existing == null ? 'Log event' : 'Edit event'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<JournalKind>(
                  initialValue: kind,
                  isExpanded: true,
                  items: [
                    for (final k in JournalKind.values.where(
                      (k) =>
                          k != JournalKind.breathing ||
                          existing?.kind == JournalKind.breathing,
                    ))
                      DropdownMenuItem(value: k, child: Text(k.name)),
                  ],
                  onChanged: existing?.kind == JournalKind.breathing
                      ? null
                      : (v) => setState(() {
                          kind = v!;
                          if (kind == JournalKind.energy ||
                              kind == JournalKind.rested) {
                            amount.text = '3';
                          }
                        }),
                ),
                if ([
                  JournalKind.caffeine,
                  JournalKind.energy,
                  JournalKind.rested,
                ].contains(kind))
                  TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: kind == JournalKind.caffeine
                          ? 'Caffeine (mg)'
                          : 'Rating (1–5)',
                    ),
                  ),
                if (kind == JournalKind.dayType)
                  DropdownButtonFormField<String>(
                    initialValue: dayType,
                    items: const [
                      DropdownMenuItem(value: 'work', child: Text('Workday')),
                      DropdownMenuItem(value: 'free', child: Text('Free day')),
                      DropdownMenuItem(
                        value: 'shift',
                        child: Text('Shift day'),
                      ),
                    ],
                    onChanged: (v) => setState(() => dayType = v!),
                  )
                else
                  TextField(
                    controller: note,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                    ),
                  ),
                TextButton(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: at,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 365),
                      ),
                      lastDate: DateTime.now(),
                    );
                    if (date == null || !context.mounted) return;
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(at),
                    );
                    if (time != null) {
                      setState(
                        () => at = DateTime(
                          date.year,
                          date.month,
                          date.day,
                          time.hour,
                          time.minute,
                        ),
                      );
                    }
                  },
                  child: Text(at.toString().substring(0, 16)),
                ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  final needsAmount = [
                    JournalKind.caffeine,
                    JournalKind.energy,
                    JournalKind.rested,
                  ].contains(kind);
                  final parsed = needsAmount
                      ? double.tryParse(amount.text)
                      : existing?.amount;
                  if (needsAmount && parsed == null) {
                    throw ArgumentError('Enter an amount.');
                  }
                  if (at.isAfter(DateTime.now())) {
                    throw ArgumentError(
                      'Choose a time that has already happened.',
                    );
                  }
                  await ref
                      .read(journalRepositoryProvider)
                      .save(
                        JournalEntry(
                          id:
                              existing?.id ??
                              DateTime.now().microsecondsSinceEpoch.toString(),
                          kind: kind,
                          at: at,
                          amount: parsed,
                          note: kind == JournalKind.dayType
                              ? dayType
                              : note.text.trim(),
                          utcOffsetMinutes: at.timeZoneOffset.inMinutes,
                        ),
                      );
                  if (context.mounted) Navigator.pop(context);
                } on ArgumentError catch (e) {
                  setState(() => error = e.message.toString());
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  } finally {
    amount.dispose();
    note.dispose();
  }
}

class _BreathingSession extends ConsumerStatefulWidget {
  const _BreathingSession();
  @override
  ConsumerState<_BreathingSession> createState() => _BreathingSessionState();
}

class _BreathingSessionState extends ConsumerState<_BreathingSession> {
  Timer? _timer;
  int _seconds = 0;
  bool _completed = false;
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      _seconds = 0;
      _completed = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _seconds++);
      if (_seconds >= 120) {
        timer.cancel();
        _timer = null;
        final at = DateTime.now();
        await ref
            .read(journalRepositoryProvider)
            .save(
              JournalEntry(
                id: at.microsecondsSinceEpoch.toString(),
                kind: JournalKind.breathing,
                at: at,
                amount: 120,
                utcOffsetMinutes: at.timeZoneOffset.inMinutes,
              ),
            );
        if (mounted) setState(() => _completed = true);
      }
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Text(
        _timer == null
            ? (_completed ? 'Session recorded' : 'Take two quiet minutes')
            : (_seconds % 10 < 4 ? 'Breathe in gently' : 'Breathe out gently'),
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 24),
      Text(
        '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}',
        style: Theme.of(context).textTheme.displayMedium,
      ),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: () {
          if (_timer != null) {
            _timer!.cancel();
            setState(() => _timer = null);
          } else {
            _start();
          }
        },
        child: Text(_timer == null ? 'Start' : 'Stop'),
      ),
      const SizedBox(height: 16),
      const Text(
        'Follow the pace only if comfortable, or breathe normally. This timer does not measure breathing rate, prove physiological recovery, or change your readiness score.',
      ),
    ],
  );
}
