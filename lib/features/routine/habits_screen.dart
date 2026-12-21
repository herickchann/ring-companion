import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/domain/models/journal_entry.dart';
import 'package:ring_companion/domain/services/caffeine_service.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesState = ref.watch(journalEntriesProvider);
    final entries = entriesState.value ?? [];
    final settingsState = ref.watch(routineSettingsProvider);
    final settings = settingsState.value ?? {};
    final schedule = ref.watch(sleepScheduleProvider).value;
    final now = ref.watch(minuteClockProvider).value ?? DateTime.now();
    final halfLife = (settings['caffeineHalfLife'] as num?)?.toDouble() ?? 5;
    final lead = (settings['caffeineLeadHours'] as num?)?.toDouble() ?? 9;
    final estimate = const CaffeineService().estimate(
      entries,
      now,
      halfLifeHours: halfLife,
    );
    Future<void> saveSetting(String key, Object? value) async {
      try {
        await ref.read(appDatabaseProvider).patchDocument('routine-settings', {
          key: value,
        }, healthData: false);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not save this setting. Try again.'),
            ),
          );
        }
      }
    }

    Future<void> deleteEntry(JournalEntry entry) async {
      final repository = ref.read(journalRepositoryProvider);
      try {
        await repository.delete(entry.id);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Journal entry deleted'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () async {
                try {
                  await repository.save(entry);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Could not restore the entry. Try again.',
                        ),
                      ),
                    );
                  }
                }
              },
            ),
          ),
        );
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not delete the entry. Try again.'),
            ),
          );
        }
      }
    }

    return DefaultTabController(
      length: 3,
      initialIndex: initialTab.clamp(0, 2),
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
              padding: AppTheme.contentPadding,
              children: [
                DataStatus(
                  value: entriesState,
                  label: 'journal',
                  onRetry: () => ref.invalidate(journalEntriesProvider),
                ),
                if (entriesState.hasValue) ...[
                  FilledButton.icon(
                    onPressed: () => editJournalEntry(context, ref),
                    icon: const Icon(Icons.add),
                    label: const Text('Log an event'),
                  ),
                  const SizedBox(height: 16),
                  if (entries.isEmpty)
                    const Text(
                      'Log things like caffeine, meals, energy or days off.',
                    ),
                  for (final entry in entries.take(150))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_entryTitle(entry)),
                      subtitle: Text(
                        '${Format.dateTime(entry.at.toLocal())}'
                        '${entry.note.isEmpty || entry.kind == JournalKind.dayType ? '' : '\n${entry.note}'}',
                      ),
                      onTap: () =>
                          editJournalEntry(context, ref, existing: entry),
                      trailing: IconButton(
                        tooltip: 'Delete entry',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => deleteEntry(entry),
                      ),
                    ),
                ],
              ],
            ),
            ListView(
              padding: AppTheme.contentPadding,
              children: [
                DataStatus(
                  value: entriesState,
                  label: 'caffeine logs',
                  onRetry: () => ref.invalidate(journalEntriesProvider),
                ),
                DataStatus(
                  value: settingsState,
                  label: 'caffeine settings',
                  onRetry: () => ref.invalidate(routineSettingsProvider),
                ),
                if (entriesState.hasValue && settingsState.hasValue) ...[
                  Text(
                    entries.any((e) => e.kind == JournalKind.caffeine)
                        ? 'About ${estimate.milligrams.round()} mg remaining'
                        : 'No caffeine logged',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Likely range: ${estimate.low.round()}–${estimate.high.round()} mg',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'An estimate from what you logged. Your ring can’t measure caffeine, and everyone clears it at a different speed.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (schedule != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      'At bedtime: about ${const CaffeineService().estimate(entries, schedule.bedtime, halfLifeHours: halfLife).milligrams.round()} mg',
                    ),
                    Text(
                      'Last coffee by: ${Format.time(const CaffeineService().cutoff(schedule.bedtime, leadHours: lead))}',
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
                          onPressed: () => editJournalEntry(
                            context,
                            ref,
                            presetMg: preset.$2,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _CaffeineSlider(
                    title: 'Caffeine half-life',
                    value: halfLife,
                    min: 1.5,
                    max: 9.5,
                    divisions: 16,
                    onSave: (value) => saveSetting('caffeineHalfLife', value),
                  ),
                  _CaffeineSlider(
                    title: 'Stop before bed',
                    value: lead,
                    min: 4,
                    max: 12,
                    divisions: 16,
                    onSave: (value) => saveSetting('caffeineLeadHours', value),
                  ),
                  SettingSwitch(
                    title: 'Caffeine cutoff reminder',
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
                ],
                const SizedBox(height: 8),
                Text(
                  'A guide, not a guarantee. You can change it any time.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const _BreathingSession(),
          ],
        ),
      ),
    );
  }

  static String _entryTitle(JournalEntry entry) {
    final amount = entry.amount;
    final detail = switch (entry.kind) {
      JournalKind.caffeine when amount != null => '${Format.count(amount)} mg',
      JournalKind.energy ||
      JournalKind.rested when amount != null => '${amount.round()}/5',
      JournalKind.breathing when amount != null => Format.duration(
        (amount / 60).round(),
      ),
      JournalKind.dayType => switch (entry.note) {
        'work' => 'Workday',
        'free' => 'Free day',
        'shift' => 'Shift day',
        _ => '',
      },
      _ => '',
    };
    return '${entry.kind.label}${detail.isEmpty ? '' : ' · $detail'}';
  }
}

Future<void> editJournalEntry(
  BuildContext context,
  WidgetRef ref, {
  JournalEntry? existing,
  double? presetMg,
}) => showDialog<void>(
  context: context,
  builder: (_) => _JournalEntryDialog(existing: existing, presetMg: presetMg),
);

class _JournalEntryDialog extends ConsumerStatefulWidget {
  const _JournalEntryDialog({this.existing, this.presetMg});
  final JournalEntry? existing;
  final double? presetMg;
  @override
  ConsumerState<_JournalEntryDialog> createState() =>
      _JournalEntryDialogState();
}

class _JournalEntryDialogState extends ConsumerState<_JournalEntryDialog> {
  late JournalKind kind = widget.existing?.kind ?? JournalKind.caffeine;
  late DateTime at = widget.existing?.at.toLocal() ?? DateTime.now();
  late final amount = TextEditingController(
    text: (widget.existing?.amount ?? widget.presetMg ?? 100)
        .round()
        .toString(),
  );
  late final note = TextEditingController(text: widget.existing?.note ?? '');
  late String dayType =
      ['work', 'free', 'shift'].contains(widget.existing?.note)
      ? widget.existing!.note
      : 'work';
  String? error;
  bool saving = false;

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return AlertDialog(
      title: Text(existing == null ? 'Log event' : 'Edit event'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<JournalKind>(
              isExpanded: true,
              itemHeight: null,
              initialValue: kind,
              items: [
                for (final k in JournalKind.values.where(
                  (k) =>
                      k != JournalKind.breathing ||
                      existing?.kind == JournalKind.breathing,
                ))
                  DropdownMenuItem(value: k, child: Text(k.label)),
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
                isExpanded: true,
                itemHeight: null,
                initialValue: dayType,
                items: const [
                  DropdownMenuItem(value: 'work', child: Text('Workday')),
                  DropdownMenuItem(value: 'free', child: Text('Free day')),
                  DropdownMenuItem(value: 'shift', child: Text('Shift day')),
                ],
                onChanged: (v) => setState(() => dayType = v!),
              )
            else
              TextField(
                controller: note,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
            TextButton(
              onPressed: () async {
                final today = DateTime.now();
                final first = DateTime(
                  today.year,
                  today.month,
                  today.day - 365,
                );
                final date = await showDatePicker(
                  context: context,
                  initialDate: at.isBefore(first)
                      ? first
                      : at.isAfter(today)
                      ? today
                      : at,
                  firstDate: first,
                  lastDate: today,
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
              child: Text(Format.dateTime(at)),
            ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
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
          onPressed: saving
              ? null
              : () async {
                  setState(() {
                    saving = true;
                    error = null;
                  });
                  try {
                    final needsAmount = [
                      JournalKind.caffeine,
                      JournalKind.energy,
                      JournalKind.rested,
                    ].contains(kind);
                    final parsed = needsAmount
                        ? double.tryParse(amount.text)
                        : kind == JournalKind.breathing
                        ? existing?.amount
                        : null;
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
                                DateTime.now().microsecondsSinceEpoch
                                    .toString(),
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
                    if (context.mounted) {
                      setState(() => error = e.message.toString());
                    }
                  } catch (_) {
                    if (context.mounted) {
                      setState(
                        () => error = 'Could not save this entry. Try again.',
                      );
                    }
                  } finally {
                    if (context.mounted) setState(() => saving = false);
                  }
                },
          child: Text(saving ? 'Saving…' : 'Save'),
        ),
      ],
    );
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
        try {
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
        } catch (_) {
          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Session finished, but the journal entry could not be saved.',
                ),
              ),
            );
          }
        }
      }
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: AppTheme.contentPadding,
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
      Text(
        'Follow along if it feels comfortable. This won’t change your readiness score.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
}

/// Keeps a slider responsive while writing its setting once per gesture.
class _CaffeineSlider extends StatefulWidget {
  const _CaffeineSlider({
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onSave,
  });
  final String title;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final Future<void> Function(double) onSave;

  @override
  State<_CaffeineSlider> createState() => _CaffeineSliderState();
}

class _CaffeineSliderState extends State<_CaffeineSlider> {
  double? _draft;
  bool _saving = false;
  @override
  Widget build(BuildContext context) {
    final value = (_draft ?? widget.value).clamp(widget.min, widget.max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${widget.title}: ${value.toStringAsFixed(1)} hours'),
        Slider(
          value: value,
          min: widget.min,
          max: widget.max,
          divisions: widget.divisions,
          label: '${value.toStringAsFixed(1)} hours',
          semanticFormatterCallback: (value) =>
              '${value.toStringAsFixed(1)} hours',
          onChanged: _saving ? null : (value) => setState(() => _draft = value),
          onChangeEnd: (value) async {
            setState(() => _saving = true);
            try {
              await widget.onSave(value);
            } finally {
              if (mounted) {
                setState(() {
                  _draft = null;
                  _saving = false;
                });
              }
            }
          },
        ),
      ],
    );
  }
}
