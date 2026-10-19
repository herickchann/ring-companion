import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

/// Bluetooth permission handling, which differs sharply between platforms.
class BlePermissions {
  BlePermissions._();

  /// Requests whatever this platform needs and reports whether scanning can
  /// proceed. On Apple platforms the system prompts on first BLE use, so
  /// there is nothing to request up front.
  static Future<bool> request() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;

    final sdk = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
    final permissions = sdk >= 31
        ? [Permission.bluetoothScan, Permission.bluetoothConnect]
        : [Permission.locationWhenInUse];
    final results = await permissions.request();

    return results.values.every(
      (status) => status.isGranted || status.isLimited,
    );
  }

  static Future<bool> isGranted() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    final sdk = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
    if (sdk < 31) return Permission.locationWhenInUse.isGranted;
    return await Permission.bluetoothScan.isGranted &&
        await Permission.bluetoothConnect.isGranted;
  }

  static String explanation() => switch (defaultTargetPlatform) {
    TargetPlatform.android =>
      'Android needs nearby-device permission to find and connect to '
          'your ring.',
    TargetPlatform.macOS =>
      'macOS asks for Bluetooth access the first time you scan.',
    TargetPlatform.iOS =>
      'iOS asks for Bluetooth access the first time you scan.',
    _ => 'Bluetooth access is needed to reach your ring.',
  };
}
