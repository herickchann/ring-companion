import 'package:flutter/material.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';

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
          childrenPadding: const EdgeInsets.all(16),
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
class DisclosureRow extends StatefulWidget {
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
  State<DisclosureRow> createState() => _DisclosureRowState();
}

class _DisclosureRowState extends State<DisclosureRow> {
  final _controller = ExpansibleController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    Haptics.tap();
    _controller.isExpanded ? _controller.collapse() : _controller.expand();
  }

  @override
  Widget build(BuildContext context) => Expansible(
    key: PageStorageKey(widget.storageKey),
    controller: _controller,
    animationStyle: _expansion(context),
    maintainState: false,
    headerBuilder: _header,
    bodyBuilder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widget.children,
    ),
  );

  Widget _header(BuildContext context, Animation<double> animation) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      expanded: _controller.isExpanded,
      child: RowInkWell(
        onTap: _toggle,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: AppTheme.rowPadding,
          child: Row(
            children: [
              if (widget.leading != null) ...[
                widget.leading!,
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: colors.ink,
                      ),
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(widget.subtitle!, style: text.bodySmall),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              RotationTransition(
                turns: animation.drive(Tween(begin: 0, end: 0.5)),
                child: Icon(
                  Icons.expand_more,
                  color: Color.lerp(
                    colors.inkMuted,
                    colors.accent,
                    animation.value,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

AnimationStyle _expansion(BuildContext context) => AnimationStyle(
  duration: Motion.scaled(context, Motion.transition),
  curve: Motion.transitionCurve,
);
