import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
import 'package:ring_companion/core/widgets/glow.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The shape of a night.
///
/// Bands are drawn in real time order at four depths, wiping in left to right
/// so the night replays rather than simply appearing. Dragging scrubs a
/// crosshair across the night with a selection tick at each stage boundary.
class Hypnogram extends StatefulWidget {
  const Hypnogram({
    super.key,
    required this.session,
    this.height = 168,
    this.interactive = true,
    this.legendDurations = true,
  });

  final SleepSession session;
  final double height;
  final bool interactive;

  /// Off where the stage totals are already set as figures beside the chart,
  /// leaving the legend as a colour key only.
  final bool legendDurations;

  @override
  State<Hypnogram> createState() => _HypnogramState();
}

class _HypnogramState extends State<Hypnogram> {
  double? _scrubFraction;
  SleepSegment? _scrubSegment;

  @override
  void didUpdateWidget(covariant Hypnogram oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      _scrubFraction = null;
      _scrubSegment = null;
    }
  }

  Color _stageColor(AppColors colors, SleepStage stage) => switch (stage) {
    SleepStage.deep => colors.deep,
    SleepStage.light => colors.light,
    SleepStage.rem => colors.rem,
    SleepStage.awake => colors.awake,
    SleepStage.unknown => colors.inkFaint,
  };

  void _updateScrub(Offset localPosition, double width) {
    if (width <= 0) return;
    final fraction = (localPosition.dx / width).clamp(0.0, 1.0);
    final totalMinutes = widget.session.timeInBed.inMinutes;
    if (totalMinutes <= 0) return;

    final atMinute = fraction * totalMinutes;
    var cursor = 0;
    SleepSegment? found;
    for (final segment in widget.session.segments) {
      cursor += segment.minutes;
      if (atMinute <= cursor) {
        found = segment;
        break;
      }
    }
    found ??= widget.session.segments.isEmpty
        ? null
        : widget.session.segments.last;

    if (found != _scrubSegment && found != null) {
      // A tick at each boundary makes the stage structure feel physical.
      HapticFeedback.selectionClick();
    }
    setState(() {
      _scrubFraction = fraction;
      _scrubSegment = found;
    });
  }

  void _endScrub() {
    setState(() {
      _scrubFraction = null;
      _scrubSegment = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final session = widget.session;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 22),
          child: AnimatedSwitcher(
            duration: Motion.scaled(context, Motion.quick),
            child: _scrubSegment == null
                ? Row(
                    key: const ValueKey('range'),
                    children: [
                      Text(
                        Format.time(session.bedtime),
                        style: theme.textTheme.labelSmall,
                      ),
                      const Spacer(),
                      Text(
                        Format.time(session.wakeTime),
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  )
                : Row(
                    key: const ValueKey('scrub'),
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _stageColor(colors, _scrubSegment!.stage),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_scrubSegment!.stage.label} · '
                        '${Format.time(session.clockTime(_scrubSegment!.start))} · '
                        '${_scrubSegment!.minutes} min',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              onHorizontalDragStart: widget.interactive
                  ? (details) => _updateScrub(details.localPosition, width)
                  : null,
              onHorizontalDragUpdate: widget.interactive
                  ? (details) => _updateScrub(details.localPosition, width)
                  : null,
              onHorizontalDragEnd: widget.interactive
                  ? (_) => _endScrub()
                  : null,
              onHorizontalDragCancel: widget.interactive ? _endScrub : null,
              child: Semantics(
                label:
                    'Sleep stages from ${Format.time(session.bedtime)} to '
                    '${Format.time(session.wakeTime)}. '
                    '${Format.duration(session.asleepMinutes)} asleep.',
                child: DrawIn(
                  replay: (session.start, session.segments.isEmpty),
                  duration: Motion.hypnogram,
                  builder: (context, reveal) => CustomPaint(
                    size: Size(width, widget.height),
                    painter: _HypnogramPainter(
                      session: session,
                      reveal: reveal,
                      glow: context.glow,
                      scrub: _scrubFraction,
                      colorFor: (stage) => _stageColor(colors, stage),
                      gridColor: colors.line,
                      labelColor: colors.inkFaint,
                      scrubColor: colors.ink,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: SleepStage.values
              .map(
                (stage) => _LegendChip(
                  color: _stageColor(colors, stage),
                  label: stage.label,
                  minutes: widget.legendDurations
                      ? session.minutesIn(stage)
                      : null,
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.color,
    required this.label,
    required this.minutes,
  });

  final Color color;
  final String label;

  /// Null leaves the chip as a colour key.
  final int? minutes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: theme.textTheme.bodySmall),
        if (minutes != null) ...[
          const SizedBox(width: 4),
          Text(
            Format.duration(minutes!),
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.colors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

class _HypnogramPainter extends CustomPainter {
  const _HypnogramPainter({
    required this.session,
    required this.reveal,
    required this.glow,
    required this.scrub,
    required this.colorFor,
    required this.gridColor,
    required this.labelColor,
    required this.scrubColor,
  });

  final SleepSession session;
  final double reveal;
  final double glow;
  final double? scrub;
  final Color Function(SleepStage stage) colorFor;
  final Color gridColor;
  final Color labelColor;
  final Color scrubColor;

  @override
  void paint(Canvas canvas, Size size) {
    final totalMinutes = session.timeInBed.inMinutes;
    if (totalMinutes <= 0 || session.segments.isEmpty) return;

    const rows = 4;
    const labelGutter = 20.0;
    final chartHeight = size.height - labelGutter;
    final rowHeight = chartHeight / rows;
    final barHeight = rowHeight * 0.62;

    // Depth guides, one per stage row.
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var row = 0; row < rows; row++) {
      final y = row * rowHeight + barHeight / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    canvas.save();
    // The wipe: clip to a growing window rather than fading each band, so the
    // night reads as replaying in order.
    canvas.clipRect(
      Rect.fromLTRB(-12, -12, size.width * reveal, size.height + 12),
    );

    var elapsed = 0;
    for (final segment in session.segments) {
      final left = (elapsed / totalMinutes) * size.width;
      final width = (segment.minutes / totalMinutes) * size.width;
      final top = segment.stage.depthIndex * rowHeight;

      final band = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, width.clamp(1.5, size.width), barHeight),
        const Radius.circular(3),
      );
      final color = colorFor(segment.stage);
      canvas
        ..drawRRect(band, glowPaint(color, glow))
        ..drawRRect(band, Paint()..color = color);
      elapsed += segment.minutes;
    }
    canvas.restore();

    // The edge of the replay, gone once the night has finished drawing.
    if (reveal > 0 && reveal < 1) {
      final x = size.width * reveal;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, chartHeight),
        glowPaint(scrubColor, glow * (1 - reveal), blur: 3)..strokeWidth = 3,
      );
    }

    _paintHourTicks(canvas, size, totalMinutes, chartHeight);

    final scrubValue = scrub;
    if (scrubValue != null) {
      final x = scrubValue * size.width;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, chartHeight),
        Paint()
          ..color = scrubColor.withValues(alpha: 0.6)
          ..strokeWidth = 1.5,
      );
    }
  }

  void _paintHourTicks(
    Canvas canvas,
    Size size,
    int totalMinutes,
    double chartHeight,
  ) {
    for (var minute = 0; minute <= totalMinutes; minute++) {
      final time = session.bedtime.add(Duration(minutes: minute));
      if (time.minute != 0) continue;

      final x = (minute / totalMinutes) * size.width;
      final painter = TextPainter(
        text: TextSpan(
          text: Format.time(time),
          style: TextStyle(
            color: labelColor,
            fontFamily: AppTheme.family,
            fontSize: AppTheme.chartLabelSize,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      // Keep the first and last labels inside the canvas.
      final dx = (x - painter.width / 2).clamp(0.0, size.width - painter.width);
      painter.paint(canvas, Offset(dx, chartHeight + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _HypnogramPainter old) =>
      old.reveal != reveal ||
      old.glow != glow ||
      old.scrub != scrub ||
      old.session != session;
}
