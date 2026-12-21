import 'package:ring_companion/core/widgets/health_loading.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/day_tag.dart';
import 'package:ring_companion/domain/models/experiment_run.dart';
import 'package:ring_companion/domain/services/experiment_service.dart';

final experimentResultProvider =
    FutureProvider.family<ExperimentResult, String>((ref, id) async {
      ref.watch(minuteClockProvider);
      final runs = await ref.watch(experimentRunsProvider.future);
      final run = runs.firstWhere((r) => r.id == id);
      final history = await ref
          .watch(metricsRepositoryProvider)
          .history(days: 29, endingAt: run.end);
      final db = ref.watch(appDatabaseProvider);
      final excluded = <DateTime>{};
      for (final kind in [DayTagKind.unwell, DayTagKind.travel]) {
        for (final day in await db.daysTagged(
          kind.id,
          DateTime(run.start.year, run.start.month, run.start.day - 15),
          endOfDay(run.end),
        )) {
          excluded.add(day);
          excluded.add(DateTime(day.year, day.month, day.day + 1));
        }
      }
      return ExperimentService.evaluate(
        run,
        history,
        now: DateTime.now(),
        confoundedDays: excluded,
      );
    });

class ExperimentsScreen extends ConsumerWidget {
  const ExperimentsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runsAsync = ref.watch(experimentRunsProvider);
    final runs = runsAsync.value ?? [];
    final today = ref.watch(todayDateProvider);
    final active = runs.any((r) => !r.stopped && today.isBefore(r.end));
    Future<void> start() async {
      var habit = 'Earlier caffeine cutoff';
      var metric = BaselineMetric.sleepDuration;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Try one habit for 14 days'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'We’ll compare your last 14 nights with the nights after you follow this habit. Pick one thing to measure.',
                  ),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: habit,
                    items: const [
                      DropdownMenuItem(
                        value: 'Earlier caffeine cutoff',
                        child: Text('Earlier caffeine cutoff'),
                      ),
                      DropdownMenuItem(
                        value: 'Regular wake time',
                        child: Text('Regular wake time'),
                      ),
                    ],
                    onChanged: (v) => setState(() => habit = v!),
                  ),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: metric,
                    items: const [
                      DropdownMenuItem(
                        value: BaselineMetric.sleepDuration,
                        child: Text('Sleep duration'),
                      ),
                      DropdownMenuItem(
                        value: BaselineMetric.restingHeartRate,
                        child: Text('Resting heart rate'),
                      ),
                      DropdownMenuItem(
                        value: BaselineMetric.hrv,
                        child: Text('Heart rate variability'),
                      ),
                    ],
                    onChanged: (v) => setState(() => metric = v!),
                  ),
                  const Text(
                    'Keep the rest of your routine steady. Tag travel and sick days so they’re left out.',
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Start'),
              ),
            ],
          ),
        ),
      );
      if (confirmed == true) {
        await ref
            .read(experimentServiceProvider)
            .save(
              ExperimentRun(
                id: DateTime.now().microsecondsSinceEpoch.toString(),
                habit: habit,
                metric: metric,
                start: today,
              ),
            );
      }
    }

    return DetailScreen(
      title: 'Personal experiments',
      children: [
        DataStatus(
          value: runsAsync,
          label: 'experiments',
          onRetry: () => ref.invalidate(experimentRunsProvider),
        ),
        if (runsAsync.hasValue) ...[
          FilledButton(
            onPressed: active || !runsAsync.hasValue ? null : start,
            child: Text(
              active
                  ? 'An experiment is already running'
                  : 'Start an experiment',
            ),
          ),
          if (runs.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text(
                'Try a steady wake time or an earlier last coffee. Log it each day, and you’ll need at least 7 days to see a result.',
              ),
            ),
          for (final run in runs)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: DashboardPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      run.habit,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Measuring: ${BaselineMetric.labelOf(run.metric)}\n${run.start.toString().split(' ').first} – ${run.end.toString().split(' ').first}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (!run.stopped &&
                        !today.isBefore(run.start) &&
                        today.isBefore(run.end)) ...[
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('I followed the habit today'),
                        value: run.adherentDays.contains(
                          today.toIso8601String(),
                        ),
                        onChanged: (v) => ref
                            .read(experimentServiceProvider)
                            .markDay(run, today, v ?? false),
                      ),
                      TextButton(
                        style: AppTheme.inlineAction,
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: today,
                            firstDate: run.start,
                            lastDate: today,
                          );
                          if (date != null) {
                            await ref
                                .read(experimentServiceProvider)
                                .markDay(
                                  run,
                                  date,
                                  !run.adherentDays.contains(
                                    date.toIso8601String(),
                                  ),
                                );
                          }
                        },
                        child: const Text('Correct another day'),
                      ),
                      TextButton(
                        style: AppTheme.inlineAction,
                        onPressed: () =>
                            ref.read(experimentServiceProvider).stop(run),
                        child: const Text('Stop experiment'),
                      ),
                    ],
                    const SizedBox(height: 12),
                    ref
                        .watch(experimentResultProvider(run.id))
                        .when(
                          data: (r) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.message),
                              const SizedBox(height: 4),
                              Text(
                                '${r.baselineCount} nights before · ${r.habitCount} nights after · ${r.adherentCount} days followed · ${r.confoundedDays} left out',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              if (r.canCompare)
                                Text(
                                  'Average before ${r.baselineMean!.toStringAsFixed(1)} → after ${r.habitMean!.toStringAsFixed(1)}\nDifference ${r.difference! >= 0 ? '+' : ''}${r.difference!.toStringAsFixed(1)} ${run.metric == BaselineMetric.sleepDuration
                                      ? 'min'
                                      : run.metric == BaselineMetric.hrv
                                      ? 'units'
                                      : 'bpm'}',
                                ),
                            ],
                          ),
                          loading: () =>
                              const Center(child: HealthLoading(size: 32)),
                          error: (_, _) => const Text(
                            'Could not load the comparison. Your experiment is still saved.',
                          ),
                        ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
