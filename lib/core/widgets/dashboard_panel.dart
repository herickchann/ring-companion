import 'package:flutter/material.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';

/// Shared readable card surface. Accent belongs to the content, so every
/// panel keeps the same calm background.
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
    child: Material(
      type: MaterialType.transparency,
      child: Padding(padding: padding, child: child),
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
          expansionAnimationStyle: _expansion(context),
          onExpansionChanged: (_) => Haptics.tap(),
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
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
          title: Text(title, style: Theme.of(context).textTheme.titleMedium),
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

/// A row inside a card that opens in place. Reads as a settings row when
/// closed, so the two can sit in the same list.
class DisclosureRow extends StatelessWidget {
  const DisclosureRow({
    super.key,
    required this.storageKey,
    required this.title,
    required this.children,
    this.subtitle,
    this.leading,
  });

  final String storageKey;
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
    child: ExpansionTile(
      key: PageStorageKey(storageKey),
      expansionAnimationStyle: _expansion(context),
      onExpansionChanged: (_) => Haptics.tap(),
      tilePadding: EdgeInsets.zero,
      minTileHeight: 56,
      visualDensity: VisualDensity.standard,
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      leading: leading,
      title: Text(title),
      // Set here because an ExpansionTile recolours an unstyled subtitle.
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
      children: children,
    ),
  );
}

AnimationStyle _expansion(BuildContext context) => AnimationStyle(
  duration: Motion.scaled(context, Motion.transition),
  curve: Motion.transitionCurve,
);
