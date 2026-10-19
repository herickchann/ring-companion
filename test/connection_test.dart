import 'dart:async';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/core/platform/background_link.dart';
import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/ring_repository.dart';

class QuietBackground extends BackgroundLink {
  @override
  Future<bool> start() async => true;
  @override
  Future<void> stop() async {}
}

class ConnectionClient extends ColmiBleClient {
  int watches = 0;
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
  setUp(() async {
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
    await repository.dispose();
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
}
