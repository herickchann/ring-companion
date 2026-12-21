import 'dart:math' as math;

import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/data/colmi/colmi_sync_engine.dart';
import 'package:flutter/material.dart';

/// Sync progress as a pulse rather than a spinner.
///
/// The seven stages advance underneath with their real labels, so a stall is
/// visible as a specific sensor going quiet rather than an indeterminate bar
/// that says nothing.
class SyncSonar extends StatefulWidget {
  const SyncSonar({super.key, required this.progress, this.size = 96});

  final SyncProgress progress;
  final double size;

  @override
  State<SyncSonar> createState() => _SyncSonarState();
}

class _SyncSonarState extends State<SyncSonar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: Motion.sonar,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updatePulse();
  }

  @override
  void didUpdateWidget(covariant SyncSonar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updatePulse();
  }

  void _updatePulse() {
    if (widget.progress.isRunning && !Motion.reduced(context)) {
      if (!_pulse.isAnimating) {
        _pulse.repeat();
      }
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final progress = widget.progress;
    final reduced = Motion.reduced(context);

    return Column(
      children: [
        SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) => CustomPaint(
              painter: _SonarPainter(
                phase: reduced ? 0 : _pulse.value,
                fraction: progress.fraction,
                color: colors.deep,
                trackColor: colors.line,
                active: progress.isRunning && !reduced,
              ),
              child: child,
            ),
            child: Center(
              child: Icon(
                Icons.radio_button_unchecked,
                color: colors.deep,
                size: widget.size * 0.3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: Motion.scaled(context, Motion.quick),
          child: Text(
            _statusLine(progress),
            key: ValueKey(progress.currentStage?.name ?? 'idle'),
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${progress.completedCount} of ${SyncStage.values.length} '
          'sensors read',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  String _statusLine(SyncProgress progress) {
    if (progress.error != null) return progress.error!;
    final stage = progress.currentStage;
    if (stage != null && progress.isRunning) return '${stage.label}…';
    if (progress.finishedAt != null) return 'Up to date';
    return 'Ready to sync';
  }
}

class _SonarPainter extends CustomPainter {
  const _SonarPainter({
    required this.phase,
    required this.fraction,
    required this.color,
    required this.trackColor,
    required this.active,
  });

  /// 0..1 within one pulse cycle.
  final double phase;
  final double fraction;
  final Color color;
  final Color trackColor;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final maxRadius = size.shortestSide / 2;

    if (active) {
      // Two offset rings so the pulse reads as continuous.
      for (final offset in [0.0, 0.5]) {
        final t = (phase + offset) % 1.0;
        final eased = Curves.easeOut.transform(t);
        canvas.drawCircle(
          centre,
          maxRadius * (0.35 + eased * 0.65),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = color.withValues(alpha: 0.42 * (1 - eased)),
        );
      }
    }

    final ringRadius = maxRadius - 4;
    canvas.drawCircle(
      centre,
      ringRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = trackColor,
    );

    if (fraction > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: ringRadius),
        -math.pi / 2,
        2 * math.pi * fraction.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 4
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SonarPainter old) =>
      old.phase != phase || old.fraction != fraction || old.active != active;
}

/// Per-stage sync status, so "couldn't read sleep" is legible.
class SyncStageList extends StatelessWidget {
  const SyncStageList({super.key, required this.progress});

  final SyncProgress progress;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    return Column(
      children: SyncStage.values.map((stage) {
        final status = progress.statusOf(stage);
        final (icon, color, note) = switch (status) {
          SyncStageStatus.done => (Icons.check_circle, colors.deep, 'Read'),
          SyncStageStatus.empty => (
            Icons.remove_circle_outline,
            colors.inkFaint,
            'Nothing recorded',
          ),
          SyncStageStatus.skipped => (
            Icons.timer_off_outlined,
            colors.awake,
            'Sensor did not answer',
          ),
          SyncStageStatus.unsupported => (
            Icons.remove_circle_outline,
            colors.inkFaint,
            'Not on this ring',
          ),
          SyncStageStatus.failed => (
            Icons.error_outline,
            colors.alert,
            'Failed',
          ),
          SyncStageStatus.running => (Icons.sync, colors.light, 'Reading…'),
          SyncStageStatus.pending => (
            Icons.circle_outlined,
            colors.inkFaint,
            'Waiting',
          ),
        };

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  stage.stream.label,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Text(note, style: theme.textTheme.bodySmall),
            ],
          ),
        );
      }).toList(),
    );
  }
}
