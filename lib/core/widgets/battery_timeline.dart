import 'dart:math' as math;

import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
import 'package:ring_companion/core/widgets/glow.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:flutter/material.dart';

/// The charge readings laid along a calendar, with the stretches nobody asked
/// shaded.
///
/// Not a [SeriesChart]: that one spaces its points evenly, which is right for
/// a night of regular samples and wrong here. These readings arrive when the
/// phone happens to be near the ring, so a gap of nine days has to take up
/// nine days of the page, or a line drawn across it reads as nine days of
/// watching.
class BatteryTimeline extends StatelessWidget {
  const BatteryTimeline({
    super.key,
    required this.readings,
    required this.color,
    required this.chargeColor,
    this.height = 120,
    this.days = 30,
    this.semanticLabel,
  });

  /// Oldest first.
  final List<BatteryReadingRow> readings;

  /// A reading taken off the charger, and the one taken on it.
  final Color color;
  final Color chargeColor;
  final double height;

  /// How far back the page reaches at most.
  final int days;
  final String? semanticLabel;

  /// The least a page is ever drawn across, so a single day's readings are
  /// not stretched over the whole width as if they were a trend.
  static const _minSpan = Duration(days: 1);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final now = DateTime.now();

    if (readings.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text('No readings yet', style: theme.textTheme.bodySmall),
        ),
      );
    }

    final reach = now.subtract(Duration(days: days));
    final first = readings.first.timestamp;
    var start = first.isAfter(reach) ? first : reach;
    if (now.difference(start) < _minSpan) start = now.subtract(_minSpan);

    final labelStyle = theme.textTheme.bodySmall?.copyWith(
      color: colors.inkFaint,
    );

    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DrawIn(
            duration: Motion.cascade,
            builder: (context, progress) => CustomPaint(
              size: Size.fromHeight(height),
              painter: _TimelinePainter(
                readings: readings,
                start: start,
                end: now,
                progress: progress,
                color: color,
                chargeColor: chargeColor,
                glow: context.glow,
                gridColor: colors.line,
                silenceColor: colors.line.withValues(alpha: 0.4),
                labelStyle: labelStyle,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: _TimelinePainter.gutter),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(Format.dayMonth(start), style: labelStyle),
                Text('Today', style: labelStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelinePainter extends CustomPainter {
  const _TimelinePainter({
    required this.readings,
    required this.start,
    required this.end,
    required this.progress,
    required this.color,
    required this.chargeColor,
    required this.glow,
    required this.gridColor,
    required this.silenceColor,
    required this.labelStyle,
  });

  final List<BatteryReadingRow> readings;
  final DateTime start;
  final DateTime end;
  final double progress;
  final Color color;
  final Color chargeColor;
  final double glow;
  final Color gridColor;
  final Color silenceColor;
  final TextStyle? labelStyle;

  /// Room on the left for the scale.
  static const gutter = 32.0;
  static const _pad = 6.0;

  /// Readings further apart than this are not joined: the ring was not being
  /// watched between them, so a line would be a claim about the interval.
  static const _joinGap = Duration(hours: 12);

  /// A stretch with no reading at all that is worth shading.
  static const _silence = Duration(days: 1);

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(gutter, _pad, size.width, size.height - _pad);
    final span = math.max(end.difference(start).inMinutes, 1);

    double xFor(DateTime time) =>
        plot.left +
        (time.difference(start).inMinutes / span).clamp(0.0, 1.0) * plot.width;
    double yFor(int level) => plot.bottom - (level / 100) * plot.height;

    final visible = [
      for (final reading in readings)
        if (!reading.timestamp.isBefore(start)) reading,
    ];

    // Shaded first, so the readings sit on top of the silence they bracket.
    final shade = Paint()..color = silenceColor;
    for (var i = 0; i <= visible.length; i++) {
      final from = i == 0 ? start : visible[i - 1].timestamp;
      final to = i == visible.length ? end : visible[i].timestamp;
      if (to.difference(from) < _silence) continue;
      canvas.drawRect(
        Rect.fromLTRB(xFor(from), plot.top, xFor(to), plot.bottom),
        shade,
      );
    }

    // Over the shading, so the scale stays readable through a silence.
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final level in const [0, 50, 100]) {
      final y = yFor(level);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      _label(canvas, '$level', Offset(plot.left - 8, y));
    }

    // The readings arrive in the order they were taken. Room is left either
    // side for the outermost points and their light.
    canvas
      ..save()
      ..clipRect(
        Rect.fromLTRB(
          plot.left - 12,
          -12,
          plot.left - 12 + (plot.width + 24) * progress,
          size.height + 12,
        ),
      );
    final line = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < visible.length; i++) {
      final a = visible[i - 1];
      final b = visible[i];
      if (b.timestamp.difference(a.timestamp) > _joinGap) continue;
      canvas.drawLine(
        Offset(xFor(a.timestamp), yFor(a.level)),
        Offset(xFor(b.timestamp), yFor(b.level)),
        line,
      );
    }

    for (final reading in visible) {
      final centre = Offset(xFor(reading.timestamp), yFor(reading.level));
      if (reading.charging) {
        // Hollow, so a reading on the charger cannot be mistaken for one
        // taken in use.
        canvas.drawCircle(
          centre,
          5,
          Paint()
            ..color = chargeColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      } else {
        canvas
          ..drawCircle(centre, 5, glowPaint(color, glow, blur: 3))
          ..drawCircle(centre, 3.5, Paint()..color = color);
      }
    }
    canvas.restore();
  }

  void _label(Canvas canvas, String text, Offset right) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(right.dx - painter.width, right.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter old) =>
      old.readings != readings ||
      old.start != start ||
      old.end != end ||
      old.progress != progress ||
      old.glow != glow ||
      old.color != color;
}
