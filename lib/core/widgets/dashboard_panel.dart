import 'package:flutter/material.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';

/// Shared frosted card surface. Hero panels add a quiet accent tint.
class DashboardPanel extends StatelessWidget {
  const DashboardPanel({
    super.key,
    required this.child,
    this.accent,
    this.ambient = false,
    this.padding = AppTheme.cardPadding,
  });
  final Widget child;
  final Color? accent;
  final bool ambient;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => GlassSurface(
    accent: ambient ? (accent ?? context.colors.accent) : null,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: ambient && !MediaQuery.highContrastOf(context)
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  (accent ?? context.colors.accent).withValues(alpha: 0.045),
                  Colors.transparent,
                ],
              )
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    ),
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
    final tint = accent ?? colors.accent;
    return DashboardPanel(
      accent: tint,
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey(title),
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          minTileHeight: 48,
          visualDensity: VisualDensity.standard,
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
                  padding: const EdgeInsets.only(top: 2),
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
