import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/score_engine.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';

SleepSession session(DateTime start, int minutes) => SleepSession(
  start: start,
  end: start.add(Duration(minutes: minutes)),
  segments: [
    SleepSegment(start: start, stage: SleepStage.light, minutes: minutes),
  ],
);
void main() {
  test('Midnight does not turn a small bedtime change into a day', () {
    final spread = SleepScheduleService.spread([1430, 10, 1435, 5]);
    expect(spread, lessThan(15));
  });
  test(
    'Shortfall excludes missing days, future sleeps and overlapping naps',
    () {
      final sleep = session(DateTime(2026, 10, 1, 23), 420);
      final nap = session(DateTime(2026, 10, 2, 15), 30).withBounds(
        DateTime(2026, 10, 2, 15),
        DateTime(2026, 10, 2, 15, 30),
        confirmedNap: true,
      );
      final result = const SleepScheduleService().analyze(
        [
          DailyMetrics(
            date: DateTime(2026, 10, 2),
            sleep: sleep,
            naps: [nap, nap],
          ),
          DailyMetrics(date: DateTime(2026, 10, 3)),
        ],
        now: DateTime(2026, 10, 3, 12),
        goalMinutes: 480,
      );
      expect(result.recordedDays, 1);
      expect(result.shortfallMinutes, 30);
      expect(result.bedtime, DateTime(2026, 10, 3, 23));
    },
  );
  test(
    'Corrections preserve originals across repeat sync and unknown extensions',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final original = session(DateTime(2026, 10, 1, 23), 480);
      await db.upsertSleepSessions([original]);
      await db.editSleep(
        original,
        original.start.subtract(const Duration(minutes: 20)),
        original.end,
      );
      await db.upsertSleepSessions([original]);
      final stored = (await db.sleepSessionForNight(original.night))!;
      expect(stored.start, DateTime(2026, 10, 1, 22, 40));
      expect(stored.minutesIn(SleepStage.unknown), 20);
      expect(stored.asleepMinutes, 500);
      expect(stored.latencyMinutes, isNull);
      expect(await db.resetSleepEdit(stored), original.night);
      expect(
        (await db.sleepSessionForNight(original.night))!.start,
        original.start,
      );
    },
  );
  test('Unknown sleep cannot produce a high composite score', () {
    final start = DateTime(2026, 10, 1, 23);
    final bad = SleepSession(
      start: start,
      end: start.add(const Duration(hours: 8)),
      segments: [
        SleepSegment(start: start, stage: SleepStage.unknown, minutes: 480),
      ],
    );
    expect(
      const ScoreEngine()
          .sleepScore(
            today: DailyMetrics(date: bad.night, sleep: bad),
            baselines: {},
            profile: const UserProfile(),
            nightsRecorded: 14,
          )
          .isReady,
      isFalse,
    );
  });
  test('Daytime primary sleep gets the requested bedtime', () {
    final result = const SleepScheduleService().analyze(
      [],
      now: DateTime(2026, 10, 1, 7),
      goalMinutes: 480,
      wakeMinutes: 17 * 60,
    );
    expect(result.bedtime, DateTime(2026, 10, 1, 9));
  });
}
