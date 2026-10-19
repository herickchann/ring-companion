import 'package:ring_companion/domain/models/samples.dart';
// Dart forbids private named parameters, so these constructor assignments
// cannot be written as initializing formals.
// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/ring_repository.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/services/notification_service.dart';
import 'package:flutter/foundation.dart';

/// Runs the app's time-based behaviour: the morning summary, the bedtime
/// nudge, move reminders and the low-battery warning, plus a scheduled sync
/// so Today already has data when the user wakes up.
///
/// Each reminder fires at most once per day, tracked in memory — a restart
/// may repeat one, which is far better than a loop that repeats every tick.
class ReminderScheduler {
  ReminderScheduler({
    required AppDatabase database,
    required NotificationService notifications,
    required RingRepository repository,
    this.tick = const Duration(minutes: 5),
  }) : _database = database,
       _notifications = notifications,
       _repository = repository;

  final AppDatabase _database;
  final NotificationService _notifications;
  final RingRepository _repository;
  final Duration tick;

  Timer? _timer;
  DateTime? _lastMorningSummary;
  DateTime? _lastBedtimeReminder;
  DateTime? _lastMoveReminder;
  DateTime? _lastBatteryWarning;
  DateTime? _lastMorningSync;

  /// Battery level at which charging tonight becomes urgent.
  static const _lowBatteryThreshold = 20;

  /// A fall this size between two readings is a collapse, not a discharge —
  /// a ring reporting 100 one poll and 40 the next is about to die.
  static const _batteryCollapseDrop = 25;

  /// How long before bedtime the wind-down nudge lands.
  static const _bedtimeLeadMinutes = 45;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(tick, (_) => unawaited(_run()));
    unawaited(_run());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  bool _alreadyToday(DateTime? last, DateTime now) =>
      last != null &&
      last.year == now.year &&
      last.month == now.month &&
      last.day == now.day;

  Future<void> _run() async {
    try {
      final now = DateTime.now();
      final prefs = await _database.getPreferences();

      await _morningSync(now);
      await _morningSummary(prefs, now);
      await _bedtime(prefs, now);
      await _moveReminder(prefs, now);
      await _battery(prefs, now);
    } on Exception catch (error) {
      debugPrint('Reminder tick failed: $error');
    }
  }

  /// Pulls the night across before the user looks at the app.
  Future<void> _morningSync(DateTime now) async {
    if (now.hour < 6 || now.hour > 10) return;
    if (_alreadyToday(_lastMorningSync, now)) return;
    if (!_repository.isConnected) return;

    _lastMorningSync = now;
    await _repository.syncNow();
  }

  Future<void> _morningSummary(PreferenceRow prefs, DateTime now) async {
    if (!prefs.morningSummary) return;
    if (now.hour < 7 || now.hour > 11) return;
    if (_alreadyToday(_lastMorningSummary, now)) return;

    final readiness = await _database.scoreFor(
      ScoreKind.readiness,
      startOfDay(now),
    );
    // Nothing useful to say without a real score.
    if (readiness == null || !readiness.isReady) return;

    _lastMorningSummary = now;
    await _notifications.morningSummary(
      readiness: readiness.value,
      detail: readiness.summary,
    );
  }

  Future<void> _bedtime(PreferenceRow prefs, DateTime now) async {
    if (!prefs.bedtimeReminder) return;
    if (_alreadyToday(_lastBedtimeReminder, now)) return;

    final bedtimeMinutes = prefs.bedtimeHour * 60 + prefs.bedtimeMinute;
    final nowMinutes = now.hour * 60 + now.minute;
    final until = bedtimeMinutes - nowMinutes;
    if (until > _bedtimeLeadMinutes || until < 0) return;

    _lastBedtimeReminder = now;
    await _notifications.bedtimeReminder(until);
  }

  Future<void> _moveReminder(PreferenceRow prefs, DateTime now) async {
    if (!prefs.moveReminders) return;
    // Waking hours only — nobody wants this at 3am.
    if (now.hour < 9 || now.hour >= 21) return;
    // At most one an hour, rather than one per tick.
    if (_lastMoveReminder != null &&
        now.difference(_lastMoveReminder!) < const Duration(hours: 1)) {
      return;
    }

    final hourAgo = now.subtract(const Duration(hours: 1));
    final intervals = await _database.activityBetween(hourAgo, now);
    // A missing bucket is unknown. Historical activity cannot prove that a
    // complete hour was observed, so do not issue sedentary warnings from it.
    if (intervals.isEmpty || intervals.bucketSpan.inMinutes > 15) return;
    if (intervals.length < 4) return;
    final steps = intervals.fold<int>(0, (sum, i) => sum + i.steps);
    if (steps >= 250) return;

    final today = await _database.activityBetween(startOfDay(now), now);
    final todaySteps = today.fold<int>(0, (sum, i) => sum + i.steps);
    final remaining = prefs.stepGoal - todaySteps;
    if (remaining <= 0) return;

    _lastMoveReminder = now;
    await _notifications.moveReminder(remaining);
  }

  Future<void> _battery(PreferenceRow prefs, DateTime now) async {
    if (!prefs.lowBatteryAlert) return;
    if (_alreadyToday(_lastBatteryWarning, now)) return;

    final status = _repository.currentStatus;
    final battery = status.battery;
    if (battery == null || status.charging) return;

    // Two things are worth interrupting someone for: a charge that is low,
    // and a charge that has just fallen off a cliff. The threshold alone is
    // not enough on this firmware — it holds at 100 for days and then drops
    // in a single step, which can clear the threshold between two polls and
    // give no warning at all.
    final recent = await _database.recentBatteryReadings(limit: 2);
    final collapsed =
        recent.length == 2 &&
        recent[1].level - recent.first.level >= _batteryCollapseDrop;
    if (battery > _lowBatteryThreshold && !collapsed) return;

    _lastBatteryWarning = now;
    await _notifications.lowBattery(battery);
  }
}
