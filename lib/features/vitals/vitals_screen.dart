import 'package:ring_companion/core/routing/routes.dart';
import 'dart:async';
import 'package:ring_companion/core/theme/app_theme.dart';

import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/widgets/measurement_dial.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/series_chart.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// A live measurement session. The ring only streams while asked to, and it
/// drains the battery noticeably, so the session stops when the screen closes.
class VitalsScreen extends ConsumerStatefulWidget {
  const VitalsScreen({super.key});

  @override
  ConsumerState<VitalsScreen> createState() => _VitalsScreenState();
}

class _VitalsScreenState extends ConsumerState<VitalsScreen>
    with TickerProviderStateMixin {
  /// Long enough for the sensor to settle, short enough to stand still for.
  static const _window = Duration(seconds: 30);

  final List<SeriesPoint> _trace = [];
  int? _lastBpm;

  /// Readings gathered during the current session, in arrival order.
  final List<int> _readings = [];

  /// The settled figure, once a session has run to the end.
  int? _result;

  /// Blood oxygen runs the same shape of session on its own clock, so one
  /// measurement never resets the other's progress.
  final List<int> _spO2Readings = [];
  int? _spO2Result;
  bool _startingHeart = false;
  bool _startingOxygen = false;

  late final AnimationController _session =
      AnimationController(vsync: this, duration: _window)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) _finish();
        });

  late final AnimationController _spO2Session =
      AnimationController(vsync: this, duration: _window)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) _finishSpO2();
        });

  Future<void> _startSpO2() async {
    if (_startingOxygen) return;
    final repository = ref.read(ringRepositoryProvider);
    setState(() => _startingOxygen = true);
    try {
      await repository.startSpO2Measurement();
      if (!mounted) {
        await repository.stopSpO2Measurement();
        return;
      }
      setState(() {
        _spO2Readings.clear();
        _spO2Result = null;
      });
      _spO2Session.forward(from: 0);
    } on RingException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _startingOxygen = false);
    }
  }

  Future<void> _cancelSpO2() async {
    _spO2Session.stop();
    _spO2Session.value = 0;
    await ref.read(ringRepositoryProvider).stopSpO2Measurement();
    if (mounted) setState(() {});
  }

  Future<void> _finishSpO2() async {
    await ref.read(ringRepositoryProvider).stopSpO2Measurement();
    if (!mounted) return;
    setState(() {
      _spO2Result = _spO2Readings.isEmpty
          ? null
          : (([..._spO2Readings]..sort())[_spO2Readings.length ~/ 2]);
    });
    Haptics.land();
  }

  Future<void> _start() async {
    if (_startingHeart) return;
    final repository = ref.read(ringRepositoryProvider);
    setState(() => _startingHeart = true);
    try {
      await repository.startLiveHeartRate();
      if (!mounted) {
        await repository.stopLiveHeartRate();
        return;
      }
      setState(() {
        _readings.clear();
        _trace.clear();
        _result = null;
        _lastBpm = null;
      });
      _session.forward(from: 0);
    } on RingException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _startingHeart = false);
    }
  }

  Future<void> _cancel() async {
    _session.stop();
    _session.value = 0;
    await ref.read(ringRepositoryProvider).stopLiveHeartRate();
    if (mounted) setState(() {});
  }

  Future<void> _finish() async {
    final repository = ref.read(ringRepositoryProvider);
    await repository.stopLiveHeartRate();
    if (!mounted) return;
    final settled = _settled();
    setState(() => _result = settled);
    // One row for the session, written only once it has actually settled.
    if (settled != null) {
      await repository.recordMeasuredHeartRate(settled);
    }
    // The measurement is over: say so with a tap rather than making the user
    // watch for the arc to close.
    Haptics.land();
  }

  /// The median of the back half of the session.
  ///
  /// The opening seconds are the sensor hunting for a pulse and are wildly
  /// noisy — a run really does look like 71, 95, 130, 119 before it settles.
  /// Reporting the last sample would hand the user whichever number happened
  /// to arrive when the clock ran out.
  int? _settled() {
    if (_readings.isEmpty) return null;
    final tail = _readings.length >= 6
        ? _readings.sublist(_readings.length ~/ 2)
        : _readings;
    final sorted = [...tail]..sort();
    return sorted[sorted.length ~/ 2];
  }

  String _statusLine(RingStatus status, bool measuring, int? shown) {
    if (_result != null) {
      return 'The median of the steadiest part of the reading.';
    }
    if (!measuring) {
      return 'Takes 30 seconds. Keep the ring snug and stay still.';
    }
    return status.liveHeartRateMessage ??
        (shown == null ? 'Searching for pulse…' : 'Hold still — averaging.');
  }

  @override
  void dispose() {
    _session.dispose();
    _spO2Session.dispose();
    // Never leave the sensor running behind the user's back — but do not
    // touch the repository synchronously here. Stopping a session pushes a
    // new status, and when the ring has already dropped that push happens in
    // this same call stack, rebuilding an element that is mid-disposal.
    // Deferring by a microtask lets the element finish unmounting first.
    final repository = ref.read(ringRepositoryProvider);
    Future<void>.microtask(() async {
      await repository.stopLiveHeartRate();
      await repository.stopSpO2Measurement();
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final bpm = status.live?.heartRate;

    // Accumulate the trace from a listener rather than during build —
    // build must stay free of side effects.
    ref.listen(ringStatusProvider, (previous, next) {
      final reading = next.value;
      if (reading == null) return;
      final oxygen = reading.live?.spO2;
      if (oxygen != null &&
          reading.liveSpO2Active &&
          (_spO2Readings.isEmpty || _spO2Readings.last != oxygen)) {
        _spO2Readings.add(oxygen);
      }
      if (!reading.liveHeartRateActive) return;
      final beat = reading.live?.heartRate;
      if (beat == null || beat == _lastBpm) return;
      setState(() {
        _lastBpm = beat;
        _readings.add(beat);
        _trace.add(SeriesPoint(time: DateTime.now(), value: beat.toDouble()));
        if (_trace.length > 90) _trace.removeAt(0);
      });
    });

    return AppScreen(
      title: 'Live vitals',
      slivers: [
        ScreenContent(
          children: [
            if (!status.isConnected)
              Text(
                'Connect your ring from the Ring tab to take a live reading.',
                style: theme.textTheme.bodyMedium,
              )
            else ...[
              // The dial stays a dial here. Everywhere else in the app a
              // score is a settled figure and reads better as type, but this
              // one is counting down while you hold still — it is an
              // instrument, and an instrument should look like one.
              AnimatedBuilder(
                animation: _session,
                builder: (context, _) {
                  final measuring = status.liveHeartRateActive;
                  final progress = _result != null ? 1.0 : _session.value;
                  final percent = (progress * 100).round();
                  final shown = _result ?? bpm;

                  return Column(
                    children: [
                      const SizedBox(height: 8),
                      MeasurementDial(
                        progress: progress,
                        color: colors.alert,
                        value: shown?.toString(),
                        unit: 'bpm',
                        // Only beat while a live pulse is arriving; a frozen
                        // result should sit still.
                        pulseBpm: measuring ? bpm : null,
                      ),
                      const SizedBox(height: 22),
                      // The progress readout, in the same face as the figure
                      // it is counting toward.
                      Text(
                        _result != null
                            ? 'Measurement complete'
                            : measuring
                            ? '$percent%'
                            : 'Ready to measure',
                        style: AppTheme.numeral(theme.textTheme.titleMedium)
                            ?.copyWith(
                              color: measuring || _result != null
                                  ? colors.ink
                                  : colors.inkMuted,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _statusLine(status, measuring, shown),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonal(
                          onPressed: _startingHeart
                              ? null
                              : measuring
                              ? _cancel
                              : _start,
                          child: Text(
                            _startingHeart
                                ? 'Starting…'
                                : measuring
                                ? 'Cancel'
                                : _result != null
                                ? 'Measure again'
                                : 'Start measuring',
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (_trace.length >= 2) ...[
                const Gap.section(),
                const SectionHeader('This session'),
                SeriesChart(
                  points: _trace,
                  color: colors.alert,
                  unit: ' bpm',
                  height: 110,
                ),
              ],

              const Gap.section(),
              const SectionHeader(
                'Blood oxygen',
                subtitle:
                    'A spot check. The overnight readings that arrive '
                    'during sync are the more reliable ones.',
              ),
              AnimatedBuilder(
                animation: _spO2Session,
                builder: (context, _) {
                  final measuring = status.liveSpO2Active;
                  final progress = _spO2Result != null
                      ? 1.0
                      : _spO2Session.value;
                  final shown = _spO2Result ?? status.live?.spO2;

                  return Row(
                    children: [
                      // The same instrument at a smaller size: blood oxygen
                      // is not the reason you opened the screen, and the
                      // hierarchy should say so while the two still read as
                      // the same device.
                      MeasurementDial(
                        size: 126,
                        progress: progress,
                        color: colors.light,
                        value: shown?.toString(),
                        unit: '%',
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _spO2Result != null
                                  ? 'Complete'
                                  : measuring
                                  ? '${(progress * 100).round()}%'
                                  : 'Ready',
                              style: AppTheme.numeral(
                                theme.textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              measuring
                                  ? 'Keep your hand still and below your '
                                        'heart.'
                                  : 'Takes 30 seconds.',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            FilledButton.tonal(
                              onPressed: _startingOxygen
                                  ? null
                                  : measuring
                                  ? _cancelSpO2
                                  : _startSpO2,
                              child: Text(
                                _startingOxygen
                                    ? 'Starting…'
                                    : measuring
                                    ? 'Cancel'
                                    : _spO2Result != null
                                    ? 'Measure again'
                                    : 'Start measuring',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),

              const Gap.section(),
              const SectionHeader('Motion'),
              _MotionSection(status: status),
            ],
          ],
        ),
      ],
    );
  }
}

class _MotionSection extends ConsumerWidget {
  const _MotionSection({required this.status});

  final RingStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final repository = ref.watch(ringRepositoryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Raw accelerometer',
                style: theme.textTheme.titleMedium,
              ),
            ),
            Switch(
              value: status.rawSensorActive,
              onChanged: (value) => value
                  ? repository.startRawSensor()
                  : repository.stopRawSensor(),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Streams three-axis motion at about 25–50 Hz. Used for gesture '
          'training, and heavy on the battery.',
          style: theme.textTheme.bodySmall,
        ),
        if (status.rawSensorActive) ...[
          const SizedBox(height: 18),
          StreamBuilder(
            stream: repository.accelerometer,
            builder: (context, snapshot) {
              final sample = snapshot.data;
              if (sample == null) {
                return Text(
                  'Waiting for motion…',
                  style: theme.textTheme.bodySmall,
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final axis in [
                    ('X', sample.x),
                    ('Y', sample.y),
                    ('Z', sample.z),
                  ])
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(axis.$1, style: theme.textTheme.labelSmall),
                        const SizedBox(height: 3),
                        Text(
                          '${axis.$2.toStringAsFixed(2)} g',
                          style: AppTheme.numeral(theme.textTheme.titleMedium),
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
        ],
        const SizedBox(height: 16),
        const Rule(),
        TextButton(
          onPressed: () => context.push(AppRoutes.gestures),
          child: const Text('Open gesture trainer'),
        ),
        Text(
          'Last update ${Format.relative(status.live?.timestamp)}',
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 11,
            color: colors.inkFaint,
          ),
        ),
      ],
    );
  }
}
