import 'dart:math' as math;

import 'package:colmi_portal/core/motion/motion.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/data/colmi/colmi_ble_client.dart';
import 'package:colmi_portal/domain/models/ring_finish.dart';
import 'package:colmi_portal/domain/models/ring_status.dart';
import 'package:flutter/material.dart';

/// What the ring is doing, as the graphic understands it.
enum RingModelState {
  /// No link. Dim, still, unmistakably inert.
  disconnected,

  /// Reaching for it — the highlight travels while we wait.
  connecting,

  /// Data is moving. Faster travel, and the sensor is working.
  syncing,

  /// Linked and idle. Lit, still, sensor holding a steady glow.
  connected,
}

/// The ring itself, drawn rather than photographed.
///
/// A product shot would be someone else's copyright, would not follow the
/// light or dark theme, would not scale, could not move, and would be a lie
/// for anyone holding an R02 or an R10. Drawing it means the same object can
/// carry connection state: a highlight travels the band while we are reaching
/// for the ring, and the optical sensor inside lights when there is a link to
/// report — so the graphic reports rather than decorates.
///
/// It is built as a real object rather than a flat annulus. The band is a
/// cylinder of R09 proportions seen from 38° above its plane, so three
/// surfaces are visible and each is shaded by where it actually points: the
/// outer wall by its own surface normal, the top rim by circumferential
/// brushing, and the bore by how little light reaches it.
class RingModel extends StatefulWidget {
  const RingModel({
    super.key,
    this.state = RingModelState.disconnected,
    this.finish = RingFinish.silver,
    this.size = 132,
  });

  final RingModelState state;

  /// What the ring is made of. Nothing reports this, so it is whatever the
  /// user told us, and silver until they have been asked.
  final RingFinish finish;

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
    final metal = _Metal.of(Theme.of(context).brightness, widget.finish);

    return SizedBox(
      width: widget.size,
      // Room for the band's height above the base ellipse, and for the
      // contact shadow to spill below it.
      height: widget.size * 0.80,
      child: AnimatedBuilder(
        animation: _spin,
        builder: (context, _) => CustomPaint(
          painter: _RingModelPainter(
            rotation: _spin.value * 2 * math.pi,
            state: widget.state,
            metal: widget.state == RingModelState.disconnected
                ? metal.inert
                : metal,
            accent: colors.deep,
            shadow: context.shadowInk,
          ),
        ),
      ),
    );
  }
}

/// The metal the ring is made of, as a five-step value ramp.
///
/// Deliberately not built from the ink/ground tokens: those invert between
/// themes, so a highlight keyed to `ink` comes out black on paper and a
/// shadow keyed to `ground` comes out white. A ring is lighter than a dark
/// page and darker than a light one, and the ramp has to say so both times.
@immutable
class _Metal {
  const _Metal(this.shade, this.dark, this.mid, this.lite, this.spec);

  /// Deepest shadow in the metal — the bore, and the base of the wall.
  final Color shade;
  final Color dark;
  final Color mid;
  final Color lite;

  /// The machined edge catching the light square on.
  final Color spec;

  static const _silverDark = _Metal(
    Color(0xFF17171B),
    Color(0xFF33323A),
    Color(0xFF5C5B63),
    Color(0xFF9C9A91),
    Color(0xFFF0EEE7),
  );

  static const _silverLight = _Metal(
    Color(0xFF4C4A45),
    Color(0xFF767269),
    Color(0xFFA5A19A),
    Color(0xFFD2CEC6),
    Color(0xFFFFFFFF),
  );

  // Anodised metal, not matte plastic: the ramp is compressed and dark but it
  // still carries a real specular, which is what keeps a black ring from
  // reading as a hole. On a near-black page the darkest step has to stay
  // above the ground or the silhouette goes with it.
  static const _blackDark = _Metal(
    Color(0xFF121216),
    Color(0xFF1F1F24),
    Color(0xFF31313A),
    Color(0xFF5B5B67),
    Color(0xFFAEAFB9),
  );

  static const _blackLight = _Metal(
    Color(0xFF171719),
    Color(0xFF2B2B31),
    Color(0xFF43434B),
    Color(0xFF70707B),
    Color(0xFFCACBD2),
  );

  static const _goldDark = _Metal(
    Color(0xFF2A1F0E),
    Color(0xFF5C4518),
    Color(0xFF8F6E28),
    Color(0xFFC9A24E),
    Color(0xFFF6E3B0),
  );

  static const _goldLight = _Metal(
    Color(0xFF523C0D),
    Color(0xFF856419),
    Color(0xFFB38B35),
    Color(0xFFDDBF72),
    Color(0xFFFFF4D6),
  );

  static const _roseDark = _Metal(
    Color(0xFF2E1A16),
    Color(0xFF5E332A),
    Color(0xFF8F5244),
    Color(0xFFC78C78),
    Color(0xFFF5D9CE),
  );

  static const _roseLight = _Metal(
    Color(0xFF572C23),
    Color(0xFF854E40),
    Color(0xFFB27765),
    Color(0xFFDCAE9C),
    Color(0xFFFFEAE0),
  );

  static _Metal of(Brightness brightness, RingFinish finish) {
    final dark = brightness == Brightness.dark;
    return switch (finish) {
      RingFinish.silver => dark ? _silverDark : _silverLight,
      RingFinish.black => dark ? _blackDark : _blackLight,
      RingFinish.gold => dark ? _goldDark : _goldLight,
      RingFinish.roseGold => dark ? _roseDark : _roseLight,
    };
  }

  /// Flattened toward the middle of the ramp. An unlit object loses its
  /// contrast, not just its brightness — dimming alone reads as a dark ring
  /// rather than as a ring nothing is happening to.
  _Metal get inert => _Metal(
    Color.lerp(shade, mid, 0.44)!,
    Color.lerp(dark, mid, 0.44)!,
    mid,
    Color.lerp(lite, mid, 0.48)!,
    Color.lerp(spec, mid, 0.52)!,
  );

  @override
  bool operator ==(Object other) =>
      other is _Metal &&
      other.shade == shade &&
      other.dark == dark &&
      other.mid == mid &&
      other.lite == lite &&
      other.spec == spec;

  @override
  int get hashCode => Object.hash(shade, dark, mid, lite, spec);
}

class _RingModelPainter extends CustomPainter {
  const _RingModelPainter({
    required this.rotation,
    required this.state,
    required this.metal,
    required this.accent,
    required this.shadow,
  });

  final double rotation;
  final RingModelState state;
  final _Metal metal;
  final Color accent;
  final Color shadow;

  /// Viewing elevation above the ring's plane. Low enough to show a good span
  /// of the band's outer wall, high enough to keep the bore open.
  static const _elevation = 38 * math.pi / 180;

  /// Where the key light sits, as a screen-space angle. Upper left, which is
  /// where every other shadow in the app is thrown from.
  static const _key = -3 * math.pi / 4;

  /// Key and fill directions in ring space, x and y only — the outer wall's
  /// normal has no vertical component, so nothing else is needed there.
  static const _keyX = -0.622, _keyY = -0.301;
  static const _fillX = 0.847, _fillY = -0.272;

  @override
  void paint(Canvas canvas, Size size) {
    final foreshorten = math.sin(_elevation);
    final rise = math.cos(_elevation);

    // R09 proportions: a ~2.4mm wall on a ~12mm outer radius, and a band tall
    // enough that it reads as a smart ring rather than as jewellery.
    final ro = size.width * 0.41;
    final ri = ro * 0.80;
    final dz = ro * 0.52 * rise;

    final shapeHeight = 2 * ro * foreshorten + dz;
    final cx = size.width / 2;
    // The rest of the slack goes below, where the contact shadow spills.
    final cyTop = (size.height - shapeHeight) * 0.28 + ro * foreshorten;
    final cyBase = cyTop + dz;

    Rect discAt(double y, double radius) => Rect.fromCenter(
      center: Offset(cx, y),
      width: radius * 2,
      height: radius * 2 * foreshorten,
    );

    Path discPathAt(double y, double radius) =>
        Path()..addOval(discAt(y, radius));

    final outerTop = discPathAt(cyTop, ro);
    final outerBase = discPathAt(cyBase, ro);
    final innerTop = discPathAt(cyTop, ri);
    final innerBase = discPathAt(cyBase, ri);

    // Two of the three surfaces you can see from up here, as the part of one
    // cylinder that the rest of the ring does not hide. The top rim is the
    // third; it builds its own annulus, in a frame of its own.
    final wall = Path.combine(PathOperation.difference, outerBase, outerTop);
    final bore = Path.combine(PathOperation.difference, innerTop, innerBase);
    // What you see through the ring: open at both ends of the band, so it is
    // where the two inner ellipses agree.
    final aperture = Path.combine(
      PathOperation.intersect,
      innerTop,
      innerBase,
    );

    // Everything the ring covers, filled dark before any surface goes on
    // top: where two surfaces meet, an antialiasing seam then shows metal
    // rather than a hairline of the page behind.
    final body = Path.combine(
      PathOperation.difference,
      Path.combine(PathOperation.union, outerTop, outerBase),
      aperture,
    );

    final dim = state == RingModelState.disconnected;
    final hair = math.max(0.7, size.width * 0.0055);

    _paintContactShadow(canvas, cx, cyBase, ro, foreshorten, dim);
    _paintAperture(canvas, aperture);
    canvas.drawPath(body, Paint()..color = metal.shade);
    _paintBore(canvas, bore, cx, cyTop, cyBase, ri, foreshorten);
    _paintSensor(canvas, bore, cx, cyTop, ri, foreshorten, dz);
    _paintRim(canvas, cx, cyTop, ro, ri, foreshorten);
    _paintWall(canvas, wall, cx, cyTop, cyBase, ro, foreshorten, dz);
    _paintEdges(
      canvas,
      wall,
      bore,
      discAt(cyTop, ro),
      discAt(cyTop, ri),
      discAt(cyBase, ro),
      discAt(cyBase, ri),
      hair,
      dim,
    );
  }

  /// A ring lies on the table on its base rim, so the shadow is a pool under
  /// the whole disc, thrown slightly away from the key light.
  void _paintContactShadow(
    Canvas canvas,
    double cx,
    double cyBase,
    double ro,
    double foreshorten,
    bool dim,
  ) {
    final spread = ro * foreshorten;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + ro * 0.10, cyBase + spread * 0.30),
        width: ro * 1.9,
        height: spread * 1.7,
      ),
      Paint()
        ..color = shadow.withValues(alpha: dim ? 0.10 : 0.17)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, spread * 0.46),
    );
  }

  /// The table, seen through the ring.
  ///
  /// It sits in the ring's own shadow — the band walls keep most of the sky
  /// off it — which is the whole reason the hole does not read as a bright
  /// disc punched in the page. On a dark ground it costs nothing; on paper it
  /// is the difference between a ring and a bangle.
  void _paintAperture(Canvas canvas, Path aperture) {
    final bounds = aperture.getBounds();
    canvas.drawPath(aperture, Paint()..color = shadow.withValues(alpha: 0.22));
    canvas.drawPath(
      aperture,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                shadow.withValues(alpha: 0.18),
                shadow.withValues(alpha: 0),
                shadow.withValues(alpha: 0.12),
              ],
              stops: const [0, 0.62, 1],
            ).createShader(bounds),
    );
  }

  /// The far inner wall, seen down through the ring. The darkest surface on
  /// the object: it faces the finger and never sees the sky.
  void _paintBore(
    Canvas canvas,
    Path bore,
    double cx,
    double cyTop,
    double cyBase,
    double ri,
    double foreshorten,
  ) {
    // Anchored to the band's height rather than to the region's bounding box,
    // so the falloff tracks depth into the ring instead of screen position.
    final rect = Rect.fromLTRB(
      cx - ri,
      cyTop - ri * foreshorten,
      cx + ri,
      cyBase - ri * foreshorten,
    );

    canvas.drawPath(
      bore,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                metal.dark,
                metal.shade,
                Color.lerp(metal.shade, shadow, 0.5)!,
              ],
              stops: const [0, 0.52, 1],
            ).createShader(rect),
    );

    // What little light gets in there comes over the left rim.
    canvas.drawPath(
      bore,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                metal.lite.withValues(alpha: 0.10),
                metal.lite.withValues(alpha: 0),
              ],
            ).createShader(rect),
    );
  }

  /// The PPG window on the inside of the band — the one detail that says this
  /// is a health ring rather than a wedding band. Its emitters carry the same
  /// teal a linked ring carries everywhere else in the app, and they only
  /// light when there is a link to report.
  void _paintSensor(
    Canvas canvas,
    Path bore,
    double cx,
    double cyTop,
    double ri,
    double foreshorten,
    double dz,
  ) {
    canvas.save();
    canvas.clipPath(bore);

    final centre = Offset(cx, cyTop - ri * foreshorten + dz * 0.52);
    final rect = Rect.fromCenter(
      center: centre,
      width: ri * 0.78,
      height: dz * 0.58,
    );
    final puck = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.height * 0.46),
    );

    canvas.drawRRect(
      puck,
      Paint()..color = Color.lerp(metal.shade, shadow, 0.62)!,
    );
    // Glass over it, so the window reads as covered rather than as a hole.
    canvas.drawRRect(
      puck,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                metal.lite.withValues(alpha: 0.22),
                metal.lite.withValues(alpha: 0),
              ],
              stops: const [0, 0.55],
            ).createShader(rect),
    );

    final syncing = state == RingModelState.syncing;
    final glow = syncing ? 0.55 + 0.45 * math.sin(rotation) : 0.44;

    canvas.drawCircle(
      centre,
      dz * 0.085,
      Paint()..color = Color.lerp(metal.shade, shadow, 0.8)!,
    );

    // The window itself is hardware and is drawn whatever is happening. The
    // emitters are the report: they light only once there is a link. While we
    // are still reaching for the ring there is nothing to report yet, and a
    // lit sensor would be claiming otherwise.
    final linked =
        state == RingModelState.connected ||
        state == RingModelState.syncing;
    if (!linked) {
      canvas.restore();
      return;
    }

    for (final dx in [-ri * 0.21, ri * 0.21]) {
      final p = Offset(cx + dx, centre.dy);
      canvas.drawCircle(
        p,
        dz * 0.17,
        Paint()
          ..color = accent.withValues(alpha: 0.34 * glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, dz * 0.15),
      );
      canvas.drawCircle(
        p,
        dz * 0.072,
        Paint()
          ..color = accent.withValues(
            alpha: (0.42 + 0.58 * glow).clamp(0.0, 1.0),
          ),
      );
    }

    canvas.restore();
  }

  /// The flat top of the band. It faces straight up, so its brightness is not
  /// about where it sits on screen but about how the brushing runs: turned
  /// circumferentially, which gives two soft lobes opposite each other. The
  /// travelling glint rides on top of that.
  void _paintRim(
    Canvas canvas,
    double cx,
    double cyTop,
    double ro,
    double ri,
    double foreshorten,
  ) {
    const steps = 40;
    final colors = <Color>[];
    final stops = <double>[];
    final glint = _glint;
    final azimuth = rotation + _key;

    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final angle = t * 2 * math.pi;
      final lobe = math
          .pow(0.5 + 0.5 * math.cos(2 * (angle - _key)), 1.7)
          .toDouble();
      var color = Color.lerp(metal.dark, metal.spec, 0.10 + 0.70 * lobe)!;
      if (glint > 0) {
        final d = _delta(angle, azimuth);
        final hit = math.exp(-(d * d) / (2 * 0.26 * 0.26)) * glint;
        color = Color.lerp(color, metal.spec, hit.clamp(0.0, 1.0))!;
      }
      colors.add(color);
      stops.add(t);
    }

    // Drawn in a squashed frame so the sweep follows the band around the ring
    // rather than around the ellipse — the two only agree head on.
    canvas.save();
    canvas.translate(cx, cyTop);
    canvas.scale(1, foreshorten);

    final annulus = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: ro))
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: ri))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      annulus,
      Paint()
        ..shader = SweepGradient(colors: colors, stops: stops).createShader(
          Rect.fromCircle(center: Offset.zero, radius: ro),
        ),
    );
    canvas.restore();
  }

  /// The outer wall of the band, on the near half where we can see it.
  ///
  /// Sampled by surface normal rather than by screen position: a cylinder
  /// brightens as `acos` across its width, and sampling it linearly instead
  /// is most of what makes a drawn ring look like a flat strip.
  void _paintWall(
    Canvas canvas,
    Path wall,
    double cx,
    double cyTop,
    double cyBase,
    double ro,
    double foreshorten,
    double dz,
  ) {
    const steps = 18;
    final colors = <Color>[];
    final stops = <double>[];

    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final u = t * 2 - 1;
      final sinPhi = -math.sqrt(math.max(0, 1 - u * u));
      final key = math.max(0.0, _keyX * u + _keyY * sinPhi);
      final fill = math.max(0.0, _fillX * u + _fillY * sinPhi);
      final value = (0.09 + 0.60 * (key + 0.34 * fill)).clamp(0.0, 1.0);
      colors.add(Color.lerp(metal.shade, metal.lite, value)!);
      stops.add(t);
    }

    final span = Rect.fromLTRB(
      cx - ro,
      cyTop - ro * foreshorten,
      cx + ro,
      cyBase + ro * foreshorten,
    );

    canvas.drawPath(
      wall,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: colors,
              stops: stops,
            ).createShader(span),
    );

    // What the wall reflects, top to bottom: sky over the upper roll, the
    // R09's concave waist in the middle, then the table. Anchored to the
    // band's height at the front, where the wall is widest and most read.
    final profile = Rect.fromLTRB(
      cx - ro,
      cyTop + ro * foreshorten - dz,
      cx + ro,
      cyBase + ro * foreshorten,
    );
    canvas.drawPath(
      wall,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                metal.spec.withValues(alpha: 0.13),
                shadow.withValues(alpha: 0),
                shadow.withValues(alpha: 0.22),
                shadow.withValues(alpha: 0.06),
                shadow.withValues(alpha: 0.46),
              ],
              stops: const [0, 0.14, 0.46, 0.82, 1],
            ).createShader(profile),
    );

    // The same light that glints on the rim, sheening across the wall as it
    // comes round the near side.
    final azimuth = rotation + _key;
    final nearness = math.sin(azimuth);
    if (nearness > 0 && _glint > 0) {
      canvas.save();
      canvas.clipPath(wall);
      final p = Offset(
        cx + ro * math.cos(azimuth),
        cyTop + ro * foreshorten * nearness + dz * 0.42,
      );
      final r = ro * 0.44;
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  metal.spec.withValues(alpha: 0.26 * nearness * _glint),
                  metal.spec.withValues(alpha: 0),
                ],
              ).createShader(Rect.fromCircle(center: p, radius: r)),
      );
      canvas.restore();
    }
  }

  /// A ring reads as machined only if its corners are sharp. Each edge is
  /// clipped to the surface it belongs to, so none of them draws a line
  /// across the open bore.
  void _paintEdges(
    Canvas canvas,
    Path wall,
    Path bore,
    Rect outerTop,
    Rect innerTop,
    Rect outerBase,
    Rect innerBase,
    double hair,
    bool dim,
  ) {
    Paint stroke(Color color, [double weight = 1]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = hair * weight
      ..color = color;

    canvas.drawOval(
      outerTop,
      stroke(metal.spec.withValues(alpha: dim ? 0.22 : 0.52)),
    );
    canvas.drawOval(
      innerTop,
      stroke(metal.lite.withValues(alpha: dim ? 0.18 : 0.36)),
    );

    canvas.save();
    canvas.clipPath(bore);
    canvas.drawOval(innerBase, stroke(shadow.withValues(alpha: 0.45)));
    canvas.restore();

    // Where the metal touches down. On a dark page this line, not the cast
    // shadow, is what gives the ring its weight.
    canvas.save();
    canvas.clipPath(wall);
    canvas.drawOval(outerBase, stroke(shadow.withValues(alpha: 0.55), 1.9));
    canvas.restore();
  }

  /// How hard the travelling highlight hits. It is the one thing on the
  /// object that reports rather than describes, so it tracks state directly.
  double get _glint => switch (state) {
    RingModelState.syncing => 0.92,
    RingModelState.connecting => 0.72,
    RingModelState.connected => 0.38,
    RingModelState.disconnected => 0,
  };

  /// Shortest signed distance between two angles.
  static double _delta(double a, double b) {
    var d = (a - b) % (2 * math.pi);
    if (d > math.pi) d -= 2 * math.pi;
    if (d < -math.pi) d += 2 * math.pi;
    return d;
  }

  @override
  bool shouldRepaint(covariant _RingModelPainter old) =>
      old.rotation != rotation ||
      old.state != state ||
      old.metal != metal ||
      old.accent != accent ||
      old.shadow != shadow;
}

/// Maps connection status onto what the drawn ring should be doing.
RingModelState ringModelStateFor(RingStatus status) {
  if (status.sync.isRunning) return RingModelState.syncing;
  return switch (status.connection) {
    RingConnectionState.connected => RingModelState.connected,
    RingConnectionState.connecting ||
    RingConnectionState.reconnecting => RingModelState.connecting,
    _ => RingModelState.disconnected,
  };
}
