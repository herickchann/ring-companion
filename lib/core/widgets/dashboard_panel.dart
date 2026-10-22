import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';

/// Shared frosted section surface. Only hero panels animate; sibling panels
/// share their backdrop blur through the page's BackdropGroup.
class DashboardPanel extends StatelessWidget {
  const DashboardPanel({
    super.key,
    required this.child,
    this.accent,
    this.ambient = false,
    this.padding = const EdgeInsets.all(18),
  });
  final Widget child;
  final Color? accent;
  final bool ambient;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => GlassSurface(
    accent: accent,
    child: ambient
        ? _AmbientPanel(
            color: accent ?? context.colors.readiness,
            child: Padding(padding: padding, child: child),
          )
        : Padding(padding: padding, child: child),
  );
}

class DashboardDisclosure extends StatelessWidget {
  const DashboardDisclosure({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle,
    this.accent,
    this.initiallyExpanded = false,
  });
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color? accent;
  final Widget child;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = accent ?? colors.readiness;
    return DashboardPanel(
      accent: tint,
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey(title),
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: tint),
          ),
          title: Text(title, style: Theme.of(context).textTheme.titleSmall),
          subtitle: subtitle == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
          children: [SizedBox(width: double.infinity, child: child)],
        ),
      ),
    );
  }
}

class _AmbientPanel extends StatefulWidget {
  const _AmbientPanel({required this.color, required this.child});
  final Color color;
  final Widget child;
  @override
  State<_AmbientPanel> createState() => _AmbientPanelState();
}

class _AmbientPanelState extends State<_AmbientPanel>
    with SingleTickerProviderStateMixin {
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context) ||
        MediaQuery.highContrastOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _drift.stop();
      _drift.value = 0;
    } else if (!_drift.isAnimating) {
      _drift.repeat();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _drift,
                builder: (context, _) => CustomPaint(
                  painter: _MotesPainter(
                    phase: _drift.value,
                    color: widget.color,
                    visible: !MediaQuery.highContrastOf(context),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      widget.child,
    ],
  );
}

class _MotesPainter extends CustomPainter {
  const _MotesPainter({
    required this.phase,
    required this.color,
    required this.visible,
  });
  final double phase;
  final Color color;
  final bool visible;
  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;
    final halo = Offset(size.width * 0.88, size.height * 0.24);
    final radius = math.min(size.width * 0.5, 130.0);
    canvas.drawCircle(
      halo,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.10), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: halo, radius: radius)),
    );
    for (var i = 0; i < 9; i++) {
      final angle = phase * math.pi * 2 + i * 1.7;
      final x = size.width * (0.62 + (i % 3) * 0.14) + math.sin(angle) * 5;
      final y = size.height * (0.12 + (i / 9) * 0.74) + math.cos(angle) * 4;
      canvas.drawCircle(
        Offset(x, y),
        i.isEven ? 1.4 : 0.8,
        Paint()
          ..color = color.withValues(
            alpha: 0.12 + 0.08 * (1 + math.sin(angle)) / 2,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_MotesPainter oldDelegate) =>
      phase != oldDelegate.phase ||
      color != oldDelegate.color ||
      visible != oldDelegate.visible;
}
