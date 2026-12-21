import 'dart:io';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/sleep.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());
  test('Re-sync updates rather than duplicates a sensor timestamp', () async {
    final date = DateTime(2026, 10, 13, 5);
    await db.upsertHeartRateSamples([
      HeartRateSample(timestamp: date, bpm: 60),
    ]);
    await db.upsertHeartRateSamples([
      HeartRateSample(timestamp: date, bpm: 62),
    ]);
    final rows = await db.heartRateBetween(startOfDay(date), endOfDay(date));
    expect(rows.length, 1);
    expect(rows.single.bpm, 62);
  });
  test('Reconnect never refreshes the battery timestamp', () async {
    await db.savePairedDevice(deviceId: 'test', name: 'R09');
    expect((await db.getActiveDevice())?.batteryReadAt, isNull);
    await db.updateDeviceBattery(deviceId: 'test', battery: 0, charging: false);
    final before = await db.getActiveDevice();
    await db.savePairedDevice(deviceId: 'test', name: 'R09');
    final after = await db.getActiveDevice();
    expect(after?.battery, 0);
    expect(after?.batteryReadAt, before?.batteryReadAt);
  });
  test('Pause preference persists and pairing selects one device', () async {
    await db.savePreferences(
      const PreferencesCompanion(connectionPaused: Value(true)),
    );
    expect((await db.getPreferences()).connectionPaused, isTrue);
    await db.savePairedDevice(deviceId: 'first', name: 'R09 first');
    await db.savePairedDevice(deviceId: 'second', name: 'R09 second');
    expect((await db.getActiveDevice())?.deviceId, 'second');
  });
  test(
    'Flat battery retains hourly evidence instead of five-minute duplicates',
    () async {
      final date = DateTime(2026, 10, 13);
      for (final minutes in [0, 5, 60]) {
        await db.recordBatteryReading(
          timestamp: date.add(Duration(minutes: minutes)),
          level: 100,
          charging: false,
        );
      }
      expect((await db.allBatteryReadings()).length, 2);
    },
  );
  test(
    'Sleep belongs to wake date and re-sync replaces stages atomically',
    () async {
      final start = DateTime(2026, 10, 12, 23), end = DateTime(2026, 10, 13, 7);
      final sleep = SleepSession(
        start: start,
        end: end,
        segments: [
          SleepSegment(start: start, stage: SleepStage.light, minutes: 480),
        ],
      );
      await db.upsertSleepSessions([sleep]);
      await db.upsertSleepSessions([sleep]);
      final stored = await db.sleepSessionForNight(DateTime(2026, 10, 13));
      expect(stored?.asleepMinutes, 480);
      expect(stored?.segments.length, 1);
    },
  );
  test(
    'Version 10 migration preserves health history and adds safe connection defaults',
    () async {
      await db.close();
      final directory = await Directory.systemTemp.createTemp(
        'ring-migration-',
      );
      final file = File('${directory.path}/history.sqlite');
      final old = AppDatabase(NativeDatabase(file));
      final date = DateTime(2026, 10, 13, 8);
      await old.savePairedDevice(deviceId: 'R09', name: 'My ring');
      await old.getPreferences();
      await old.upsertHeartRateSamples([
        HeartRateSample(timestamp: date, bpm: 65),
      ]);
      await old.customStatement(
        'ALTER TABLE devices DROP COLUMN battery_read_at',
      );
      await old.customStatement(
        'ALTER TABLE preferences DROP COLUMN connection_paused',
      );
      await old.customStatement(
        'ALTER TABLE workouts DROP COLUMN health_record_key',
      );
      await old.customStatement('PRAGMA user_version = 10');
      await old.close();
      final migrated = AppDatabase(NativeDatabase(file));
      try {
        expect((await migrated.getActiveDevice())!.batteryReadAt, isNull);
        expect((await migrated.getPreferences()).connectionPaused, isFalse);
        expect(
          (await migrated.heartRateBetween(
            startOfDay(date),
            endOfDay(date),
          )).single.bpm,
          65,
        );
      } finally {
        await migrated.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
