import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/metrics_repository.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/services/data_quality_service.dart';

void main() {
  test('A cluster of samples cannot stand in for a whole night', () {
    final start = DateTime(2026, 10, 1, 23);
    final result = const DataQualityService().coverage(
      List.generate(12, (i) => start.add(Duration(minutes: i * 5))),
      start,
      start.add(const Duration(hours: 8)),
      cadence: const Duration(minutes: 30),
    );
    expect(result.isSufficient, isFalse);
    expect(result.largestGapMinutes, greaterThan(120));
  });
  test('Missing activity buckets stay unknown', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final day = DateTime(2026, 10, 1);
    await db.upsertActivityIntervals([
      ActivityInterval(
        timestamp: day.add(const Duration(hours: 14)),
        steps: 1000,
        calories: 100,
        distanceMeters: 600,
      ),
    ]);
    expect((await MetricsRepository(db).metricsFor(day)).inactiveHours, isNull);
  });
  test(
    'Provenance is idempotent and score snapshots retain changed versions',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final day = DateTime(2026, 10, 1);
      for (var i = 0; i < 2; i++) {
        await db.recordEvidence(MetricStream.hrv, [day], firmware: 'test');
      }
      expect(
        (await db.select(db.sampleEvidence).get()).single.definition,
        'colmi-hrv-vendor-unverified',
      );
      DailyScore score(int v) => DailyScore(
        kind: ScoreKind.sleep,
        date: day,
        value: v,
        contributors: const [],
        availability: ScoreAvailability.ready,
      );
      await db.saveScore(score(80));
      await db.saveScore(score(80));
      await db.saveScore(score(70));
      expect((await db.select(db.scoreSnapshots).get()).length, 2);
      expect((await db.scoreFor(ScoreKind.sleep, day))!.algorithm, 'r09-v2');
      await db.putDocument('journal:test', {'value': 1});
      await db.putDocument('settings', {'goal': 1}, healthData: false);
      await db.deleteAllHealthData();
      expect(await db.document('journal:test'), isNull);
      expect(await db.document('settings'), isNotNull);
      expect(await db.select(db.sampleEvidence).get(), isEmpty);
    },
  );
  test('v11 migration preserves legacy metrics and score identity', () async {
    final dir = await Directory.systemTemp.createTemp('ring-v11-');
    final file = File('${dir.path}/db.sqlite');
    final db = AppDatabase(NativeDatabase(file));
    final day = DateTime(2026, 10, 1);
    await db.upsertHrvSamples([HrvSample(timestamp: day, milliseconds: 44)]);
    for (final name in [
      'local_documents',
      'sample_evidence',
      'sync_coverage',
      'score_snapshots',
    ]) {
      await db.customStatement('DROP TABLE $name');
    }
    await db.customStatement('ALTER TABLE daily_scores DROP COLUMN algorithm');
    await db.customStatement(
      'ALTER TABLE daily_scores DROP COLUMN calculated_at',
    );
    await db.customStatement('PRAGMA user_version = 11');
    await db.close();
    final migrated = AppDatabase(NativeDatabase(file));
    try {
      expect(
        (await migrated.hrvBetween(day, endOfDay(day))).single.vendorValue,
        44,
      );
      await migrated.putDocument('test', {'ok': true});
      expect((await migrated.document('test'))!['ok'], isTrue);
    } finally {
      await migrated.close();
      await dir.delete(recursive: true);
    }
  });
}
