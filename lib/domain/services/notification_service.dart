import 'package:timezone/timezone.dart' as tz;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Local reminders and summaries. Everything here is opt-in per category and
/// silent by default outside the user's waking window.
class NotificationService {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _channelId = 'ring_companion';
  static const _channelName = 'Ring reminders';

  static const _bedtimeId = 100;
  static const _morningId = 101;
  static const _moveId = 200;
  static const _batteryId = 300;

  Future<void> initialize() async {
    if (_ready) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      macOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    try {
      await _plugin.initialize(settings);
      _ready = true;
    } on Exception catch (error) {
      debugPrint('Notifications unavailable: $error');
    }
  }

  /// Asks for permission at the moment the user turns a reminder on, rather
  /// than up front where the request has no context.
  Future<bool> requestPermission() async {
    await initialize();
    try {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, sound: true) ?? false;
      }
      final macos = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      if (macos != null) {
        return await macos.requestPermissions(alert: true, sound: true) ??
            false;
      }
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
    } on Exception catch (error) {
      debugPrint('Notification permission request failed: $error');
    }
    return false;
  }

  NotificationDetails get _details => const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
    macOS: DarwinNotificationDetails(),
  );

  Future<void> show(int id, String title, String body) async {
    await initialize();
    if (!_ready) return;
    try {
      await _plugin.show(id, title, body, _details);
    } on Exception catch (error) {
      debugPrint('Could not post notification: $error');
    }
  }

  Future<bool> schedule(int id, DateTime at, String title, String body) async {
    await initialize();
    if (!_ready) return false;
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(at.toUtc(), tz.UTC),
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      return true;
    } on Exception catch (error) {
      debugPrint('Could not schedule notification: $error');
      return false;
    }
  }

  Future<void> cancel(int id) async {
    await initialize();
    if (_ready) await _plugin.cancel(id);
  }

  Future<void> bedtimeReminder(int minutesUntilBedtime) => show(
    _bedtimeId,
    'Wind down',
    'Your usual bedtime is in $minutesUntilBedtime minutes.',
  );

  Future<void> morningSummary({
    required int readiness,
    required String detail,
  }) => show(_morningId, 'Readiness $readiness', detail);

  Future<void> moveReminder(int stepsRemaining) => show(
    _moveId,
    'Time to move',
    "You've been still for an hour. $stepsRemaining steps to your goal.",
  );

  Future<void> lowBattery(int level) => show(
    _batteryId,
    'Ring battery at $level%',
    'Charge it tonight so tomorrow morning still has data.',
  );

  Future<void> cancelAll() async {
    if (!_ready) return;
    await _plugin.cancelAll();
  }
}
