import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:flutter/material.dart';

/// Related settings under one heading, separated by hairlines.
///
/// The alternative — and what the Ring screen used to do — is a separate card
/// per control. Eight stacked cards of equal weight read as eight unrelated
/// decisions; one ruled run reads as one subject with several knobs, which is
/// what it actually is. There is no surface under them: the rows start at the
/// page gutter, so a setting's label lines up with the title of the group it
/// belongs to.
class SettingGroup extends StatelessWidget {
  const SettingGroup({
    super.key,
    required this.title,
    required this.children,
    this.footer,
    this.showHeading = true,
  });

  final String title;
  final bool showHeading;
  final List<Widget> children;

  /// Explanation that belongs to the group rather than to any one row.
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(Divider(height: 1, thickness: 1, color: colors.line));
      }
      rows.add(children[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeading) SectionHeader(title),
        Column(mainAxisSize: MainAxisSize.min, children: rows),
        if (footer != null) ...[
          const SizedBox(height: 4),
          Text(
            footer!,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.inkFaint),
          ),
        ],
      ],
    );
  }
}

/// One line in a [SettingGroup].
class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.icon,
    this.destructive = false,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;

  /// The current setting, shown at the end of the row.
  final String? value;

  final Widget? trailing;
  final VoidCallback? onTap;
  final IconData? icon;

  /// Destructive rows carry the alert colour on their label, not on a
  /// full-width red button — the weight should match the risk, and most of
  /// these are recoverable.
  final bool destructive;

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final tint = destructive ? colors.alert : colors.ink;
    final muted = !enabled;

    return Semantics(
      button: onTap != null && trailing == null,
      child: RowInkWell(
        onTap: enabled && onTap != null
            ? () {
                Haptics.tap();
                onTap!();
              }
            : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: AppTheme.rowPadding,
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 20,
                  color: destructive ? colors.alert : colors.inkMuted,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: muted ? colors.inkFaint : tint,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 12),
                Flexible(
                  fit: FlexFit.tight,
                  child: Text(
                    value!,
                    textAlign: TextAlign.right,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.inkMuted,
                    ),
                  ),
                ),
              ],
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ] else if (onTap != null && value == null) ...[
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 20, color: colors.inkFaint),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Ink that reaches past the sides of the row and stops short of its top and
/// bottom, so a press never cuts against the label or the line above it. The
/// row keeps its own size and alignment.
class RowInkWell extends InkWell {
  const RowInkWell({super.key, super.onTap, super.child})
    : super(borderRadius: const BorderRadius.all(Radius.circular(12)));

  static const _bleed = 10.0;
  static const _inset = 4.0;

  @override
  RectCallback getRectCallback(RenderBox referenceBox) =>
      () => Rect.fromLTRB(
        -_bleed,
        _inset,
        referenceBox.size.width + _bleed,
        referenceBox.size.height - _inset,
      );
}

/// A [SettingRow] whose trailing control is a switch, with the whole row as
/// the hit target.
class SettingSwitch extends StatelessWidget {
  const SettingSwitch({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SettingRow(
      title: title,
      subtitle: subtitle,
      icon: icon,
      enabled: enabled,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      trailing: Switch(
        // The row is the touch target, so the switch adds no height of its own.
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        value: value,
        onChanged: enabled && onChanged != null
            ? (next) {
                Haptics.tap();
                onChanged!(next);
              }
            : null,
      ),
    );
  }
}
