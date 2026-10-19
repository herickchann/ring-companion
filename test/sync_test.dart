import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:ring_companion/data/colmi/colmi_frames.dart';
import 'package:ring_companion/data/colmi/colmi_sync_engine.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/ring_alarm.dart';

class TestClient extends ColmiBleClient {
  final received = StreamController<ColmiFrame>.broadcast(sync: true);
  final sent = <int>[];
  bool withActivity = false;
  bool silent = false;
  @override
  Stream<ColmiFrame> get frames => received.stream;
  @override
  bool get supportsBigData => true;
  @override
  bool get isConnected => true;
  @override
  Future<void> sendV1(Uint8List packet) async {
    sent.add(packet[0]);
    if (silent) return;
    final response = withActivity && packet[0] == 0x43
        ? ColmiV1Codec.build(0x43, [
            0x26,
            0x10,
            0x13,
            20,
            0,
            1,
            10,
            0,
            100,
            0,
            80,
            0,
          ])
        : ColmiV1Codec.build(packet[0], [0xff]);
    received.add(ColmiV1Codec.decode(response)!);
  }

  @override
  Future<void> sendV2(Uint8List packet) async {
    sent.add(packet[1]);
    if (silent) return;
    final response = ColmiV2Codec.build(packet[1], []);
    received.add(ColmiV2Reassembler().add(response).single);
  }
}

class TestSink implements SyncSink {
  @override
  Future<void> recordCoverage(
    MetricStream stream,
    DateTime day,
    String outcome,
  ) async {}
  Completer<void>? gate;
  bool failWrites = false;
  int saved = 0;
  final marked = <MetricStream>[];
  @override
  Future<void> saveActivity(List<ActivityInterval> s) async {
    if (gate != null) await gate!.future;
    if (failWrites) throw StateError('Storage unavailable');
    saved += s.length;
  }

  @override
  Future<void> saveHeartRate(List<HeartRateSample> s) async {}
  @override
  Future<void> saveHrv(List<HrvSample> s) async {}
  @override
  Future<void> saveSpO2(List<SpO2Sample> s) async {}
  @override
  Future<void> saveStress(List<StressSample> s) async {}
  @override
  Future<void> saveTemperature(List<TemperatureSample> s) async {}
  @override
  Future<void> saveSleep(List<SleepSession> s) async {}
  @override
  Future<void> saveAlarms(List<RingAlarm> s) async {}
  @override
  Future<void> markStreamSynced(MetricStream s, DateTime at) async {
    marked.add(s);
  }
}

void main() {
  late TestClient client;
  late TestSink sink;
  late ColmiSyncEngine engine;
  late StreamSubscription<SyncProgress> subscription;
  final events = <SyncProgress>[];
  setUp(() {
    events.clear();
    client = TestClient();
    sink = TestSink();
    engine = ColmiSyncEngine(
      client: client,
      sink: sink,
      stageTimeout: const Duration(milliseconds: 30),
    );
    subscription = engine.progress.listen(events.add);
  });
  tearDown(() async {
    await subscription.cancel();
    await engine.dispose();
    await client.received.close();
  });
  test(
    'Sync does not finish or advance while database writes are pending',
    () async {
      client.withActivity = true;
      sink.gate = Completer<void>();
      final run = engine.run(backfillDays: 0);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(engine.isRunning, isTrue);
      expect(client.sent, [0x43]);
      expect(sink.saved, 0);
      sink.gate!.complete();
      await run;
      await Future<void>.delayed(Duration.zero);
      expect(sink.saved, 1);
      expect(events.last.error, isNull);
      expect(events.last.statusOf(SyncStage.activity), SyncStageStatus.done);
    },
  );
  test(
    'Storage failure is visible and never marked successfully synced',
    () async {
      client.withActivity = true;
      sink.failWrites = true;
      await engine.run(backfillDays: 0);
      await Future<void>.delayed(Duration.zero);
      expect(events.last.statusOf(SyncStage.activity), SyncStageStatus.failed);
      expect(events.last.error, isNotNull);
      expect(sink.marked, isNot(contains(MetricStream.activity)));
    },
  );
  test('A sleep reply cannot complete the activity stage', () async {
    client.silent = true;
    final run = engine.run(backfillDays: 0);
    await Future<void>.delayed(Duration.zero);
    client.received.add(
      ColmiV2Reassembler().add(ColmiV2Codec.build(0x27, [])).single,
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(client.sent, [0x43]);
    engine.cancel();
    await run;
  });
  test('Concurrent sync requests do not interleave conversations', () async {
    client.withActivity = true;
    sink.gate = Completer<void>();
    final first = engine.run(backfillDays: 0);
    await engine.run(backfillDays: 0);
    sink.gate!.complete();
    await first;
    expect(client.sent.where((c) => c == 0x43).length, 1);
  });
  test('Disconnect cancellation releases a waiting sync', () async {
    client.silent = true;
    final run = engine.run(backfillDays: 7);
    await Future<void>.delayed(Duration.zero);
    engine.cancel();
    await run;
    await Future<void>.delayed(Duration.zero);
    expect(engine.isRunning, isFalse);
    expect(events.last.error, isNotNull);
    expect(client.sent, [0x43]);
  });
}
