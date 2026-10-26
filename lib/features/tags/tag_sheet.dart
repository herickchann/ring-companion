import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/day_tag.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Marks a day with what happened on it, so Trends can tell you what it cost.
Future<void> showDayTagSheet(BuildContext context, DateTime date) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _TagSheet(date: date),
  );
}

/// Marks [date] with [kind], or clears the mark if [existing] is it.
Future<void> toggleDayTag(
  WidgetRef ref, {
  required DateTime date,
  required DayTagKind kind,
  DayTagRow? existing,
}) async {
  Haptics.tap();
  final database = ref.read(appDatabaseProvider);
  if (existing != null) {
    await database.deleteTag(existing.id);
  } else {
    // Midday for a past date so the row lands inside the day it marks; the
    // real clock for today, which is the more honest timestamp when one is
    // available.
    final day = startOfDay(date);
    final isToday = day == startOfDay(DateTime.now());
    await database.addTag(
      kind.id,
      at: isToday ? DateTime.now() : day.add(const Duration(hours: 12)),
    );
  }
  ref.read(dataVersionProvider.notifier).state++;
}

class _TagSheet extends ConsumerWidget {
  const _TagSheet({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final rows = ref.watch(tagsProvider(date)).value ?? const <DayTagRow>[];
    final byKind = {for (final row in rows) row.kind: row};

    Future<void> toggle(DayTagKind kind) =>
        toggleDayTag(ref, date: date, kind: kind, existing: byKind[kind.id]);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tag this day', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Once a tag repeats over a few days, Trends compares those days '
              'against the rest of your record and reports the difference.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              children: [
                for (final kind in DayTagKind.values)
                  FilterChip(
                    selected: byKind.containsKey(kind.id),
                    labelStyle: byKind.containsKey(kind.id)
                        ? theme.chipTheme.secondaryLabelStyle
                        : null,
                    onSelected: (_) => toggle(kind),
                    showCheckmark: false,
                    avatar: Icon(
                      kind.icon,
                      size: 16,
                      color: byKind.containsKey(kind.id)
                          ? colors.onAccent
                          : colors.inkMuted,
                    ),
                    label: Text(kind.label),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The day's tags, inline, with the control that sets them.
///
/// Sits low on the Today screen: it is the one block that asks the user for
/// something rather than telling them something, and a page that opens with a
/// request reads as a form.
class DayTagBar extends ConsumerWidget {
  const DayTagBar({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final rows = ref.watch(tagsProvider(date)).value ?? const <DayTagRow>[];
    final kinds = rows
        .map((row) => DayTagKind.byId(row.kind))
        .whereType<DayTagKind>()
        .toList();

    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final kind in kinds)
            Chip(
              avatar: Icon(kind.icon, size: 15, color: colors.inkMuted),
              label: Text(kind.label),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ActionChip(
            avatar: Icon(
              kinds.isEmpty ? Icons.add : Icons.edit_outlined,
              size: 15,
              color: colors.deep,
            ),
            label: Text(
              kinds.isEmpty ? 'Tag this day' : 'Edit',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.deep,
                fontWeight: FontWeight.w600,
              ),
            ),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onPressed: () => showDayTagSheet(context, date),
          ),
        ],
      ),
    );
  }
}
