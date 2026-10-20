import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/core/platform/background_link.dart';
import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:ring_companion/domain/models/ring_status.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(
    'com.anotherbyte.ring_companion/background_link',
  );
  final calls = <MethodCall>[];
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return true;
        });
  });
  tearDown(() {
    calls.clear();
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('Connection loss retains the reading time and clears charging copy', () {
    final time = DateTime(2026, 10, 19, 9);
    final connected = RingStatus(
      connection: RingConnectionState.connected,
      battery: 0,
      batteryReadAt: time,
      charging: true,
    );
    final live = RingLinkNotification.fromStatus(connected);
    expect(live.title, 'Ring connected');
    expect(live.text, contains('0% · Charging'));
    final lost = RingLinkNotification.fromStatus(
      connected.copyWith(connection: RingConnectionState.reconnecting),
    );
    expect(lost.title, contains('disconnected'));
    expect(lost.text, contains('Last battery: 0%'));
    expect(lost.text, isNot(contains('Charging')));
    expect(lost.toMap()['readAt'], time.millisecondsSinceEpoch);
  });

  test('Unknown battery is not shown as zero or given a false timestamp', () {
    final unknown = RingLinkNotification.fromStatus(const RingStatus());
    expect(unknown.text, 'Battery not available yet');
    expect(unknown.readAt, isNull);
    final undated = RingLinkNotification.fromStatus(
      const RingStatus(battery: 82),
    );
    expect(undated.text, contains('Reading time unknown'));
    expect(undated.readAt, isNull);
  });

  test('Background status updates never request a service start', () async {
    await const BackgroundLink().update(
      const RingStatus(connection: RingConnectionState.reconnecting),
    );
    expect(calls.map((c) => c.method), ['update']);
    expect((calls.single.arguments as Map)['title'], contains('disconnected'));
  });

  test('Visibility settings do not stop the background connection', () async {
    expect(await const BackgroundLink().openNotificationSettings(), isTrue);
    expect(calls.map((c) => c.method), ['notificationSettings']);
  });
}
