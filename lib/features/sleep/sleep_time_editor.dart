import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/domain/models/sleep.dart';

class SleepTimeEditor extends StatefulWidget {
  const SleepTimeEditor({super.key, required this.session});

  final SleepSession session;

  @override
  State<SleepTimeEditor> createState() => _SleepTimeEditorState();
}

class _SleepTimeEditorState extends State<SleepTimeEditor> {
  late DateTime _start = widget.session.bedtime;
  late DateTime _end = widget.session.wakeTime;

  String? get _error {
    final duration = _end.difference(_start);
    if (duration < const Duration(minutes: 1)) {
      return 'Wake-up time must be after sleep time. Check the dates for overnight sleep.';
    }
    if (duration > const Duration(hours: 24)) {
      return 'Sleep must be 24 hours or less. Check the dates.';
    }
    if (_start
            .difference(widget.session.clockTime(widget.session.recordStart))
            .abs() >
        const Duration(hours: 24)) {
      return 'Keep the sleep time within one day of the recorded time.';
    }
    return null;
  }

  void _update(bool start, DateTime value) {
    setState(() {
      if (start) {
        _start = value;
      } else {
        _end = value;
      }
    });
  }

  Future<void> _pickTime(bool start) async {
    final initial = start ? _start : _end;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      helpText: start ? 'Sleep time' : 'Wake-up time',
    );
    if (time == null || !mounted) return;
    _update(
      start,
      DateTime(
        initial.year,
        initial.month,
        initial.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _pickDate(bool start) async {
    final initial = start ? _start : _end;
    final recorded = widget.session.clockTime(widget.session.recordStart);
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(recorded.year, recorded.month, recorded.day - 1),
      lastDate: DateTime(recorded.year, recorded.month, recorded.day + 2),
      helpText: start ? 'Sleep date' : 'Wake-up date',
    );
    if (date == null || !mounted) return;
    _update(
      start,
      DateTime(date.year, date.month, date.day, initial.hour, initial.minute),
    );
  }

  Widget _timeField(String label, DateTime value, {required bool start}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pickTime(start),
              icon: const Icon(Icons.schedule, size: 18),
              label: Text(Format.time(value)),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickDate(start),
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text('${Format.weekday(value)} ${Format.dayMonth(value)}'),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = _error;
    final preview = error == null
        ? widget.session.withBounds(
            widget.session.momentOf(_start),
            widget.session.momentOf(_end),
          )
        : null;
    final changed =
        _start != widget.session.bedtime || _end != widget.session.wakeTime;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.gutter,
          8,
          AppTheme.gutter,
          24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Edit sleep times',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Cancel',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              'Choose the time or date you want to change.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            _timeField('Sleep time', _start, start: true),
            const SizedBox(height: 20),
            _timeField('Wake-up time', _end, start: false),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 12),
            Text('Total sleep', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Semantics(
              liveRegion: true,
              child: Text(
                preview == null ? '—' : Format.duration(preview.asleepMinutes),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: context.colors.sleep,
                ),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text(
                error,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ] else ...[
              if (preview!.awakeMinutes > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Excludes ${Format.duration(preview.awakeMinutes)} awake recorded by your ring.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
              if (preview.manualSleepMinutes > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Includes ${Format.duration(preview.manualSleepMinutes)} of manually logged sleep without stage estimates.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: preview == null || !changed
                    ? null
                    : () => Navigator.pop(context, preview),
                child: const Text('Save changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
