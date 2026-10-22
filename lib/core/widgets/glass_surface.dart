import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';

/// A clipped frost layer shared by cards. Sibling surfaces can share the
/// backdrop pass; high-contrast mode keeps an opaque, unfiltered surface.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.accent,
    this.radius = 24,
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
    final opacity = highContrast
        ? 1.0
        : blur
        ? (dark ? 0.62 : 0.68)
        : 0.9;
    return AnimatedContainer(
      duration: Motion.scaled(context, Motion.quick),
      curve: Motion.drawCurve,
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: !highContrast
            ? [
                BoxShadow(
                  color: context.shadowInk.withValues(
                    alpha: dark ? 0.12 : 0.04,
                  ),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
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
          enabled: blur && !highContrast,
          filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: shape,
              border: Border.all(
                color: glow
                    ? tint.withValues(alpha: 0.65)
                    : colors.lineStrong.withValues(alpha: 0.75),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(
                    tint.withValues(alpha: highContrast ? 0 : 0.05),
                    colors.surface.withValues(alpha: opacity),
                  ),
                  colors.surface.withValues(alpha: opacity),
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
                          ? 0.08
                          : 0.38,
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

/// Quiet pools of colour give translucent cards something to soften. The
/// background stays still while content scrolls; no extra animation or blur
/// is needed for the backdrop itself.
class FrostedBackdrop extends StatelessWidget {
  const FrostedBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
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
                          colors.readiness.withValues(
                            alpha: dark ? 0.12 : 0.08,
                          ),
                          colors.readiness.withValues(alpha: 0),
                        ],
                      ),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(-1, 0.65),
                          radius: 1.1,
                          colors: [
                            colors.sleep.withValues(alpha: dark ? 0.09 : 0.06),
                            colors.sleep.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          BackdropGroup(child: child),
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
                      ? 0.25
                      : 0.13,
                ),
                blurRadius: 20,
                spreadRadius: 1,
                offset: const Offset(0, 3),
              ),
            ]
          : [],
    ),
    child: child,
  );
}
