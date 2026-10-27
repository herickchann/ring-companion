import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/ambient_particles.dart';

/// An even, readable surface with a restrained frosted edge. Cards share a
/// backdrop pass; high-contrast mode keeps an opaque, unfiltered surface.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.accent,
    this.radius = 22,
    this.blur = true,
    this.glow = false,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final Color? accent;
  final double radius;
  final bool blur;
  final bool glow;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final highContrast = MediaQuery.highContrastOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = accent ?? colors.inkMuted;
    final shape = BorderRadius.circular(radius);
    final frosted = blur && !highContrast;
    // Glass is a finish, not a changing background beneath the readings.
    // Lift dark cards slightly; light cards stay white against the page tint.
    final fill = Color.lerp(
      colors.surface,
      colors.surfaceRaised,
      dark && !highContrast ? 0.22 : 0,
    )!.withValues(alpha: frosted ? (dark ? 0.96 : 0.98) : 1);
    return AnimatedContainer(
      duration: Motion.scaled(context, Motion.quick),
      curve: Motion.drawCurve,
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: !highContrast
            ? [
                BoxShadow(
                  color: context.shadowInk.withValues(
                    alpha: dark ? 0.12 : 0.045,
                  ),
                  blurRadius: 18,
                  offset: const Offset(0, 4),
                ),
                if (glow)
                  BoxShadow(
                    color: tint.withValues(alpha: dark ? 0.17 : 0.09),
                    blurRadius: 22,
                    spreadRadius: 1,
                  ),
              ]
            : [],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter.grouped(
          enabled: frosted,
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: shape,
              color: fill,
              border: Border.all(
                color: highContrast
                    ? colors.inkMuted
                    : glow
                    ? tint.withValues(alpha: 0.3)
                    : Color.lerp(colors.line, colors.lineStrong, 0.35)!,
              ),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// A uniform theme background keeps the page quiet. Sparse decoration stays
/// behind content and never receives touch events.
class FrostedBackdrop extends StatelessWidget {
  const FrostedBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.ground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!MediaQuery.highContrastOf(context))
            const Positioned.fill(child: AmbientParticles()),
          BackdropGroup(
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ],
      ),
    );
  }
}

/// The button keeps its own Material states and ink response. Disabled
/// actions lose the halo along with their normal disabled treatment.
class ActionGlow extends StatelessWidget {
  const ActionGlow({
    super.key,
    required this.child,
    required this.color,
    this.enabled = true,
  });
  final Widget child;
  final Color color;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: Motion.scaled(context, Motion.quick),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      boxShadow: enabled && !MediaQuery.highContrastOf(context)
          ? [
              BoxShadow(
                color: color.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.09
                      : 0.05,
                ),
                blurRadius: 16,
                spreadRadius: 1,
                offset: const Offset(0, 3),
              ),
            ]
          : [],
    ),
    child: child,
  );
}
