import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/experiment_run.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/experiment_service.dart';
import 'package:ring_companion/domain/services/movement_goal_service.dart';
import 'package:ring_companion/domain/services/score_engine.dart';
import 'package:ring_companion/domain/services/workout_classifier.dart';
import 'package:ring_companion/domain/services/workout_features.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';

void main() {
  final today = DateTime(2026, 10, 15);
  DailyScore readiness(int value, {DateTime? date}) => DailyScore(
    kind: ScoreKind.readiness,
    date: date ?? today,
    value: value,
    contributors: const [],
    availability: ScoreAvailability.ready,
  );
  test('Goals stay bounded and stale readiness cannot change the target', () {
    const s = MovementGoalService();
    expect(
      s.suggest(chosenGoal: 8000, now: today, readiness: readiness(90)).steps,
      8800,
    );
    expect(
      s.suggest(chosenGoal: 8000, now: today, readiness: readiness(50)).steps,
      6400,
    );
    expect(
      s
          .suggest(
            chosenGoal: 8000,
            now: today,
            readiness: readiness(50, date: DateTime(2026, 10, 1)),
          )
          .steps,
      8000,
    );
    expect(
      s.suggest(chosenGoal: 8000, now: today, restMode: true).steps,
      isNull,
    );
    expect(
      const ScoreEngine()
          .activityScore(
            today: DailyMetrics(date: today),
            recent: [],
            profile: const UserProfile(),
            restMode: true,
          )
          .isReady,
      isFalse,
    );
  });
  test('Coarse workouts cannot be given unsupported sport labels', () {
    final guess = const WorkoutClassifier().classify(
      const WorkoutFeatures({
        Feature.duration: 60,
        Feature.cadence: 35,
        Feature.meanIntensity: .65,
        Feature.heartRateSamples: 4,
      }),
      [],
    );
    expect([
      WorkoutKind.walk,
      WorkoutKind.brisk,
      WorkoutKind.run,
      WorkoutKind.other,
    ], contains(guess.kind));
  });
  test(
    'Experiment aligns habit days with subsequent sleep, deduplicates and gates conclusions',
    () {
      final start = DateTime(2026, 10, 15);
      final run = ExperimentRun(
        id: 'a',
        habit: 'Regular wake time',
        metric: BaselineMetric.sleepDuration,
        start: start,
        adherentDays: [
          for (var i = 0; i < 14; i++)
            DateTime(2026, 10, 15 + i).toIso8601String(),
        ],
      );
      final history = List.generate(28, (i) {
        final day = DateTime(2026, 10, 2 + i);
        final minutes = day.isAfter(start) ? 480 : 420;
        final bed = DateTime(day.year, day.month, day.day - 1, 23);
        return DailyMetrics(
          date: day,
          sleep: SleepSession(
            start: bed,
            end: bed.add(Duration(minutes: minutes)),
            segments: [
              SleepSegment(
                start: bed,
                stage: SleepStage.light,
                minutes: minutes,
              ),
            ],
          ),
        );
      });
      final result = ExperimentService.evaluate(run, [
        ...history,
        history.first,
      ], now: run.end);
      expect(result.baselineCount, 14);
      expect(result.habitCount, 14);
      expect(result.difference, 60);
      expect(result.canCompare, isTrue);
      expect(
        ExperimentService.evaluate(
          run,
          history.take(3).toList(),
          now: run.end,
        ).canCompare,
        isFalse,
      );
      expect(
        ExperimentService.evaluate(
          run,
          history,
          now: start.add(const Duration(days: 7)),
        ).canCompare,
        isFalse,
      );
    },
  );
  test(
    'Experiment outcome is fixed, adherence and stopped state persist',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final service = ExperimentService(db);
      final run = ExperimentRun(
        id: 'a',
        habit: 'Regular wake time',
        metric: BaselineMetric.sleepDuration,
        start: today,
      );
      await service.save(run);
      await service.markDay(run, today, true);
      final stored = (await service.runs()).single;
      expect(stored.adherentDays.length, 1);
      await expectLater(
        service.save(
          ExperimentRun(
            id: 'a',
            habit: run.habit,
            metric: BaselineMetric.hrv,
            start: today,
          ),
        ),
        throwsArgumentError,
      );
      await service.stop(stored);
      expect((await service.runs()).single.stopped, isTrue);
    },
  );
  test('Dismissed detected workouts remain dismissed after re-sync', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final workout = DetectedWorkout(
      start: today.add(const Duration(hours: 10)),
      end: today.add(const Duration(hours: 11)),
      kind: WorkoutKind.walk,
      steps: 4000,
      calories: 150,
    );
    await db.replaceWorkoutsForDay(today, [workout]);
    await db.dismissWorkout(workout.start);
    await db.replaceWorkoutsForDay(today, [workout]);
    expect(await db.workoutsForDay(today), isEmpty);
  });
}
