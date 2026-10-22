import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/ring_glyph.dart';
import 'package:flutter/material.dart';

/// One of the ring's three jobs on Today: a name, one figure, one line on
/// what it means, and one small picture of it.
///
/// That is the whole budget. Everything else about the pillar is on the page
/// the card opens, so the card never has to choose which of a dozen readings
/// deserves the space.
class PillarCard extends StatelessWidget {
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

  static const _radius = BorderRadius.all(Radius.circular(24));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      child: GlassSurface(
        accent: color,
        child: Material(
          color: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: _radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Haptics.tap();
              onTap();
            },
            child: Padding(
              padding: compact
                  ? const EdgeInsets.all(16)
                  : const EdgeInsets.fromLTRB(20, 18, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconTheme(
                        data: IconThemeData(color: color, size: 16),
                        child: RingGlyph(glyph, selected: true),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          label.toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11.5,
                            color: color,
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
                  const SizedBox(height: 12),
                  figure,
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text(
                      caption,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.inkMuted,
                        height: 1.35,
                      ),
                    ),
                  ),
                  if (visual != null) ...[
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: visual,
                    ),
                  ],
                  if (action != null) ...[const SizedBox(height: 8), action!],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
