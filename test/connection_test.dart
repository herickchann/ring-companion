import 'dart:async';
import 'dart:typed_data';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/core/platform/background_link.dart';
import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/ring_repository.dart';
import 'package:ring_companion/domain/models/ring_status.dart';

class QuietBackground extends BackgroundLink {
  @override
  Future<bool> start() async => true;
  @override
  Future<void> stop() async {}
  @override
  Future<void> update(RingStatus status) async {}
}

class ConnectionClient extends ColmiBleClient {
  int watches = 0;
  bool connected = false;
  bool failWatch = false;
  final sent = <int>[];
  @override
  bool get isConnected => connected;
  @override
  Future<void> sendV1(Uint8List packet) async => sent.add(packet[0]);
  Completer<void>? adapterGate;
  @override
  Future<void> ensureBluetoothReady() async {
    await adapterGate?.future;
  }

  @override
  Future<void> watch(BluetoothDevice device) async {
    watches++;
    if (failWatch) throw const RingException('Bluetooth unavailable');
  }
}

class RecoveryTimer implements Timer {
  RecoveryTimer(this.delay, this.callback);
  final Duration delay;
  final void Function() callback;
  bool active = true;
  @override
  bool get isActive => active;
  @override
  int get tick => active ? 0 : 1;
  @override
  void cancel() => active = false;
  void fire() {
    if (!active) return;
    active = false;
    callback();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late ConnectionClient client;
  late RingRepository repository;
  var repositoryDisposed = false;
  final recoveryTimers = <RecoveryTimer>[];
  setUp(() async {
    repositoryDisposed = false;
    recoveryTimers.clear();
    db = AppDatabase(NativeDatabase.memory());
    await db.savePairedDevice(deviceId: 'AA:BB:CC:DD:EE:FF', name: 'COLMI R09');
    client = ConnectionClient();
    repository = RingRepository(
      database: db,
      client: client,
      backgroundLink: QuietBackground(),
      recoveryTimer: (delay, callback) {
        final timer = RecoveryTimer(delay, callback);
        recoveryTimers.add(timer);
        return timer;
      },
    );
  });
  tearDown(() async {
    if (!repositoryDisposed) await repository.dispose();
    await db.close();
  });
  test('Manual pause survives launch and foreground resume', () async {
    await db.savePreferences(
      const PreferencesCompanion(connectionPaused: Value(true)),
    );
    await repository.initialize();
    await repository.onAppResumed();
    await repository.ensureConnected();
    expect(client.watches, 0);
    expect(repository.currentStatus.isPaired, isTrue);
  });
  test(
    'Repeated reconnect requests coalesce while adapter is becoming ready',
    () async {
      client.adapterGate = Completer<void>();
      await repository.initialize();
      final first = repository.ensureConnected();
      final second = repository.ensureConnected();
      client.adapterGate!.complete();
      await Future.wait([first, second]);
      expect(client.watches, 1);
    },
  );
  test('Disconnect during Bluetooth setup prevents a late reconnect', () async {
    client.adapterGate = Completer<void>();
    await repository.initialize();
    final attempt = repository.ensureConnected();
    await repository.disconnect();
    client.adapterGate!.complete();
    await attempt;
    expect(client.watches, 0);
    expect((await db.getPreferences()).connectionPaused, isTrue);
  });
  test('Explicit reconnect resumes a saved pause', () async {
    await db.savePreferences(
      const PreferencesCompanion(connectionPaused: Value(true)),
    );
    await repository.initialize();
    await repository.reconnect();
    expect(client.watches, 1);
    expect((await db.getPreferences()).connectionPaused, isFalse);
  });
  test(
    'Recovery checks back off and ordinary resumes respect the cooldown',
    () async {
      client.failWatch = true;
      await repository.initialize();
      await repository.ensureConnected();
      expect(client.watches, 1);
      expect(recoveryTimers.last.delay, const Duration(seconds: 15));
      await repository.ensureConnected();
      await repository.onAppResumed();
      expect(client.watches, 1);
      for (final seconds in [30, 60, 120, 240, 300, 300]) {
        recoveryTimers.last.fire();
        await repository.ensureConnected();
        expect(recoveryTimers.last.delay, Duration(seconds: seconds));
      }
      await repository.disconnect();
      expect(recoveryTimers.where((timer) => timer.isActive), isEmpty);
    },
  );

  test(
    'A pending OS watch is checked sparsely, and a ready link stops checks',
    () async {
      await repository.initialize();
      await repository.ensureConnected();
      expect(client.watches, 1);
      recoveryTimers.last.fire();
      await repository.ensureConnected();
      expect(client.watches, 2);
      expect(recoveryTimers.last.delay, const Duration(seconds: 30));
      client.connected = true;
      recoveryTimers.last.fire();
      await repository.ensureConnected();
      expect(client.watches, 2);
      expect(recoveryTimers.where((timer) => timer.isActive), isEmpty);
    },
  );

  test('Explicit retry bypasses cooldown and resets backoff', () async {
    client.failWatch = true;
    await repository.initialize();
    await repository.ensureConnected();
    final previous = recoveryTimers.last;
    await repository.reconnect();
    expect(previous.isActive, isFalse);
    expect(client.watches, 2);
    expect(recoveryTimers.last.delay, const Duration(seconds: 15));
  });

  test('Background recovery waits at least one minute', () async {
    await db.savePreferences(
      const PreferencesCompanion(connectionPaused: Value(true)),
    );
    await repository.initialize();
    await repository.onAppPaused();
    await repository.reconnect();
    expect(recoveryTimers.last.delay, const Duration(minutes: 1));
    await repository.dispose();
    repositoryDisposed = true;
    expect(recoveryTimers.where((timer) => timer.isActive), isEmpty);
  });

  test(
    'New screen receives restored battery and original reading time',
    () async {
      await db.savePreferences(
        const PreferencesCompanion(connectionPaused: Value(true)),
      );
      await db.updateDeviceBattery(
        deviceId: 'AA:BB:CC:DD:EE:FF',
        battery: 0,
        charging: false,
      );
      final saved = await db.getActiveDevice();
      await repository.initialize();
      final status = await repository.status.first;
      expect(status.battery, 0);
      expect(status.batteryReadAt, saved!.batteryReadAt);
      expect(status.deviceName, 'COLMI R09');
    },
  );
  testWidgets('Background battery checks are sparse and stop without a link', (
    tester,
  ) async {
    client.connected = true;
    await repository.onAppPaused();
    await tester.pump(const Duration(minutes: 14, seconds: 59));
    expect(client.sent, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(client.sent, [0x03]);
    client.connected = false;
    await tester.pump(const Duration(minutes: 15));
    expect(client.sent, [0x03]);
    // Cancel the periodic timer inside the fake clock's zone.
    await tester.runAsync(repository.dispose);
    repositoryDisposed = true;
  });
  test('Backgrounding stops raw sensor streaming outside a workout', () async {
    client.connected = true;
    await repository.startRawSensor();
    expect(repository.currentStatus.rawSensorActive, isTrue);
    await repository.onAppPaused();
    expect(repository.currentStatus.rawSensorActive, isFalse);
    expect(client.sent.length, 2);
  });
}
