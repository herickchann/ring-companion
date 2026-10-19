import 'dart:async';

import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/workout_icon.dart';
import 'package:ring_companion/domain/models/active_workout.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/heart_rate_profile.dart';
import 'package:ring_companion/features/activity/workout_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Start a workout, watch it, and say how it went.
///
/// Recording is the app's best source of examples to learn from: the start,
/// the end and — when the phone is near enough to hear the ring — a stream of
/// heart rate and motion, all for a stretch the wearer has named. It is
/// optional by design. Everything it does for a recorded session, the app
/// also does from the ring's own log for the rest.
class WorkoutSessionScreen extends ConsumerStatefulWidget {
  const WorkoutSessionScreen({super.key});

  @override
  ConsumerState<WorkoutSessionScreen> createState() =>
      _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends ConsumerState<WorkoutSessionScreen> {
  Timer? _tick;
  WorkoutKind? _chosen;
  bool _busy = false;

  /// Set from the moment Finish is pressed. The recorder clears the running
  /// workout at once, but the page should not flip to its setup view under the
  /// sheet that asks what the workout was.
  bool _finishing = false;
  ActiveWorkout? _lastActive;

  @override
  void initState() {
    super.initState();
    // The elapsed time is drawn from the clock, so something has to ask for
    // a redraw once a second.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(activeWorkoutProvider).value != null) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _busy = true);
    Haptics.tap();
    try {
      await ref.read(workoutRepositoryProvider).start(kind: _chosen);
    } on Object catch (error) {
      _fail('Could not start the workout: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finish(ActiveWorkout active) async {
    setState(() {
      _busy = true;
      _finishing = true;
    });
    Haptics.success();
    final navigator = Navigator.of(context);
    try {
      final saved = await ref.read(workoutRepositoryProvider).finish();
      // A workout the wearer never named is asked about straight away, while
      // they remember what it was — over this page, which keeps showing the
      // workout until they have answered rather than flashing back to the
      // setup view.
      if (saved != null && active.kind == null && mounted) {
        await showWorkoutSheet(context, saved);
      }
      if (mounted) navigator.pop();
    } on Object catch (error) {
      _fail('Could not save the workout: $error');
      if (mounted) setState(() => _finishing = false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _discard() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard this workout?'),
        content: const Text(
          'Nothing from it is kept. The ring still logs its own steps and '
          'heart rate, and may find it again on its own.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep recording'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(workoutRepositoryProvider).discard();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final current = ref.watch(activeWorkoutProvider).value;
    if (current != null) _lastActive = current;
    final active = current ?? (_finishing ? _lastActive : null);

    return DetailScreen(
      title: 'Workout',
      children: active == null
          ? _setup(context, status)
          : _running(context, active),
    );
  }

  List<Widget> _setup(BuildContext context, RingStatus status) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return [
      Text('What are you about to do?', style: theme.textTheme.titleLarge),
      const SizedBox(height: 6),
      Text(
        'Naming it is how the app learns what your sessions look like. '
        'Leave it blank to say afterwards.',
        style: theme.textTheme.bodySmall,
      ),
      const Gap(20),
      _KindPicker(
        selected: _chosen,
        onChanged: (kind) => setState(() => _chosen = kind),
      ),
      const Gap(26),
      Notice(
        message: status.isConnected
            ? 'Keep the app open and the ring within reach, and your heart '
                  'rate and motion are recorded as it happens. That draws on '
                  'the ring battery.'
            : 'The ring is not connected, so this will be recorded by its '
                  'start and end and filled in from the ring’s own log at the '
                  'next sync.',
        accent: status.isConnected ? colors.awake : colors.alert,
        icon: status.isConnected
            ? Icons.bluetooth_connected
            : Icons.bluetooth_disabled,
      ),
      const Gap(26),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _busy ? null : _start,
          icon: const Icon(Icons.play_arrow),
          label: const Text('Start'),
        ),
      ),
    ];
  }

  List<Widget> _running(BuildContext context, ActiveWorkout active) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final profile = ref.watch(heartRateProfileProvider).value;
    final bpm = active.heartRate;
    final intensity = bpm == null || profile == null
        ? null
        : profile.intensityOf(bpm);

    return [
      Text(
        active.kind?.label ?? 'Workout in progress',
        style: theme.textTheme.titleLarge,
      ),
      const SizedBox(height: 10),
      HeroFigure.value(
        _clock(active.elapsed),
        unit: 'elapsed',
        size: HeroFigure.pageSize,
      ),
      const Gap(24),
      FactRow(
        facts: [
          Fact(
            label: 'Heart rate',
            value: bpm?.toString(),
            unit: 'bpm',
            color: colors.alert,
          ),
          Fact(
            // The band is the label and the share of reserve the figure: a
            // band name set as a figure does not fit its column.
            label: intensity == null
                ? 'Effort'
                : '${EffortBand.of(intensity).label} effort',
            value: intensity == null ? null : '${(intensity * 100).round()}%',
          ),
          Fact(
            label: 'Readings',
            value: active.capturingLive ? '${active.heartRateReadings}' : null,
          ),
        ],
      ),
      const Gap(20),
      Notice(
        message: active.capturingLive
            ? 'Recording heart rate and motion from the ring. Keep this app '
                  'open — once the phone sleeps, the stream stops.'
            : 'Not streaming from the ring. The session is still recorded by '
                  'its start and end, and filled in from the ring’s own log at '
                  'the next sync.',
        accent: active.capturingLive ? colors.awake : colors.inkMuted,
        icon: active.capturingLive ? Icons.sensors : Icons.sensors_off_outlined,
      ),
      const Gap(26),
      Text(
        active.kind == null ? 'What is it?' : 'Change it',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 10),
      _KindPicker(
        selected: active.kind,
        onChanged: (kind) => ref.read(workoutRepositoryProvider).setKind(kind),
      ),
      const Gap(26),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _busy ? null : () => _finish(active),
          icon: const Icon(Icons.stop),
          label: const Text('Finish'),
        ),
      ),
      const SizedBox(height: 4),
      Center(
        child: TextButton(
          onPressed: _busy ? null : _discard,
          style: TextButton.styleFrom(foregroundColor: colors.inkMuted),
          child: const Text('Discard'),
        ),
      ),
    ];
  }

  static String _clock(Duration elapsed) {
    String two(int n) => n.toString().padLeft(2, '0');
    final hours = elapsed.inHours;
    final minutes = elapsed.inMinutes.remainder(60);
    final seconds = elapsed.inSeconds.remainder(60);
    return hours > 0
        ? '$hours:${two(minutes)}:${two(seconds)}'
        : '${two(minutes)}:${two(seconds)}';
  }
}

/// A single choice among the kinds, which can be cleared to mean "decide
/// later". Tapping the chosen one again clears it.
class _KindPicker extends StatelessWidget {
  const _KindPicker({required this.selected, required this.onChanged});

  final WorkoutKind? selected;
  final ValueChanged<WorkoutKind?> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Wrap(
      spacing: 8,
      runSpacing: 10,
      children: [
        for (final kind in WorkoutKind.pickerOrder)
          ChoiceChip(
            selected: selected == kind,
            showCheckmark: false,
            avatar: Icon(
              kind.icon,
              size: 16,
              color: selected == kind ? colors.deep : colors.inkMuted,
            ),
            label: Text(kind.label),
            onSelected: (_) {
              Haptics.tap();
              onChanged(selected == kind ? null : kind);
            },
          ),
      ],
    );
  }
}
