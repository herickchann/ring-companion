import 'dart:convert';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/experiment_run.dart';
import 'package:ring_companion/domain/services/robust_stats.dart';

class ExperimentResult {
  const ExperimentResult({
    required this.baselineCount,
    required this.habitCount,
    required this.adherentCount,
    required this.canCompare,
    required this.message,
    this.baselineMean,
    this.habitMean,
    this.confoundedDays = 0,
  });
  final int baselineCount, habitCount, adherentCount, confoundedDays;
  final bool canCompare;
  final String message;
  final double? baselineMean, habitMean;
  double? get difference => baselineMean == null || habitMean == null
      ? null
      : habitMean! - baselineMean!;
}

class ExperimentService {
  const ExperimentService(this.database);
  final AppDatabase database;
  Future<List<ExperimentRun>> runs() async {
    final results = <ExperimentRun>[];
    for (final row in await database.documentsWithPrefix('experiment:')) {
      try {
        results.add(
          ExperimentRun.fromJson(
            (jsonDecode(row.payload) as Map).cast<String, dynamic>(),
          ),
        );
      } on Object {
        /* Preserve unknown versions. */
      }
    }
    results.sort((a, b) => b.start.compareTo(a.start));
    return results;
  }

  Future<void> save(ExperimentRun run) async {
    if (![
      BaselineMetric.sleepDuration,
      BaselineMetric.restingHeartRate,
      BaselineMetric.hrv,
    ].contains(run.metric)) {
      throw ArgumentError('Unsupported primary outcome.');
    }
    if (run.durationDays != 14 || run.baselineDays != 14) {
      throw ArgumentError('Use a 14-day baseline and habit period.');
    }
    final previous = await database.document('experiment:${run.id}');
    if (previous != null &&
        (previous['habit'] != run.habit ||
            previous['metric'] != run.metric ||
            previous['start'] != run.start.toIso8601String())) {
      throw ArgumentError(
        'The original hypothesis and outcome are fixed after starting.',
      );
    }
    await database.putDocument('experiment:${run.id}', run.toJson());
  }

  Future<void> markDay(ExperimentRun run, DateTime day, bool done) async {
    final date = startOfDay(day);
    if (date.isBefore(run.start) || !date.isBefore(run.end)) {
      throw ArgumentError('This day is outside the habit period.');
    }
    await database.transaction(() async {
      final stored = await database.document('experiment:${run.id}');
      final current = stored == null ? run : ExperimentRun.fromJson(stored);
      if (current.stopped) throw ArgumentError('This experiment has stopped.');
      final marked = current.adherentDays.toSet();
      final key = date.toIso8601String();
      if (done) {
        marked.add(key);
      } else {
        marked.remove(key);
      }
      await save(
        ExperimentRun(
          id: current.id,
          habit: current.habit,
          metric: current.metric,
          start: current.start,
          durationDays: current.durationDays,
          baselineDays: current.baselineDays,
          adherentDays: marked.toList(),
          stopped: current.stopped,
        ),
      );
    });
  }

  Future<void> stop(ExperimentRun run) => save(
    ExperimentRun(
      id: run.id,
      habit: run.habit,
      metric: run.metric,
      start: run.start,
      durationDays: run.durationDays,
      baselineDays: run.baselineDays,
      adherentDays: run.adherentDays,
      stopped: true,
    ),
  );

  static ExperimentResult evaluate(
    ExperimentRun run,
    List<DailyMetrics> history, {
    required DateTime now,
    Set<DateTime> confoundedDays = const {},
  }) {
    final baselineStart = DateTime(
      run.start.year,
      run.start.month,
      run.start.day - run.baselineDays,
    );
    final byDay = <DateTime, double>{};
    for (final d in history) {
      final value = d.metric(run.metric);
      if (run.metric == BaselineMetric.sleepDuration &&
          d.sleep?.isUsable != true) {
        continue;
      }
      if (value != null && value.isFinite && !d.date.isAfter(now)) {
        byDay[startOfDay(d.date)] = value;
      }
    }
    final baseline = <double>[], habit = <double>[];
    var confounded = 0;
    for (final entry in byDay.entries) {
      if (entry.key.isBefore(
            DateTime(
              baselineStart.year,
              baselineStart.month,
              baselineStart.day + 1,
            ),
          ) ||
          entry.key.isAfter(run.end)) {
        continue;
      }
      if (confoundedDays.contains(entry.key)) {
        confounded++;
        continue;
      }
      // A night belongs to its wake date. The first habit day influences the
      // following night's outcome, not the already-finished enrollment night.
      if (!entry.key.isAfter(run.start)) {
        baseline.add(entry.value);
      } else {
        final behaviorDay = DateTime(
          entry.key.year,
          entry.key.month,
          entry.key.day - 1,
        ).toIso8601String();
        if (run.adherentDays.contains(behaviorDay)) habit.add(entry.value);
      }
    }
    final enough = baseline.length >= 7 && habit.length >= 7;
    final complete = !startOfDay(now).isBefore(run.end);
    final comparable = enough && complete && !run.stopped;
    return ExperimentResult(
      baselineCount: baseline.length,
      habitCount: habit.length,
      adherentCount: run.adherentDays.toSet().length,
      canCompare: comparable,
      baselineMean: RobustStats.mean(baseline),
      habitMean: RobustStats.mean(habit),
      confoundedDays: confounded,
      message: run.stopped
          ? 'Stopped. No success conclusion is drawn.'
          : !complete
          ? 'In progress. Keep logging the habit; results wait until the period ends.'
          : !enough
          ? 'Insufficient data: at least 7 usable baseline and 7 adherent outcome days are needed.'
          : 'Observed association only. Routine changes, time trends and other factors can explain a difference; this is not proof of cause.',
    );
  }
}
