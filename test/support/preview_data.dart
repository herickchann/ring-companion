import 'dart:math' as math;
import 'package:drift/drift.dart' show Value;
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/sleep.dart';

/// Synthetic fixtures for visual QA only. Never loaded by the real app.
Future<void> seedPreview(AppDatabase db) async {
  await db.savePreferences(
    const PreferencesCompanion(
      onboardingComplete: Value(true),
      connectionPaused: Value(true),
      keepConnectedInBackground: Value(false),
    ),
  );
  final now = DateTime.now();
  for (var d = 34; d >= 0; d--) {
    final day = DateTime(now.year, now.month, now.day - d);
    final start = DateTime(day.year, day.month, day.day - 1, 23, 12 + d % 10);
    final stages = <SleepSegment>[];
    var cursor = start;
    for (final stage in [
      (SleepStage.awake, 12),
      (SleepStage.light, 65),
      (SleepStage.deep, 72),
      (SleepStage.light, 88),
      (SleepStage.rem, 30),
      (SleepStage.awake, 8),
      (SleepStage.light, 96),
      (SleepStage.rem, 72),
    ]) {
      stages.add(
        SleepSegment(start: cursor, stage: stage.$1, minutes: stage.$2),
      );
      cursor = cursor.add(Duration(minutes: stage.$2));
    }
    await db.upsertSleepSessions([
      SleepSession(start: start, end: cursor, segments: stages),
    ]);
    await db.upsertHeartRateSamples([
      for (var n = 0; n < 90; n++)
        HeartRateSample(
          timestamp: start.add(Duration(minutes: n * 5)),
          bpm: 56 + (math.sin(n / 8) * 3).round() + d % 4,
        ),
    ]);
    await db.upsertHrvSamples([
      for (var n = 0; n < 14; n++)
        HrvSample(
          timestamp: day.add(Duration(minutes: n * 30)),
          milliseconds: 54 + d % 10,
        ),
    ]);
    await db.upsertTemperatureSamples([
      for (var n = 0; n < 14; n++)
        TemperatureSample(
          timestamp: day.add(Duration(minutes: n * 30)),
          celsius: 33.3 + math.sin(d) * .15,
        ),
    ]);
    await db.upsertSpO2Samples([
      for (var n = 0; n < 7; n++)
        SpO2Sample(timestamp: day.add(Duration(hours: n)), min: 96, max: 99),
    ]);
    await db.upsertStressSamples([
      for (var n = 0; n < 24; n++)
        StressSample(
          timestamp: day.add(Duration(minutes: n * 30)),
          value: 22 + n % 9,
        ),
    ]);
    await db.upsertActivityIntervals([
      for (var h = 8; h < (d == 0 ? 12 : 21); h++)
        ActivityInterval(
          timestamp: day.add(Duration(hours: h)),
          steps: 840 + (h % 3) * 100,
          calories: 440,
          distanceMeters: 620,
        ),
    ]);
    await db.recordBatteryReading(
      timestamp: day.add(const Duration(hours: 8)),
      level: 82 - d % 5 * 10,
      charging: false,
    );
    if (d % 3 == 0) {
      await db.addTag('late_meal', at: day.add(const Duration(hours: 21)));
    }
  }
}
