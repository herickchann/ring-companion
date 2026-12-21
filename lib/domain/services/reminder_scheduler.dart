import 'package:ring_companion/domain/services/recovery_alert_policy.dart';
// ignore_for_file: prefer_initializing_formals
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/ring_repository.dart';
import 'package:ring_companion/data/repositories/journal_repository.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/services/notification_service.dart';
import 'package:ring_companion/domain/services/reminder_plan.dart';
import 'package:ring_companion/domain/services/insight_engine.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';

class ReminderScheduler {
  ReminderScheduler({
    required AppDatabase database,
    required NotificationService notifications,
    required RingRepository repository,
    this.tick = const Duration(minutes: 5),
    DateTime Function()? clock,
  }) : _database = database,
       _notifications = notifications,
       _repository = repository,
       _clock = clock ?? DateTime.now;
  final AppDatabase _database;
  final NotificationService _notifications;
  final RingRepository _repository;
  final DateTime Function() _clock;
  final Duration tick;
  Timer? _timer;
  bool _running = false;
  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(tick, (_) => unawaited(runNow()));
    unawaited(runNow());
  }

  void stop() {
    _timer?.cancel();
  }

  String _day(DateTime now) => '${now.year}-${now.month}-${now.day}';
  Future<bool> _claim(String category, DateTime now) async {
    final key = 'notification:$category:${_day(now)}';
    if (await _database.document(key) != null) return false;
    await _database.putDocument(key, {'at': now.toUtc().toIso8601String()});
    return true;
  }

  Future<void> runNow() async {
    if (_running) return;
    _running = true;
    try {
      final now = _clock();
      final prefs = await _database.getPreferences();
      final routine = await _database.document('routine-settings') ?? {};
      final history = await _repository.metrics.history(
        days: 14,
        endingAt: now,
      );
      final schedule = const SleepScheduleService().analyze(
        history,
        now: now,
        goalMinutes: prefs.sleepGoalMinutes,
        wakeMinutes: routine['wakeMinutes'] as int?,
        bedtimeOverride: routine['bedtimeMinutes'] as int?,
      );
      final bedMinute = schedule.bedtime.hour * 60 + schedule.bedtime.minute;
      final signature = jsonEncode({
        'day': _day(now),
        'offset': now.timeZoneOffset.inMinutes,
        'bed': bedMinute,
        'bedEnabled': prefs.bedtimeReminder,
        'caffeine': routine['caffeineReminder'] == true,
        'lead': routine['caffeineLeadHours'] ?? 9,
      });
      final old = await _database.document('scheduled-reminders');
      if (old?['signature'] != signature) {
        for (var i = 0; i < 7; i++) {
          await _notifications.cancel(500 + i);
          await _notifications.cancel(700 + i);
        }
        final planned = planReminders(
          now: now,
          bedtimeMinutes: bedMinute,
          bedtimeEnabled: prefs.bedtimeReminder,
          caffeineEnabled: routine['caffeineReminder'] == true,
          caffeineLeadHours:
              (routine['caffeineLeadHours'] as num?)?.toDouble() ?? 9,
        );
        var success = true;
        for (final item in planned) {
          if (!await _notifications.schedule(
            item.id,
            item.at,
            item.title,
            item.body,
          )) {
            success = false;
          }
        }
        if (success) {
          await _database.putDocument('scheduled-reminders', {
            'signature': signature,
            'horizonDays': 7,
          }, healthData: false);
        }
      }
      if (now.hour >= 6 &&
          now.hour <= 10 &&
          _repository.isConnected &&
          await _claim('morning-sync', now)) {
        await _repository.syncNow();
      }
      if (prefs.morningSummary && now.hour >= 7 && now.hour <= 11) {
        final readiness = await _database.scoreFor(
          ScoreKind.readiness,
          startOfDay(now),
        );
        final insight = const InsightEngine().recommend(
          now: now,
          metrics: history.firstOrNull,
          readiness: readiness,
          schedule: schedule,
          restMode: routine['restMode'] == true,
          journal: await JournalRepository(_database).entries(),
          caffeineHalfLife:
              (routine['caffeineHalfLife'] as num?)?.toDouble() ?? 5,
          caffeineLeadHours:
              (routine['caffeineLeadHours'] as num?)?.toDouble() ?? 9,
        );
        // Missing/stale nights do not generate health advice notifications.
        if (readiness?.isReady == true &&
            insight != null &&
            await _claim('daily-action', now)) {
          final feedback = await _database.document(
            'insight-feedback:${insight.id}',
          );
          final snooze = DateTime.tryParse(
            feedback?['snoozeUntil'] as String? ?? '',
          );
          final recoveryCue =
              insight.id.endsWith(':readiness') ||
              insight.id.endsWith(':strain');
          final previous = recoveryCue
              ? await _database.document('notification:recovery:last')
              : null;
          final state = insight.evidence['level'] as String? ?? 'low-readiness';
          final allowed =
              !recoveryCue ||
              const RecoveryAlertPolicy().allows(
                now: now,
                state: state,
                lastState: previous?['state'] as String?,
                lastAt: DateTime.tryParse(previous?['at'] as String? ?? ''),
              );
          if (feedback?['dismissed'] != true &&
              snooze?.isAfter(now) != true &&
              allowed) {
            await _notifications.show(101, insight.title, insight.detail);
            if (recoveryCue) {
              await _database.putDocument('notification:recovery:last', {
                'at': now.toUtc().toIso8601String(),
                'state': state,
              });
            }
          }
        }
      }
      final status = _repository.currentStatus;
      final age = status.batteryReadAt == null
          ? null
          : now.difference(status.batteryReadAt!);
      if (prefs.lowBatteryAlert &&
          !status.charging &&
          status.battery != null &&
          status.battery! <= 20 &&
          age != null &&
          !age.isNegative &&
          age <= const Duration(minutes: 15) &&
          await _claim('battery', now)) {
        await _notifications.lowBattery(status.battery!);
      }
      // Historical sparse buckets cannot establish that the wearer was still.
      // Move reminders remain suppressed until an observed interval can prove it.
    } on Object catch (error) {
      debugPrint('Reminder reconciliation failed: $error');
    } finally {
      _running = false;
    }
  }
}
