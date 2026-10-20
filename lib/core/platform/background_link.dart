import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/data/colmi/colmi_ble_client.dart';

/// A snapshot, with the reading's original time even after a disconnect.
/// Android renders that time itself; no timer is needed to update its age.
class RingLinkNotification {
  RingLinkNotification.fromStatus(RingStatus status)
    : title = switch (status.connection) {
        RingConnectionState.connected => 'Ring connected',
        RingConnectionState.connecting => 'Connecting to ring',
        RingConnectionState.reconnecting => 'Ring disconnected · Reconnecting',
        _ => 'Ring disconnected',
      },
      text = status.battery == null
          ? 'Battery not available yet'
          : '${status.isConnected ? 'Battery' : 'Last battery'}: '
                '${status.battery}%'
                '${status.isConnected && status.charging ? ' · Charging' : ''}'
                '${status.batteryReadAt == null ? ' · Reading time unknown' : ' · Last read'}',
      readAt = status.battery == null ? null : status.batteryReadAt;

  final String title;
  final String text;
  final DateTime? readAt;

  Map<String, Object?> toMap() => {
    'title': title,
    'text': text,
    'readAt': readAt?.millisecondsSinceEpoch,
  };
}

/// Keeps the app running while a ring is being held, on the platform that
/// would otherwise stop it.
///
/// Android ends an app's process shortly after it leaves the foreground, and
/// the Bluetooth link to the ring lives in that process. The only supported
/// way to outlast that is a foreground service, which shows a notification for
/// as long as it runs — so it is started when a ring is wanted and stopped
/// when it is not, never left running on its own account.
///
/// Apple platforms keep a connected peripheral alive themselves, so there this
/// does nothing.
class BackgroundLink {
  const BackgroundLink();

  static const _channel = MethodChannel(
    'com.anotherbyte.ring_companion/background_link',
  );

  static bool get isSupported =>
      defaultTargetPlatform == TargetPlatform.android;

  /// Starts the service. False if Android refused: a service cannot be
  /// started from the background, so a call made while the app is not on
  /// screen is expected to fail, and the next one made from the foreground
  /// succeeds.
  Future<bool> start() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('start') ?? false;
    } on Exception catch (error) {
      debugPrint('Background link did not start: $error');
      return false;
    }
  }

  Future<void> stop() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on Exception catch (error) {
      debugPrint('Background link did not stop: $error');
    }
  }

  /// Updates an existing notification, or caches it for the next start.
  /// Never starts a service from a Bluetooth event in the background.
  Future<void> update(RingStatus status) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>(
        'update',
        RingLinkNotification.fromStatus(status).toMap(),
      );
    } on Exception catch (error) {
      debugPrint('Updating ring notification failed: $error');
    }
  }

  /// Visibility belongs to Android's channel settings and survives restarts.
  Future<bool> openNotificationSettings() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('notificationSettings') ?? false;
    } on Exception catch (error) {
      debugPrint('Opening ring notification settings failed: $error');
      return false;
    }
  }
}
