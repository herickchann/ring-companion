import 'dart:async';

import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/data/repositories/ring_repository.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/services/gesture_recognizer.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Train and match ring gestures from raw accelerometer data.
///
/// Mirrors the reference webapp's gesture trainer: record a motion window,
/// save its axis profile, then match live motion against saved templates.
class GesturesScreen extends ConsumerStatefulWidget {
  const GesturesScreen({super.key});

  @override
  ConsumerState<GesturesScreen> createState() => _GesturesScreenState();
}

class _GesturesScreenState extends ConsumerState<GesturesScreen> {
  final _recognizer = GestureRecognizer();
  final _nameController = TextEditingController();
  final _actionController = TextEditingController();
  final List<AccelerometerSample> _recording = [];

  bool _recordingActive = false;
  GestureMatch? _lastMatch;
  StreamSubscription<AccelerometerSample>? _accelSubscription;

  @override
  void dispose() {
    _accelSubscription?.cancel();
    _nameController.dispose();
    _actionController.dispose();
    final repository = ref.read(ringRepositoryProvider);
    unawaited(repository.stopRawSensor());
    super.dispose();
  }

  Future<void> _toggleRecording(RingRepository repository) async {
    if (_recordingActive) {
      setState(() {
        _recordingActive = false;
        _recording.clear();
      });
      return;
    }

    if (!repository.currentStatus.rawSensorActive) {
      await repository.startRawSensor();
    }

    setState(() {
      _recordingActive = true;
      _recording.clear();
      _lastMatch = null;
    });
  }

  Future<void> _saveGesture() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _recording.length < 20) return;

    final templates = await ref.read(gestureTemplatesProvider.future);
    final template = GestureTemplate.fromSamples(
      name,
      _recording,
      action: _actionController.text.trim(),
    );
    await ref.read(appDatabaseProvider).saveGestureTemplates([
      ...templates.where((g) => g.name != name),
      template,
    ]);
    ref.invalidate(gestureTemplatesProvider);
    if (!mounted) return;
    setState(() {
      _recordingActive = false;
      _recording.clear();
      _nameController.clear();
      _actionController.clear();
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Saved gesture "$name"')));
  }

  Future<void> _deleteGesture(String name) async {
    final templates = await ref.read(gestureTemplatesProvider.future);
    await ref
        .read(appDatabaseProvider)
        .saveGestureTemplates(templates.where((g) => g.name != name).toList());
    ref.invalidate(gestureTemplatesProvider);
  }

  void _listenForMatches(List<GestureTemplate> templates) {
    _accelSubscription ??= ref
        .read(ringRepositoryProvider)
        .accelerometer
        .listen((sample) {
          if (_recordingActive) {
            setState(() => _recording.add(sample));
            return;
          }
          final match = _recognizer.add(sample, templates);
          if (match != null) {
            setState(() => _lastMatch = match);
            final action = match.template.action.toLowerCase();
            if (action.contains('sync')) {
              unawaited(
                ref.read(ringRepositoryProvider).syncNow(backfillDays: 0),
              );
            }
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final repository = ref.watch(ringRepositoryProvider);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final templatesAsync = ref.watch(gestureTemplatesProvider);

    return templatesAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Gestures')),
        body: Center(child: Text('Could not load gestures: $error')),
      ),
      data: (templates) {
        if (status.isConnected && status.rawSensorActive) {
          _listenForMatches(templates);
        }

        return AppScreen(
          title: 'Gesture trainer',
          slivers: [
            ScreenContent(
              children: [
                if (!status.isConnected)
                  EmptyState(
                    icon: status.isSearching
                        ? Icons.bluetooth_searching
                        : Icons.bluetooth_disabled,
                    title: status.isSearching
                        ? 'Looking for your ring'
                        : 'Ring not connected',
                    message: status.isSearching
                        ? 'Keep it nearby — it connects on its own.'
                        : 'Gesture training needs an active connection.',
                    action: status.isSearching
                        ? null
                        : FilledButton(
                            onPressed: repository.reconnect,
                            child: const Text('Connect'),
                          ),
                  )
                else ...[
                  const SectionHeader(
                    'Record a gesture',
                    rule: false,
                    subtitle:
                        'Wear the ring snugly, enable raw motion, then '
                        'record a deliberate flick or twist. The app stores '
                        'the axis profile and matches it live.',
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Gesture name',
                                hintText: 'Double tap',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _actionController,
                        decoration: const InputDecoration(
                          labelText: 'Action label (optional)',
                          hintText: 'Sync ring',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Switch(
                            value: status.rawSensorActive,
                            onChanged: (value) => value
                                ? repository.startRawSensor()
                                : repository.stopRawSensor(),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              status.rawSensorActive
                                  ? 'Raw accelerometer on'
                                  : 'Enable raw accelerometer',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          FilledButton.tonal(
                            onPressed: status.rawSensorActive
                                ? () => _toggleRecording(repository)
                                : null,
                            child: Text(
                              _recordingActive ? 'Stop recording' : 'Record',
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            onPressed: _recording.length >= 20
                                ? _saveGesture
                                : null,
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                      if (_recordingActive || _recording.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          '${_recording.length} frames captured',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                  if (_lastMatch != null) ...[
                    const Gap(24),
                    Notice(
                      message:
                          'Matched "${_lastMatch!.template.name}" '
                          '(${(100 * _lastMatch!.confidence).round()}%)',
                      accent: colors.deep,
                      icon: Icons.gesture,
                    ),
                  ],
                  const Gap.section(),
                  const SectionHeader('Saved gestures'),
                  if (templates.isEmpty)
                    const EmptyState(
                      icon: Icons.gesture_outlined,
                      title: 'No gestures yet',
                      message: 'Record your first motion above.',
                    )
                  else
                    for (var i = 0; i < templates.length; i++) ...[
                      if (i > 0) const Rule(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    templates[i].name,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  if (templates[i].action.isNotEmpty)
                                    Text(
                                      templates[i].action,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  _deleteGesture(templates[i].name),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    ],
                ],
              ],
            ),
          ],
        );
      },
    );
  }
}
