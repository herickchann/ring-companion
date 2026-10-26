import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/ambient_particles.dart';

/// Shared ice-glass surface. Cards share a backdrop pass; high-contrast mode
/// keeps an opaque, unfiltered surface with a stronger edge.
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
    return AnimatedContainer(
      duration: Motion.scaled(context, Motion.quick),
      curve: Motion.drawCurve,
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: !highContrast
            ? [
                BoxShadow(
                  color: context.shadowInk.withValues(
                    alpha: dark ? 0.045 : 0.025,
                  ),
                  blurRadius: 20,
                  offset: const Offset(0, 5),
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
              border: Border.all(
                color: glow
                    ? tint.withValues(alpha: 0.25)
                    : highContrast
                    ? colors.inkMuted
                    : colors.ink.withValues(alpha: dark ? 0.09 : 0.07),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(
                    tint.withValues(
                      alpha: highContrast || accent == null ? 0 : 0.018,
                    ),
                    colors.surface.withValues(alpha: frosted ? 0.72 : 1),
                  ),
                  colors.surface.withValues(alpha: frosted ? 0.56 : 1),
                ],
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: shape,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: const [0, 0.45, 1],
                  colors: [
                    Colors.white.withValues(
                      alpha: highContrast
                          ? 0
                          : dark
                          ? 0.055
                          : 0.26,
                    ),
                    Colors.transparent,
                    Colors.transparent,
                  ],
                ),
              ),
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Stationary colour pools and drifting light give translucent cards depth.
/// The decoration never scrolls with the page or receives touch events.
class FrostedBackdrop extends StatelessWidget {
  const FrostedBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: colors.ground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!MediaQuery.highContrastOf(context))
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.9, -0.85),
                        radius: 1.3,
                        colors: [
                          colors.accent.withValues(alpha: dark ? 0.11 : 0.055),
                          colors.accent.withValues(alpha: 0),
                        ],
                      ),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(-1, 0.65),
                          radius: 1.1,
                          colors: [
                            colors.accent.withValues(
                              alpha: dark ? 0.065 : 0.035,
                            ),
                            colors.accent.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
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
