import 'package:flutter/material.dart';

/// Consistent top-level identity without a second oversized app bar.
class PageHeading extends StatelessWidget {
  const PageHeading(this.title, {super.key, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (subtitle != null) ...[
          Text(subtitle!, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
        ],
        Text(title, style: theme.textTheme.headlineLarge),
      ],
    );
    // Beside large text, the actions would squeeze the title into breaking
    // mid-word.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 20),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading,
                if (trailing != null) ...[
                  const SizedBox(height: 12),
                  trailing!,
                ],
              ],
            )
          : Row(
              children: [
                Expanded(child: heading),
                if (trailing != null) ...[const SizedBox(width: 12), trailing!],
              ],
            ),
    );
  }
}
