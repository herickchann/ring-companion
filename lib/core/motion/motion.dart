import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Named durations and curves so timing stays consistent across screens, and
/// a single place to honour the platform's reduce-motion setting.
class Motion {
  Motion._();

  /// Score rings and their numerals sweep together.
  static const scoreDraw = Duration(milliseconds: 650);

  /// Gap between the three rings on the Today screen.
  static const scoreStagger = Duration(milliseconds: 45);

  /// A row of bars growing one after another. See [stagger].
  static const cascade = Duration(milliseconds: 900);

  /// Screen-to-screen and hero transitions.
  static const transition = Duration(milliseconds: 280);

  /// The hypnogram wipe.
  static const hypnogram = Duration(milliseconds: 650);

  /// One breath of the sync sonar.
  static const sonar = Duration(milliseconds: 1600);

  /// Small state changes: chips, switches, value retargets.
  static const quick = Duration(milliseconds: 180);

  /// Chart crosshair catching up to the finger.
  static const scrub = Duration(milliseconds: 120);

  /// Readings settle quickly; ambient loading takes a slower breath.
  static const sleepCount = Duration(milliseconds: 950);
  static const loadingBreath = Duration(milliseconds: 2800);

  static const skeleton = Duration(milliseconds: 1200);

  static const drawCurve = Curves.easeOutCubic;
  static const transitionCurve = Curves.fastOutSlowIn;
  static const settleCurve = Curves.easeOutBack;

  /// Springs, for anything that should feel like it has mass.
  ///
  /// An eased curve decelerates on a schedule; a spring decelerates because
  /// it ran out of energy, and the difference is most of what separates a
  /// modern interface from a merely animated one. Use [gentle] for surfaces
  /// arriving and [snappy] for controls responding to a finger.
  ///
  /// `stiffness` and `damping` are tuned against a unit mass: both are
  /// critically damped or very slightly under, so nothing visibly wobbles.
  static const gentle = SpringDescription(mass: 1, stiffness: 190, damping: 26);

  static const snappy = SpringDescription(mass: 1, stiffness: 420, damping: 34);

  /// Drives [controller] to 1.0 on a spring, or jumps there when the platform
  /// asks for reduced motion.
  static TickerFuture spring(
    BuildContext context,
    AnimationController controller, {
    SpringDescription description = gentle,
    double velocity = 0,
  }) {
    if (reduced(context)) {
      controller.value = 1;
      return TickerFuture.complete();
    }
    return controller.animateWith(
      SpringSimulation(description, controller.value, 1, velocity),
    );
  }

  /// One item's share of a run across [count] items, so bars follow each other
  /// instead of moving as a block. [progress] should be linear: the easing is
  /// applied here, per item.
  static double stagger(double progress, int index, int count) {
    const spread = 0.45;
    final start = count <= 1 ? 0.0 : spread * index / (count - 1);
    return drawCurve.transform(
      ((progress - start) / (1 - spread)).clamp(0.0, 1.0),
    );
  }

  /// True when the platform asks for reduced motion. Every animated widget
  /// checks this and renders its final frame instead.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration scaled(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}
