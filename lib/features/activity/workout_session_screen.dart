import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'dart:async';

import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/health_loading.dart';
import 'package:ring_companion/core/widgets/entrance.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'workout_cards.dart';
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
/// heart rate, all for a stretch the wearer has named. It is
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
          'This session won’t be saved. Your ring keeps its own steps and heart rate, so it may still show up as a detected workout.',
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
      bottomBar: _controls(context, active),
      children: active == null
          ? _setup(context, status)
          : _running(context, active, status),
    );
  }

  List<Widget> _setup(BuildContext context, RingStatus status) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return [
      Text('Find your rhythm', style: theme.textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(
        'Choose your activity, or start now and name it later.',
        style: theme.textTheme.bodySmall,
      ),
      const Gap(20),
      WorkoutKindCards(
        selected: _chosen,
        enabled: !_busy,
        onChanged: (kind) => setState(() => _chosen = kind),
      ),
      if (status.isConnected) ...[
        const Gap(20),
        Notice(
          message:
              'Keep the app open and your ring close for live heart rate. It uses more ring battery.',
          accent: colors.activity,
          icon: Icons.bluetooth_connected,
        ),
      ],
    ];
  }

  List<Widget> _running(
    BuildContext context,
    ActiveWorkout active,
    RingStatus status,
  ) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final profile = ref.watch(heartRateProfileProvider).value;
    final bpm = active.heartRate;
    final intensity = bpm == null || profile == null
        ? null
        : profile.intensityOf(bpm);

    return [
      Entrance(
        child: WorkoutSurface(
          accent: colors.activity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    active.kind?.icon ?? Icons.fitness_center,
                    color: colors.activity,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      active.kind?.label ?? 'Workout',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  HealthLoading(size: 28, color: colors.activity),
                  const SizedBox(width: 4),
                  Text('Recording', style: theme.textTheme.labelSmall),
                ],
              ),
              const Gap(24),
              Text('Elapsed time', style: theme.textTheme.labelSmall),
              const Gap(8),
              HeroFigure.value(
                _clock(active.elapsed),
                size: HeroFigure.pageSize,
              ),
              const Gap(12),
              AnimatedSwitcher(
                duration: Motion.scaled(context, Motion.quick),
                child: Text(
                  active.capturingLive
                      ? 'Ring readings are live'
                      : 'Timing your session · ring data after sync',
                  key: ValueKey(active.capturingLive),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
      const Gap(12),
      LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3;
          final metrics = [
            WorkoutSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.favorite_outline,
                        size: 18,
                        color: colors.alert,
                      ),
                      const SizedBox(width: 8),
                      Text('Heart rate', style: theme.textTheme.bodySmall),
                    ],
                  ),
                  const Gap(12),
                  HeroFigure.value(bpm?.toString(), unit: 'bpm', size: 32),
                  const Gap(8),
                  Text(
                    active.capturingLive
                        ? '${active.heartRateReadings} readings'
                        : 'Waiting for ring',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            WorkoutSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.local_fire_department_outlined,
                        size: 18,
                        color: colors.activity,
                      ),
                      const SizedBox(width: 8),
                      Text('Effort', style: theme.textTheme.bodySmall),
                    ],
                  ),
                  const Gap(12),
                  HeroFigure.value(
                    intensity == null ? null : '${(intensity * 100).round()}',
                    unit: '%',
                    size: 32,
                  ),
                  const Gap(8),
                  Text(
                    intensity == null
                        ? 'Waiting for heart rate'
                        : EffortBand.of(intensity).label,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ];
          return stacked
              ? Column(children: [metrics[0], const Gap(12), metrics[1]])
              : IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: metrics[0]),
                      const SizedBox(width: 12),
                      Expanded(child: metrics[1]),
                    ],
                  ),
                );
        },
      ),
      const Gap(20),
      if (status.isConnected)
        Notice(
          message: active.capturingLive
              ? 'Recording heart rate. Keep this app open for live readings.'
              : 'No live heart rate right now. You’re still being timed, and a sync afterwards can fill in the gaps.',
          accent: active.capturingLive ? colors.activity : colors.inkMuted,
          icon: active.capturingLive
              ? Icons.sensors
              : Icons.sensors_off_outlined,
        ),
      const Gap(24),
      Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(
            active.kind == null ? 'Choose activity' : 'Change activity',
            style: theme.textTheme.titleSmall,
          ),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          children: [
            WorkoutKindCards(
              selected: active.kind,
              enabled: !_busy,
              onChanged: (kind) =>
                  ref.read(workoutRepositoryProvider).setKind(kind),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _controls(BuildContext context, ActiveWorkout? active) {
    final colors = context.colors;
    return GlassSurface(
      radius: 0,
      blur: true,
      accent: colors.activity,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(
          AppTheme.gutter,
          12,
          AppTheme.gutter,
          12,
        ),
        child: Row(
          children: [
            if (active != null) ...[
              IconButton(
                tooltip: 'Discard workout',
                onPressed: _busy ? null : _discard,
                icon: const Icon(Icons.delete_outline),
                color: colors.inkMuted,
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: ActionGlow(
                color: colors.activity,
                enabled: !_busy,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    shadowColor: colors.activity.withValues(alpha: 0.25),
                    backgroundColor: colors.activity,
                    foregroundColor: colors.ground,
                  ),
                  onPressed: _busy
                      ? null
                      : active == null
                      ? _start
                      : () => _finish(active),
                  icon: Icon(
                    active == null
                        ? Icons.play_arrow_rounded
                        : Icons.stop_rounded,
                  ),
                  label: Text(
                    _busy
                        ? (active == null ? 'Starting…' : 'Saving…')
                        : active != null
                        ? 'Finish workout'
                        : _chosen == null
                        ? 'Start workout'
                        : 'Start ${_chosen!.label.toLowerCase()}',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
