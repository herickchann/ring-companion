import 'package:flutter/material.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';

/// A single-choice control with a stable, sliding selection surface.
/// Large text switches to rows instead of clipping labels or shrinking type.
class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelectionChanged,
    this.minimumSegmentWidth = 78,
  }) : assert(segments.length > 1),
       assert(selected.length == 1);

  final List<ButtonSegment<T>> segments;
  final Set<T> selected;
  final ValueChanged<Set<T>>? onSelectionChanged;

  /// The width a segment needs before the control switches to rows. Lower it
  /// for short labels.
  final double minimumSegmentWidth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final index = segments.indexWhere(
      (segment) => selected.contains(segment.value),
    );
    final highContrast = MediaQuery.highContrastOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final vertical =
            constraints.maxWidth <
            segments.length * minimumSegmentWidth * scale;
        Widget option(ButtonSegment<T> segment) {
          final active = selected.contains(segment.value);
          final enabled = onSelectionChanged != null && segment.enabled;
          return Semantics(
            selected: active,
            button: true,
            enabled: enabled,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: enabled
                    ? () {
                        if (!active) Haptics.tap();
                        onSelectionChanged!({segment.value});
                      }
                    : null,
                child: AnimatedContainer(
                  duration: Motion.scaled(context, Motion.quick),
                  alignment: Alignment.center,
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: vertical && active
                      ? BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(10),
                        )
                      : null,
                  child: AnimatedDefaultTextStyle(
                    duration: Motion.scaled(context, Motion.quick),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      color: !enabled
                          ? colors.inkFaint
                          : active
                          ? colors.accent
                          : colors.inkMuted,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (segment.icon != null) ...[
                          IconTheme(
                            data: IconThemeData(
                              size: 18,
                              color: active ? colors.accent : colors.inkMuted,
                            ),
                            child: segment.icon!,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: segment.label ?? const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceRaised,
            borderRadius: BorderRadius.circular(14),
            border: highContrast ? Border.all(color: colors.inkMuted) : null,
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: vertical
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: segments.map(option).toList(),
                  )
                : Stack(
                    children: [
                      if (index >= 0)
                        Positioned.fill(
                          child: AnimatedAlign(
                            alignment: AlignmentDirectional(
                              -1 + 2 * index / (segments.length - 1),
                              0,
                            ),
                            duration: Motion.scaled(context, Motion.transition),
                            curve: Motion.drawCurve,
                            child: FractionallySizedBox(
                              widthFactor: 1 / segments.length,
                              heightFactor: 1,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: BorderRadius.circular(10),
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
                            for (final segment in segments)
                              Expanded(child: option(segment)),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
