import 'dart:math' as math;

import 'package:colmi_portal/core/motion/motion.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/data/colmi/colmi_ble_client.dart';
import 'package:colmi_portal/domain/models/ring_status.dart';
import 'package:flutter/material.dart';

/// What the ring is doing, as the graphic understands it.
enum RingModelState {
  /// No link. Dim, still, unmistakably inert.
  disconnected,

  /// Reaching for it — the highlight travels while we wait.
  connecting,

  /// Data is moving. Faster travel, accent in the metal.
  syncing,

  /// Linked and idle. Lit, still, with an accent rim.
  connected,
}

/// The ring itself, drawn rather than photographed.
///
/// A product shot would be someone else's copyright, would not follow the
/// light or dark theme, would not scale, and could not move — and next to an
/// interface where every other mark is drawn, it would read as pasted in.
/// Drawing it means the same object can carry connection state: the highlight
/// sweeps while we are reaching for the ring and quickens while data moves,
/// so the graphic reports rather than decorates.
class RingModel extends StatefulWidget {
  const RingModel({
    super.key,
    this.state = RingModelState.disconnected,
    this.size = 132,
  });

  final RingModelState state;
  final double size;

  @override
  State<RingModel> createState() => _RingModelState();
}

class _RingModelState extends State<RingModel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: _period,
  );

  Duration get _period => switch (widget.state) {
        RingModelState.syncing => const Duration(milliseconds: 1500),
        RingModelState.connecting => const Duration(milliseconds: 2600),
        _ => const Duration(milliseconds: 6000),
      };

  bool get _moving =>
      widget.state == RingModelState.connecting ||
      widget.state == RingModelState.syncing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync();
    });
  }

  void _sync() {
    if (!mounted) return;
    _spin.duration = _period;
    if (_moving && !Motion.reduced(context)) {
      _spin.repeat();
    } else {
      _spin.stop();
      _spin.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant RingModel old) {
    super.didUpdateWidget(old);
    if (old.state != widget.state) _sync();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      width: widget.size,
      // Seen at an angle, so it reads as a band with depth rather than as a
      // flat annulus — which is what the nav glyphs already are.
      height: widget.size * 0.74,
      child: AnimatedBuilder(
        animation: _spin,
        builder: (context, _) => CustomPaint(
          painter: _RingModelPainter(
            rotation: _spin.value * 2 * math.pi,
            state: widget.state,
            metal: colors.inkMuted,
            highlight: colors.ink,
            shadow: colors.ground,
            accent: colors.deep,
            line: colors.line,
          ),
        ),
      ),
    );
  }
}

class _RingModelPainter extends CustomPainter {
  const _RingModelPainter({
    required this.rotation,
    required this.state,
    required this.metal,
    required this.highlight,
    required this.shadow,
    required this.accent,
    required this.line,
  });

  final double rotation;
  final RingModelState state;
  final Color metal;
  final Color highlight;
  final Color shadow;
  final Color accent;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final outerW = size.width * 0.46;
    final outerH = size.height * 0.46;
    // Band thickness, as a share of the radius.
    final band = outerW * 0.235;

    final outer = Rect.fromCenter(
      center: centre,
      width: outerW * 2,
      height: outerH * 2,
    );
    final inner = Rect.fromCenter(
      center: centre,
      width: (outerW - band) * 2,
      height: (outerH - band) * 2,
    );

    final dim = state == RingModelState.disconnected;
    final live = state == RingModelState.syncing;

    // A shadow on the ground beneath, so the ring sits rather than floats.
    canvas.drawOval(
      Rect.fromCenter(
        center: centre.translate(0, outerH * 0.92),
        width: outerW * 1.5,
        height: outerH * 0.34,
      ),
      Paint()
        ..color = shadow.withValues(alpha: dim ? 0.20 : 0.34)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, outerH * 0.16),
    );

    final ringPath = Path()
      ..addOval(outer)
      ..addOval(inner)
      ..fillType = PathFillType.evenOdd;

    // Brushed metal: alternating light and dark around the circumference.
    // Rotating the gradient is what makes the highlight travel.
    final base = dim ? metal.withValues(alpha: 0.42) : metal;
    final lit = dim ? metal.withValues(alpha: 0.6) : highlight;
    final dark = shadow;

    canvas.drawPath(
      ringPath,
      Paint()
        ..shader = SweepGradient(
          colors: [
            base, lit, base, dark, base, live ? accent : lit, base, dark, base,
          ],
          stops: const [0, .11, .23, .35, .5, .62, .74, .87, 1],
          transform: GradientRotation(rotation),
        ).createShader(outer),
    );

    // Crisp edges: a ring reads as machined only if its rims are sharp.
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, size.width * 0.006)
      ..color = dim ? line : line.withValues(alpha: 0.9);
    canvas.drawOval(outer, rim);
    canvas.drawOval(inner, rim);

    // Inside the band, the far wall catches a little light.
    canvas.drawOval(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = band * 0.30
        ..color = dark.withValues(alpha: 0.5),
    );

    // A connected ring carries the accent on its inner rim — the same teal
    // the readiness arc uses, so "linked" looks the same everywhere.
    if (state == RingModelState.connected || live) {
      canvas.drawOval(
        inner.deflate(band * 0.06),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, size.width * 0.010)
          ..color = accent.withValues(alpha: live ? 0.85 : 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingModelPainter old) =>
      old.rotation != rotation ||
      old.state != state ||
      old.metal != metal ||
      old.accent != accent;
}

/// Maps connection status onto what the drawn ring should be doing.
RingModelState ringModelStateFor(RingStatus status) {
  if (status.sync.isRunning) return RingModelState.syncing;
  return switch (status.connection) {
    RingConnectionState.connected => RingModelState.connected,
    RingConnectionState.connecting ||
    RingConnectionState.reconnecting =>
      RingModelState.connecting,
    _ => RingModelState.disconnected,
  };
}
