import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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
}
