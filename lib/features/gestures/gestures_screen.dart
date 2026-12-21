import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/health_loading.dart';
import 'dart:async';

import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/data/repositories/ring_repository.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/services/gesture_recognizer.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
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

  /// Held from the start because `ref` can no longer be read in [dispose],
  /// which still has to stop the sensor.
  late final RingRepository _repository;

  @override
  void initState() {
    super.initState();
    _repository = ref.read(ringRepositoryProvider);
  }

  @override
  void dispose() {
    _accelSubscription?.cancel();
    _nameController.dispose();
    _actionController.dispose();
    // Deferred because stopping pushes a new status, which must not rebuild an
    // element that is mid-disposal.
    Future<void>.microtask(_repository.stopRawSensor);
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
      if (!mounted) return;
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
            Haptics.land();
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
      loading: () => const Scaffold(body: Center(child: HealthLoading())),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Gesture trainer')),
        body: Center(child: Text('Could not load gestures: $error')),
      ),
      data: (templates) {
        if (status.isConnected && status.rawSensorActive) {
          _listenForMatches(templates);
        }

        return DetailScreen(
          title: 'Gesture trainer',
          children: [
            if (!status.isConnected)
              Text(
                'Connect your ring from the Ring page to train a gesture.',
                style: theme.textTheme.bodyMedium,
              )
            else ...[
              const SectionHeader(
                'Record a gesture',
                rule: false,
                subtitle:
                    'Wear the ring snugly, turn on raw motion, then record a clear flick or twist.',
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
                  const SizedBox(height: 12),
                  TextField(
                    controller: _actionController,
                    decoration: const InputDecoration(
                      labelText: 'Action label (optional)',
                      hintText: 'Sync ring',
                    ),
                  ),
                  const SizedBox(height: 16),
                  SettingSwitch(
                    title: 'Raw accelerometer',
                    subtitle: 'Needed to record and match motions',
                    value: status.rawSensorActive,
                    onChanged: (value) => value
                        ? repository.startRawSensor()
                        : repository.stopRawSensor(),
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
                    padding: const EdgeInsets.symmetric(vertical: 8),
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
                          onPressed: () => _deleteGesture(templates[i].name),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ),
                ],
            ],
          ],
        );
      },
    );
  }
}
