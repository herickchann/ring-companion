import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/journal_repository.dart';
import 'package:ring_companion/data/repositories/ring_repository.dart';
import 'package:ring_companion/domain/models/journal_entry.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/services/caffeine_service.dart';
import 'package:ring_companion/domain/services/insight_engine.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';
import 'package:ring_companion/domain/services/reminder_plan.dart';
import 'package:ring_companion/domain/services/reminder_scheduler.dart';
import 'package:ring_companion/domain/services/notification_service.dart';

class TestNotifications extends NotificationService {
  int scheduled = 0;
  @override
  Future<bool> schedule(int id, DateTime at, String title, String body) async {
    scheduled++;
    return true;
  }

  @override
  Future<void> cancel(int id) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Daily caffeine action uses logged doses and respects missing data', () {
    final now = DateTime(2026, 10, 1, 20);
    final schedule = const SleepScheduleService().analyze(
      [],
      now: now,
      goalMinutes: 480,
    );
    final journal = [
      JournalEntry(
        id: 'coffee',
        kind: JournalKind.caffeine,
        at: now,
        amount: 100,
        utcOffsetMinutes: 0,
      ),
    ];
    final insight = const InsightEngine().recommend(
      now: now,
      metrics: DailyMetrics(
        date: now,
        heartRateSamples: [HeartRateSample(timestamp: now, bpm: 65)],
      ),
      schedule: schedule,
      journal: journal,
    );
    expect(insight?.id, endsWith(':caffeine'));
    expect(insight?.evidence['assumedHalfLifeHours'], 5);
    expect(
      const InsightEngine()
          .recommend(now: now, schedule: schedule, journal: journal)
          ?.id,
      endsWith(':sync'),
    );
    expect(
      const InsightEngine()
          .recommend(
            now: now.subtract(const Duration(hours: 7)),
            metrics: DailyMetrics(
              date: now,
              heartRateSamples: [HeartRateSample(timestamp: now, bpm: 65)],
            ),
            schedule: schedule,
            journal: journal,
          )
          ?.id,
      endsWith(':routine'),
    );
  });
  test('Caffeine adds doses and ignores a future drink', () {
    final start = DateTime.utc(2026, 10, 1, 10);
    JournalEntry dose(String id, int hours, double amount) => JournalEntry(
      id: id,
      kind: JournalKind.caffeine,
      at: start.add(Duration(hours: hours)),
      amount: amount,
      utcOffsetMinutes: 0,
    );
    final estimate = const CaffeineService().estimate([
      dose('1', 0, 100),
      dose('2', 5, 100),
      dose('3', 6, 100),
    ], start.add(const Duration(hours: 5)));
    expect(estimate.milligrams, closeTo(150, .001));
    expect(estimate.low, lessThan(estimate.milligrams));
    expect(estimate.high, greaterThan(estimate.milligrams));
    expect(
      () => const CaffeineService().estimate(
        [],
        start,
        halfLifeHours: double.nan,
      ),
      throwsArgumentError,
    );
  });
  test(
    'Journal edits replace an entry and retain original local day',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = JournalRepository(db);
      final at = DateTime.utc(2026, 10, 2, 3);
      JournalEntry entry(double dose) => JournalEntry(
        id: 'one',
        kind: JournalKind.caffeine,
        at: at,
        amount: dose,
        utcOffsetMinutes: -420,
      );
      await repo.save(entry(100));
      await repo.save(entry(40));
      final entries = await repo.entries();
      expect(entries.length, 1);
      expect(entries.single.amount, 40);
      expect(entries.single.recordedDay, DateTime(2026, 10, 1));
      await repo.delete('one');
      expect(await repo.entries(), isEmpty);
    },
  );
  test('Scheduled reminders use future times and stable unique IDs', () {
    final planned = planReminders(
      now: DateTime(2026, 10, 1, 20),
      bedtimeMinutes: 23 * 60,
      bedtimeEnabled: true,
      caffeineEnabled: true,
    );
    expect(
      planned.every((p) => p.at.isAfter(DateTime(2026, 10, 1, 20))),
      isTrue,
    );
    expect(planned.map((p) => p.id).toSet().length, planned.length);
    expect(
      planReminders(
        now: DateTime(2026, 10, 1),
        bedtimeMinutes: 23 * 60,
        bedtimeEnabled: false,
        caffeineEnabled: false,
      ),
      isEmpty,
    );
  });
  test('Reminder scheduling ledger survives scheduler recreation', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = RingRepository(database: db);
    final notifications = TestNotifications();
    final now = DateTime(2026, 10, 1, 12);
    final a = ReminderScheduler(
      database: db,
      notifications: notifications,
      repository: repo,
      clock: () => now,
    );
    await a.runNow();
    final count = notifications.scheduled;
    final b = ReminderScheduler(
      database: db,
      notifications: notifications,
      repository: repo,
      clock: () => now,
    );
    await b.runNow();
    expect(notifications.scheduled, count);
    await db.putDocument('routine-settings', {
      'bedtimeMinutes': 22 * 60,
    }, healthData: false);
    await b.runNow();
    expect(notifications.scheduled, greaterThan(count));
    await repo.dispose();
    await db.close();
  });
}
