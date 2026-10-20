import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';

class InsightCard extends ConsumerWidget {
  const InsightCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insight = ref.watch(dailyInsightProvider).value;
    if (insight == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                insight.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(insight.detail),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => context.push(insight.route),
                    child: Text(insight.action),
                  ),
                  TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Why this suggestion?'),
                        content: SingleChildScrollView(
                          child: Text(
                            insight.evidence.entries
                                .map((e) => '${e.key}: ${e.value}')
                                .join('\n'),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                    child: const Text('Why?'),
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(appDatabaseProvider)
                        .putDocument('insight-feedback:${insight.id}', {
                          'snoozeUntil': DateTime.now()
                              .add(const Duration(hours: 2))
                              .toUtc()
                              .toIso8601String(),
                          'evidence': insight.evidence,
                        }),
                    child: const Text('Later'),
                  ),
                  TextButton(
                    onPressed: () => ref.read(appDatabaseProvider).putDocument(
                      'insight-feedback:${insight.id}',
                      {'dismissed': true, 'evidence': insight.evidence},
                    ),
                    child: const Text('Dismiss'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
