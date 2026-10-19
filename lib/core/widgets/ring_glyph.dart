import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The navigation glyphs, drawn rather than borrowed.
///
/// Every one is built from the same circle — the ring itself — with a single
/// bold element laid over a faint track. That shared construction is what
/// makes six unrelated concepts read as one family, and it is the reason
/// these are painted rather than assembled from [Icons], whose glyphs are
/// drawn to unrelated grids and carry Material's voice rather than this app's.
enum RingGlyphKind {
  /// Whole circle, filled centre — the complete picture of the day.
  today,

  /// The lower arc: the part of the circle the night occupies.
  sleep,

  /// A movement trace across the circle.
  activity,

  /// A single beat across the circle: flat, a spike, flat.
  heart,

  /// A rising quarter arc — change over time.
  trends,

  /// A dashed circle: the device itself, not a measurement.
  ring,
}

class RingGlyph extends StatelessWidget {
  const RingGlyph(this.kind, {super.key, this.selected = false, this.size});

  final RingGlyphKind kind;
  final bool selected;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final resolved = size ?? iconTheme.size ?? 24;
    return SizedBox(
      width: resolved,
      height: resolved,
      child: CustomPaint(
        painter: _RingGlyphPainter(
          kind: kind,
          color: iconTheme.color ?? Theme.of(context).colorScheme.onSurface,
          selected: selected,
        ),
      ),
    );
  }
}

class _RingGlyphPainter extends CustomPainter {
  _RingGlyphPainter({
    required this.kind,
    required this.color,
    required this.selected,
  });

  final RingGlyphKind kind;
  final Color color;
  final bool selected;

  /// Everything is drawn on a 24-unit grid and scaled, so stroke weights stay
  /// proportional at any size.
  static const _grid = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _grid;
    canvas.save();
    canvas.scale(scale);

    const center = Offset(12, 12);
    const radius = 8.5;
    final bold = selected ? 2.4 : 2.1;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = color.withValues(alpha: 0.42);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = bold
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    final fill = Paint()..color = color;
    const box = Rect.fromLTRB(3.5, 3.5, 20.5, 20.5);

    switch (kind) {
      case RingGlyphKind.today:
        canvas.drawCircle(center, radius, stroke);
        canvas.drawCircle(center, selected ? 2.8 : 2.2, fill);

      case RingGlyphKind.sleep:
        // A crescent, not a circle with an emphasised half: at 23px a bold
        // arc laid over a faint track reads as one even-weight ring, and the
        // whole glyph collapses into "circle". Dropping the upper track
        // leaves a shape that is unmistakable at any size.
        canvas.drawArc(
          box,
          -0.12 * math.pi,
          1.24 * math.pi,
          false,
          stroke..strokeWidth = bold + 0.4,
        );

      case RingGlyphKind.activity:
        canvas.drawCircle(center, radius, track);
        canvas.drawPath(
          Path()
            ..moveTo(6.4, 14.6)
            ..lineTo(9.6, 9.8)
            ..lineTo(12.4, 13.0)
            ..lineTo(15.0, 8.4)
            ..lineTo(17.6, 12.2),
          stroke,
        );

      case RingGlyphKind.heart:
        // One beat rather than a wandering line, so at a glance it cannot be
        // mistaken for activity's trace.
        canvas.drawCircle(center, radius, track);
        canvas.drawPath(
          Path()
            ..moveTo(5.8, 12.6)
            ..lineTo(9.0, 12.6)
            ..lineTo(10.6, 8.4)
            ..lineTo(13.2, 16.2)
            ..lineTo(14.8, 12.6)
            ..lineTo(18.2, 12.6),
          stroke,
        );

      case RingGlyphKind.trends:
        // A single ascending stroke with a terminal dot. The quarter arc this
        // replaces sat on the circle's own path, so it disappeared into the
        // track it was drawn over.
        canvas.drawCircle(center, radius, track);
        canvas.drawLine(
          const Offset(7.4, 15.6),
          const Offset(15.8, 9.0),
          stroke,
        );
        canvas.drawCircle(const Offset(16.4, 8.5), selected ? 2.4 : 2.0, fill);

      case RingGlyphKind.ring:
        // Six chunky dashes. Twelve looked like a band on paper and like a
        // fuzzy solid circle on a phone — each dash was barely two pixels.
        const segments = 6;
        const sweep = (math.pi * 2) / segments;
        for (var i = 0; i < segments; i++) {
          canvas.drawArc(
            box,
            i * sweep,
            sweep * 0.5,
            false,
            stroke..strokeWidth = bold + 0.3,
          );
        }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingGlyphPainter old) =>
      old.kind != kind || old.color != color || old.selected != selected;
}
