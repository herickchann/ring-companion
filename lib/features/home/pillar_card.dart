import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/ring_glyph.dart';
import 'package:flutter/material.dart';

/// One of the ring's three jobs on Today: a name, one figure, one line on
/// what it means, and one small picture of it.
///
/// That is the whole budget. Everything else about the pillar is on the page
/// the card opens, so the card never has to choose which of a dozen readings
/// deserves the space.
class PillarCard extends StatefulWidget {
  const PillarCard({
    super.key,
    required this.glyph,
    required this.label,
    required this.color,
    required this.figure,
    required this.caption,
    required this.onTap,
    this.visual,
    this.action,
    this.compact = false,
  });

  final RingGlyphKind glyph;
  final String label;
  final Color color;
  final Widget figure;
  final String caption;
  final VoidCallback onTap;

  /// A stage strip, a trace, a goal bar. Omitted when there is nothing to
  /// draw, rather than drawn empty.
  final Widget? visual;
  final Widget? action;
  final bool compact;

  @override
  State<PillarCard> createState() => _PillarCardState();
}

class _PillarCardState extends State<PillarCard> {
  bool _pressed = false;
  static const _radius = BorderRadius.all(Radius.circular(AppTheme.cardRadius));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    return AnimatedScale(
      scale: _pressed ? 0.985 : 1,
      duration: Motion.scaled(context, Motion.scrub),
      curve: Motion.drawCurve,
      child: Semantics(
        button: true,
        child: GlassSurface(
          accent: null,
          child: Material(
            color: Colors.transparent,
            shape: const RoundedRectangleBorder(borderRadius: _radius),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onHighlightChanged: (value) => setState(() => _pressed = value),
              onTap: () {
                Haptics.tap();
                widget.onTap();
              },
              child: Padding(
                padding: widget.compact
                    ? const EdgeInsets.all(16)
                    : AppTheme.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconTheme(
                          data: IconThemeData(color: widget.color, size: 16),
                          child: RingGlyph(widget.glyph, selected: true),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.label,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: 13,
                              color: colors.ink,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 20,
                          color: colors.inkFaint,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    widget.figure,
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Text(
                        widget.caption,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.inkMuted,
                          height: 1.35,
                        ),
                      ),
                    ),
                    if (widget.visual != null) ...[
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: widget.visual,
                      ),
                    ],
                    if (widget.action != null) ...[
                      const SizedBox(height: 4),
                      widget.action!,
                    ],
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
