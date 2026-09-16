import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// The head of a section: a rule, a sentence-case title, and whatever the
/// single most useful number about that section is, set on the same line.
///
/// This replaced the tracked-out 11pt capitals that used to head every block.
/// Those read as field labels — correct for the word above a figure, wrong
/// for the title of a passage — and at that size they could not carry a
/// summary value beside them, so every section needed a card to hold one.
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.trailing,
    this.subtitle,
    this.rule = true,
    this.onTap,
  });

  final String title;

  /// Set on the title's baseline, right-aligned. The section's headline
  /// figure, not a caption.
  final Widget? trailing;

  /// One line under the title, when the title alone would be cryptic.
  final String? subtitle;

  /// The hairline above. Off for the first section of a page, where there is
  /// nothing above to divide it from.
  final bool rule;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    final head = Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        // Expanded rather than Flexible-plus-Spacer: both of those are flex
        // children of the same Row, so a long title would be held to half the
        // width and ellipsised while empty space sat beside it.
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleLarge,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (trailing != null)
          DefaultTextStyle.merge(
            style: theme.textTheme.bodySmall!,
            child: trailing!,
          ),
        if (onTap != null) ...[
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, size: 19, color: colors.inkFaint),
        ],
      ],
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (rule) ...[
          Divider(height: 1, thickness: 1, color: colors.lineStrong),
          const SizedBox(height: 18),
        ],
        head,
        if (subtitle != null) ...[
          const SizedBox(height: 5),
          Text(subtitle!, style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 16),
      ],
    );

    if (onTap == null) return body;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: body,
    );
  }
}

/// A hairline, for separating rows inside a list that is not a card.
class Rule extends StatelessWidget {
  const Rule({super.key, this.indent = 0});

  final double indent;

  @override
  Widget build(BuildContext context) => Divider(
        height: 1,
        thickness: 1,
        indent: indent,
        color: context.colors.line,
      );
}

/// What a screen shows when it has nothing to show. Always says what to do,
/// never just "no data".
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    // Left-aligned and unboxed. An empty state in a bordered card announces
    // the absence as loudly as a reading would have been announced; set as a
    // short passage, it says what is missing and moves on.
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: colors.inkFaint),
          const SizedBox(height: 14),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.inkMuted,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.inkFaint,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 18),
            action!,
          ],
        ],
      ),
    );
  }
}

/// A short passage that is a conclusion or a warning rather than a reading,
/// marked by an accent rule down its left edge.
///
/// This is what replaced the tinted, bordered, drop-shadowed card these used
/// to be drawn as. On a page whose sections are separated by rules and air, a
/// floating tinted box is the loudest thing on screen regardless of how
/// important its sentence is; a rule beside the text says "this one is
/// different" at exactly the volume the sentence deserves.
class Notice extends StatelessWidget {
  const Notice({
    super.key,
    required this.message,
    required this.accent,
    this.icon,
    this.emphasis = false,
  });

  final String message;
  final Color accent;
  final IconData? icon;

  /// Sets the passage a step larger. For the one sentence on a screen that
  /// the whole screen exists to deliver.
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // IntrinsicHeight so the rule runs the height of the passage beside it.
    // A stretched Row inside a scrolling list is given an unbounded height to
    // stretch into, which asserts; measuring the text first is what gives the
    // cross axis something finite to fill.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 2,
            margin: const EdgeInsets.only(right: 16, top: 2, bottom: 2),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          if (icon != null)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 11),
              child: Icon(icon, size: 17, color: accent),
            ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                message,
                style: emphasis
                    ? theme.textTheme.bodyLarge?.copyWith(
                        fontSize: 16.5,
                        height: 1.5,
                        letterSpacing: -0.1,
                      )
                    : theme.textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
