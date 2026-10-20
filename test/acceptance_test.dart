import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'dart:convert';
import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/data/colmi/capture_replay.dart';
import 'package:ring_companion/data/colmi/colmi_frames.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/metrics_repository.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/services/export_service.dart';

void main() {
  test(
    'Captured synthetic RX frames replay through real codecs and reject damage',
    () {
      final replay = CaptureReplay();
      final bytes = ColmiV1Codec.build(3, [75, 0]);
      String record(List<int> data) => jsonEncode({
        'at': '2026-10-19T16:00:00Z',
        'event':
            'RX v1 cmd=0x3 raw=${data.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}',
      });
      replay.addLine(record(bytes));
      expect(replay.counts['battery'], 1);
      bytes[1] = 110;
      replay.addLine(record(bytes));
      replay.addLine('not json');
      expect(replay.acceptedFrames, 1);
      expect(replay.malformedRecords, 2);
    },
  );
  test(
    'Firmware changes quarantine old summaries without deleting raw history',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final start = DateTime(2026, 10, 1, 23);
      await db.savePairedDevice(
        deviceId: 'ring',
        name: 'ring',
        firmwareRevision: 'old',
      );
      await db.upsertSleepSessions([
        SleepSession(
          start: start,
          end: start.add(const Duration(hours: 8)),
          segments: [
            SleepSegment(start: start, stage: SleepStage.light, minutes: 480),
          ],
        ),
      ]);
      final samples = List.generate(
        8,
        (i) => HrvSample(
          timestamp: start.add(Duration(hours: i)),
          milliseconds: 50,
        ),
      );
      await db.upsertHrvSamples(samples);
      await db.recordEvidence(
        MetricStream.hrv,
        samples.map((s) => s.timestamp),
        firmware: 'old',
      );
      expect(
        (await MetricsRepository(
          db,
        ).metricsFor(DateTime(2026, 10, 2))).averageHrv,
        50,
      );
      await db.savePairedDevice(
        deviceId: 'ring',
        name: 'ring',
        firmwareRevision: 'new',
      );
      expect(
        (await MetricsRepository(
          db,
        ).metricsFor(DateTime(2026, 10, 2))).averageHrv,
        isNull,
      );
      expect(
        (await db.hrvBetween(
          start,
          start.add(const Duration(hours: 8)),
        )).length,
        8,
      );
    },
  );
  test(
    'Exports include new records and deletion removes generated files and captures',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final directory = await Directory.systemTemp.createTemp('ring-export-');
      addTearDown(() async {
        await db.close();
        await directory.delete(recursive: true);
      });
      await db.putDocument('journal:one', {'kind': 'caffeine', 'amount': 100});
      await db.recordEvidence(MetricStream.hrv, [
        DateTime(2026, 10, 1),
      ], firmware: 'test');
      final service = ExportService(db);
      final files = await service.exportDailyMetrics(
        [],
        format: ExportFormat.json,
        outputDirectory: directory,
      );
      final exported = jsonDecode(await files.single.readAsString()) as Map;
      expect(exported['context']['journalExperimentsAndEdits'], isNotEmpty);
      expect(
        exported['context']['sampleEvidence'].single['definition'],
        'colmi-hrv-vendor-unverified',
      );
      final diagnostics = Directory('${directory.path}/diagnostics');
      await diagnostics.create();
      await File('${diagnostics.path}/capture.jsonl').writeAsString('private');
      await service.deleteAllHealthData(directory: directory);
      expect(await files.single.exists(), isFalse);
      expect(await diagnostics.exists(), isFalse);
      expect(await db.document('journal:one'), isNull);
    },
  );
  test(
    'Day anchor follows midnight without recreating the provider container',
    () async {
      final clock = StreamController<DateTime>();
      final container = ProviderContainer(
        overrides: [minuteClockProvider.overrideWith((ref) => clock.stream)],
      );
      final subscription = container.listen(todayDateProvider, (_, _) {});
      clock.add(DateTime(2026, 10, 19, 23, 59));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(todayDateProvider), DateTime(2026, 10, 19));
      clock.add(DateTime(2026, 10, 20, 0, 1));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(todayDateProvider), DateTime(2026, 10, 20));
      subscription.close();
      container.dispose();
      await clock.close();
    },
  );
  test('Concurrent preference patches preserve unrelated settings', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await Future.wait([
      db.patchDocument('routine-settings', {
        'restMode': true,
      }, healthData: false),
      db.patchDocument('routine-settings', {
        'wakeMinutes': 480,
      }, healthData: false),
    ]);
    expect(
      await db.document('routine-settings'),
      containsPair('restMode', true),
    );
    expect(
      await db.document('routine-settings'),
      containsPair('wakeMinutes', 480),
    );
  });
}
