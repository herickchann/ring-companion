import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/theme/app_theme.dart';

enum _SuggestionOption { about, snooze, hide }

class InsightCard extends ConsumerWidget {
  const InsightCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insight = ref.watch(dailyInsightProvider).value;
    if (insight == null) return const SizedBox.shrink();

    Future<void> select(_SuggestionOption option) async {
      switch (option) {
        case _SuggestionOption.about:
          await showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('About this suggestion'),
              content: SingleChildScrollView(child: Text(insight.explanation)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          );
        case _SuggestionOption.snooze:
        case _SuggestionOption.hide:
          Haptics.tap();
          await ref
              .read(appDatabaseProvider)
              .putDocument('insight-feedback:${insight.id}', {
                if (option == _SuggestionOption.hide) 'dismissed': true,
                if (option == _SuggestionOption.snooze)
                  'snoozeUntil': DateTime.now()
                      .add(const Duration(hours: 2))
                      .toUtc()
                      .toIso8601String(),
                'evidence': insight.evidence,
              });
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: DashboardPanel(
        accent: context.colors.readiness,
        padding: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Suggested next step',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: context.colors.accent,
                      ),
                    ),
                  ),
                  PopupMenuButton<_SuggestionOption>(
                    tooltip: 'Suggestion options',
                    onSelected: select,
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: _SuggestionOption.about,
                        child: Text('Why this suggestion'),
                      ),
                      PopupMenuItem(
                        value: _SuggestionOption.snooze,
                        child: Text('Hide for 2 hours'),
                      ),
                      PopupMenuItem(
                        value: _SuggestionOption.hide,
                        child: Text('Hide for today'),
                      ),
                    ],
                  ),
                ],
              ),
              Text(
                insight.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                insight.detail,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.colors.inkMuted,
                ),
              ),
              TextButton.icon(
                style: AppTheme.inlineAction,
                onPressed: () => context.push(insight.route),
                icon: const Icon(Icons.arrow_forward, size: 18),
                iconAlignment: IconAlignment.end,
                label: Text(insight.action),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
