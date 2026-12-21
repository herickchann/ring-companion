import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/recovery_repository.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/recovery_check_in.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/baseline_engine.dart';
import 'package:ring_companion/domain/services/recovery_alert_policy.dart';
import 'package:ring_companion/domain/services/recovery_evaluation.dart';
import 'package:ring_companion/domain/services/score_engine.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';

void main() {
  final day = DateTime(2026, 10, 28);
  SleepSession sleep(DateTime date, [int minutes = 480]) {
    final end = date.add(const Duration(hours: 7));
    final start = end.subtract(Duration(minutes: minutes));
    return SleepSession(
      start: start,
      end: end,
      segments: [
        SleepSegment(start: start, stage: SleepStage.light, minutes: minutes),
      ],
    );
  }

  DailyMetrics metrics(
    DateTime date, {
    double? hr = 60,
    double? hrv = 40,
    double? temp = 33,
    int minutes = 480,
    int active = 30,
  }) => DailyMetrics(
    date: date,
    sleep: sleep(date, minutes),
    restingHeartRate: hr,
    averageHrv: hrv,
    skinTemperature: temp,
    activeMinutes: active,
  );
  final normal = List.generate(28, (i) => metrics(DateTime(2026, 10, 27 - i)));
  final baselines = const BaselineEngine().computeAll(normal, before: day);
  DailyScore score(
    DailyMetrics today, {
    DailyMetrics? yesterday,
    List<DailyMetrics>? history,
  }) => const ScoreEngine().readinessScore(
    today: today,
    yesterday: yesterday,
    recent: history ?? normal,
    baselines: baselines,
    profile: const UserProfile(),
    nightsRecorded: 28,
    sleep: DailyScore(
      kind: ScoreKind.sleep,
      date: day,
      value: 90,
      contributors: [],
      availability: ScoreAvailability.ready,
    ),
  );

  test(
    'Readiness requires sleep and supported resting heart rate; HRV alone cannot substitute',
    () {
      expect(score(metrics(day, hr: null)).isReady, isFalse);
      expect(
        score(DailyMetrics(date: day, restingHeartRate: 60)).isReady,
        isFalse,
      );
      expect(score(metrics(day, hrv: null, temp: null)).isReady, isTrue);
      expect(
        score(metrics(day, hrv: null, temp: null)).evidence!.missing,
        containsAll(['Ring HRV deviation', 'Skin temperature']),
      );
    },
  );
  test('Quiet yesterday is not a readiness penalty', () {
    expect(
      score(
        metrics(day),
        yesterday: metrics(day.subtract(const Duration(days: 1)), active: 0),
      ).value,
      score(
        metrics(day),
        yesterday: metrics(day.subtract(const Duration(days: 1)), active: 90),
      ).value,
    );
  });
  test(
    'Extreme HRV is not rewarded, small temperature changes do not dominate',
    () {
      final ordinary = score(metrics(day));
      expect(score(metrics(day, hrv: 100)).value, lessThan(ordinary.value));
      expect(score(metrics(day, hrv: 100)).evidence!.notes, isNotEmpty);
      expect(score(metrics(day, temp: 33.1)).value, ordinary.value);
      expect(score(metrics(day, temp: 34)).value, lessThan(ordinary.value));
    },
  );
  test(
    'Short sleep and elevated resting rate lower readiness for distinct reasons',
    () {
      expect(
        score(metrics(day, minutes: 240)).summary,
        contains('short of your sleep goal'),
      );
      expect(
        score(metrics(day, hr: 70)).summary,
        contains('resting heart rate was higher'),
      );
      expect(
        score(metrics(day, hr: 70)).value,
        lessThan(score(metrics(day)).value),
      );
    },
  );
  test(
    'Future and duplicate nights cannot inflate sleep balance or baselines',
    () {
      final duplicate = metrics(DateTime(2026, 10, 27));
      final history = List.filled(10, duplicate);
      expect(
        const BaselineEngine()
            .compute(BaselineMetric.hrv, history, before: day)
            .sampleCount,
        1,
      );
      expect(
        score(
          metrics(day),
          history: [...history, metrics(day.add(const Duration(days: 1)))],
        ).contributors.any((c) => c.label == 'Sleep balance'),
        isFalse,
      );
      final invalid = [
        for (var i = 1; i <= 10; i++)
          metrics(DateTime(2026, 10, i), hrv: double.nan),
      ];
      expect(
        const BaselineEngine()
            .compute(BaselineMetric.hrv, invalid, before: day)
            .isUsable,
        isFalse,
      );
    },
  );
  test(
    'Unwell baseline days are excluded and current day cannot normalize itself',
    () {
      final result = const BaselineEngine().compute(
        BaselineMetric.restingHeartRate,
        [
          ...normal,
          metrics(day, hr: 120),
          metrics(DateTime(2026, 10, 29), hr: 130),
        ],
        before: day,
        skipping: {normal.first.date},
      );
      expect(result.typical, 60);
      expect(result.sampleCount, 27);
    },
  );
  test(
    'Strain needs independent corroboration, not just two cardiac indices',
    () {
      final result = const StrainWatch().assess(
        history: [metrics(day, hr: 70, hrv: 20), ...normal],
        asOf: day,
      );
      expect(result.level, StrainLevel.clear);
      final corroborated = const StrainWatch().assess(
        history: [metrics(day, hr: 70, temp: 34), ...normal],
        asOf: day,
      );
      expect(corroborated.level, StrainLevel.watch);
    },
  );
  test(
    'Stale history, duplicated nights and missing current readings do not establish persistence',
    () {
      final abnormal = metrics(day, hr: 70, temp: 34);
      expect(
        const StrainWatch()
            .assess(history: [abnormal, abnormal, ...normal], asOf: day)
            .streak,
        1,
      );
      expect(
        const StrainWatch().assess(history: normal, asOf: day).level,
        StrainLevel.unknown,
      );
      expect(
        const StrainWatch()
            .assess(history: [metrics(day, temp: null), ...normal], asOf: day)
            .level,
        StrainLevel.unknown,
      );
    },
  );
  test('Missing previously abnormal signal does not establish recovery', () {
    final previous = metrics(DateTime(2026, 10, 27), hrv: 20, temp: 34);
    final before = metrics(DateTime(2026, 10, 26), hrv: 20, temp: 34);
    final result = const StrainWatch().assess(
      history: [metrics(day, hrv: null), previous, before, ...normal.skip(2)],
      asOf: day,
    );
    expect(result.level, StrainLevel.unknown);
  });
  test(
    'Readiness evidence survives storage and previous list encoding remains readable',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.saveScore(score(metrics(day)));
      final stored = (await db.scoreFor(ScoreKind.readiness, day))!;
      expect(stored.algorithm, 'readiness-v4');
      expect(stored.evidence!.toJson(), score(metrics(day)).evidence!.toJson());
      expect(stored.calculatedAt, isNotNull);
      await db.customStatement('UPDATE daily_scores SET contributors = ?', [
        jsonEncode([
          {
            'label': 'Legacy',
            'earned': 1,
            'weight': 1,
            'detail': 'Legacy input',
          },
        ]),
      ]);
      expect(
        (await db.scoreFor(
          ScoreKind.readiness,
          day,
        ))!.contributors.single.label,
        'Legacy',
      );
      expect((await db.scoreFor(ScoreKind.readiness, day))!.evidence, isNull);
    },
  );

  RecoveryCheckIn entry(
    int date, {
    bool unwell = false,
    bool? viewed = false,
    bool corrected = false,
    int fatigue = 2,
    String strain = 'watch',
    int readiness = 60,
  }) => RecoveryCheckIn(
    day: DateTime(2026, 10, date),
    recordedAt: DateTime(2026, 10, date, 9),
    fatigue: fatigue,
    stress: 1,
    unwell: unwell,
    viewedScore: viewed,
    context: [],
    note: '',
    correctedAt: corrected ? DateTime(2026, 10, date, 10) : null,
    assessment: {
      'capturedAt': DateTime(2026, 10, date, 8).toUtc().toIso8601String(),
      'algorithm': 'readiness-v4',
      'readiness': readiness,
      'sleepMinutes': 360,
      'sleepGoalMinutes': 480,
      'restingHeartRateDelta': 1,
      'strain': strain,
      'strainAlgorithm': 'strain-v2',
    },
  );
  test(
    'Corrections preserve original assessment and original timing, with an audit revision',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = RecoveryRepository(db);
      await repo.save(entry(28));
      await repo.save(entry(28, fatigue: 0, readiness: 99));
      final stored = (await repo.entries()).single;
      expect(stored.fatigue, 0);
      expect(stored.assessment['readiness'], 60);
      expect(stored.recordedAt, entry(28).recordedAt.toUtc());
      expect(stored.correctedAt, isNotNull);
      expect((await db.documentsWithPrefix('recovery-check-in:')).length, 2);
      await db.deleteAllHealthData();
      expect(await repo.entries(), isEmpty);
    },
  );
  test('Evaluation excludes corrections and exposed/unknown responses', () {
    final report = const RecoveryEvaluation().summarize([
      entry(1),
      entry(2, corrected: true),
      entry(3, viewed: true),
      entry(4, viewed: null),
    ]);
    expect(report['excludedDays'], 3);
    final fatigue = report['sameDayFatigueAssociation'] as Map;
    expect((fatigue['readinessBelow70'] as Map)['n'], 1);
    expect((fatigue['sleepShortfallOver60Minutes'] as Map)['n'], 1);
    expect(
      (fatigue['restingHeartRateRiseAtLeast3'] as Map)['negativeWithEvent'],
      1,
    );
  });
  test(
    'Future illness needs all three observed days; missing labels are not healthy',
    () {
      Map result(List<RecoveryCheckIn> entries) =>
          const RecoveryEvaluation().summarize(
                entries,
              )['futureUnwellWithin3Days']
              as Map;
      expect(result([entry(1), entry(3, unwell: true)])['n'], 0);
      final complete = result([
        entry(1),
        entry(2),
        entry(3, unwell: true),
        entry(4),
      ]);
      expect(complete['n'], 1);
      expect(complete['positiveWithEvent'], 1);
      expect(
        result([
          entry(1),
          entry(2),
          entry(3),
          entry(4),
        ])['positiveWithoutEvent'],
        1,
      );
    },
  );
  test('Unwell onset evaluation uses three observed healthy lead-in days', () {
    Map result(List<RecoveryCheckIn> entries) =>
        const RecoveryEvaluation().summarize(entries)['unwellOnsets'] as Map;
    final observed = result([
      entry(1),
      entry(2),
      entry(3),
      entry(4, unwell: true),
      entry(5, unwell: true),
    ]);
    expect(observed['evaluable'], 1);
    expect(observed['missed'], 0);
    expect(observed['leadCalendarDays'], [3]);
    expect(
      result([entry(1), entry(3), entry(4, unwell: true)])['evaluable'],
      0,
    );
    expect(
      result([
        entry(1, strain: 'clear'),
        entry(2, strain: 'clear'),
        entry(3, strain: 'clear'),
        entry(4, unwell: true),
      ])['missed'],
      1,
    );
  });
  test('Unknown or corrupted check-in formats are not treated as labels', () {
    expect(
      () => RecoveryCheckIn.fromJson({...entry(1).toJson(), 'version': 2}),
      throwsFormatException,
    );
    expect(
      () => RecoveryCheckIn.fromJson({...entry(1).toJson(), 'fatigue': 99}),
      throwsFormatException,
    );
  });
  test(
    'Alert cooldown survives repeated cues and handles backwards clocks',
    () {
      const policy = RecoveryAlertPolicy();
      expect(policy.allows(now: day, state: 'low-readiness'), isTrue);
      expect(
        policy.allows(
          now: day,
          state: 'low-readiness',
          lastAt: day.subtract(const Duration(hours: 24)),
        ),
        isFalse,
      );
      expect(
        policy.allows(
          now: day,
          state: 'low-readiness',
          lastAt: day.subtract(const Duration(hours: 48)),
        ),
        isTrue,
      );
      expect(
        policy.allows(
          now: day,
          state: 'strained',
          lastAt: day.add(const Duration(hours: 1)),
          lastState: 'watch',
        ),
        isFalse,
      );
      expect(
        policy.allows(
          now: day,
          state: 'strained',
          lastAt: day.subtract(const Duration(hours: 1)),
          lastState: 'watch',
        ),
        isTrue,
      );
    },
  );
}
