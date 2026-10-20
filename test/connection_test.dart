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
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late ConnectionClient client;
  late RingRepository repository;
  var repositoryDisposed = false;
  setUp(() async {
    repositoryDisposed = false;
    db = AppDatabase(NativeDatabase.memory());
    await db.savePairedDevice(deviceId: 'AA:BB:CC:DD:EE:FF', name: 'COLMI R09');
    client = ConnectionClient();
    repository = RingRepository(
      database: db,
      client: client,
      backgroundLink: QuietBackground(),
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
