import 'package:flutter/material.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';

/// A compact dock with one continuous selection highlight. Equal-width tabs
/// keep their touch targets still while the highlight moves underneath them.
class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  }) : assert(destinations.length > 1),
       assert(selectedIndex >= 0 && selectedIndex < destinations.length);

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<NavigationDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final highContrast = MediaQuery.highContrastOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(24);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: highContrast
                  ? null
                  : [
                      BoxShadow(
                        color: context.shadowInk.withValues(
                          alpha: dark ? 0.32 : 0.12,
                        ),
                        blurRadius: 18,
                        offset: const Offset(0, 5),
                      ),
                    ],
            ),
            child: Material(
              color: dark ? colors.surfaceRaised : colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(
                  color: highContrast ? colors.inkMuted : colors.lineStrong,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedAlign(
                        alignment: AlignmentDirectional(
                          -1 + 2 * selectedIndex / (destinations.length - 1),
                          0,
                        ),
                        duration: Motion.scaled(context, Motion.quick),
                        curve: Motion.drawCurve,
                        child: FractionallySizedBox(
                          widthFactor: 1 / destinations.length,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color.alphaBlend(
                                colors.accent.withValues(
                                  alpha: highContrast
                                      ? 0.25
                                      : dark
                                      ? 0.16
                                      : 0.12,
                                ),
                                colors.surfaceRaised,
                              ),
                              borderRadius: BorderRadius.circular(19),
                              border: highContrast
                                  ? Border.all(color: colors.accent)
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (
                            var index = 0;
                            index < destinations.length;
                            index++
                          )
                            Expanded(
                              child: _DockTab(
                                destination: destinations[index],
                                selected: selectedIndex == index,
                                onTap: () => onDestinationSelected(index),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockTab extends StatefulWidget {
  const _DockTab({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final NavigationDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_DockTab> createState() => _DockTabState();
}

class _DockTabState extends State<_DockTab> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final highContrast = MediaQuery.highContrastOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // The selected label uses the interface accent, independent of metrics.
    final selectedInk = highContrast
        ? colors.ink
        : dark
        ? colors.accent
        : Color.alphaBlend(colors.ink.withValues(alpha: 0.25), colors.accent);
    final ink = widget.selected ? selectedInk : colors.inkMuted;
    final duration = Motion.scaled(context, Motion.quick);

    return Semantics(
      button: true,
      selected: widget.selected,
      hint: widget.destination.tooltip,
      child: Tooltip(
        message: widget.destination.tooltip ?? widget.destination.label,
        excludeFromSemantics: true,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (pressed) => setState(() => _pressed = pressed),
          onFocusChange: (focused) => setState(() => _focused = focused),
          borderRadius: BorderRadius.circular(19),
          splashFactory: NoSplash.splashFactory,
          hoverColor: colors.accent.withValues(alpha: 0.06),
          focusColor: colors.accent.withValues(alpha: 0.14),
          highlightColor: colors.accent.withValues(alpha: 0.08),
          child: AnimatedContainer(
            duration: duration,
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              border: _focused ? Border.all(color: ink, width: 2) : null,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
                child: AnimatedScale(
                  scale: _pressed ? 0.95 : 1,
                  duration: Motion.scaled(context, Motion.scrub),
                  curve: Motion.drawCurve,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ExcludeSemantics(
                        child: IconTheme(
                          data: IconThemeData(color: ink, size: 22),
                          child: widget.selected
                              ? widget.destination.selectedIcon ??
                                    widget.destination.icon
                              : widget.destination.icon,
                        ),
                      ),
                      const SizedBox(height: 5),
                      AnimatedDefaultTextStyle(
                        duration: duration,
                        curve: Motion.drawCurve,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelMedium!
                            .copyWith(
                              fontSize: 11,
                              height: 1.2,
                              fontWeight: widget.selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: ink,
                              letterSpacing: 0,
                            ),
                        child: Text(widget.destination.label),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
