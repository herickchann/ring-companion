import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/entrance.dart';
import 'package:ring_companion/core/widgets/workout_icon.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';

/// The same activity choices before, during and after a workout. Cards grow
/// with text; selection is communicated by a check as well as the accent.
class WorkoutKindCards extends StatelessWidget {
  const WorkoutKindCards({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    this.allowClear = true,
  });

  final WorkoutKind? selected;
  final ValueChanged<WorkoutKind?> onChanged;
  final bool enabled;
  final bool allowClear;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns =
          constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3
          ? 1
          : constraints.maxWidth >= 650
          ? 3
          : 2;
      final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
      return BackdropGroup(
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < WorkoutKind.pickerOrder.length; i++)
              SizedBox(
                width: width,
                child: Entrance(
                  key: ValueKey(WorkoutKind.pickerOrder[i]),
                  delay: Duration(milliseconds: i * 20),
                  rise: 5,
                  child: _KindCard(
                    kind: WorkoutKind.pickerOrder[i],
                    selected: selected == WorkoutKind.pickerOrder[i],
                    onTap: !enabled
                        ? null
                        : () {
                            Haptics.tap();
                            final kind = WorkoutKind.pickerOrder[i];
                            onChanged(
                              allowClear && selected == kind ? null : kind,
                            );
                          },
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _KindCard extends StatefulWidget {
  const _KindCard({required this.kind, required this.selected, this.onTap});
  final WorkoutKind kind;
  final bool selected;
  final VoidCallback? onTap;

  @override
  State<_KindCard> createState() => _KindCardState();
}

class _KindCardState extends State<_KindCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = colors.activity;
    final selected = widget.selected;
    final radius = BorderRadius.circular(20);
    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedScale(
        scale: _pressed && widget.onTap != null ? 0.97 : 1,
        duration: Motion.scaled(context, Motion.quick),
        curve: Motion.drawCurve,
        child: GlassSurface(
          radius: 20,
          accent: selected ? accent : null,
          glow: selected,
          child: Material(
            type: MaterialType.transparency,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: Motion.scaled(context, Motion.quick),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: selected
                              ? accent.withValues(alpha: 0.14)
                              : colors.surfaceRaised,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          widget.kind.icon,
                          size: 21,
                          color: selected ? accent : colors.inkMuted,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.kind.label,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: selected ? colors.ink : colors.inkMuted,
                              ),
                        ),
                      ),
                      if (selected) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: accent,
                        ),
                      ],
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

/// Quiet surface shared by the elapsed-time and live-metric cards.
class WorkoutSurface extends StatelessWidget {
  const WorkoutSurface({super.key, required this.child, this.accent});
  final Widget child;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      accent: accent,
      glow: accent != null,
      padding: AppTheme.cardPadding,
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}
