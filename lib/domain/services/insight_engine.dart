import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/journal_entry.dart';
import 'package:ring_companion/domain/services/caffeine_service.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';

class DailyInsight {
  const DailyInsight({
    required this.id,
    required this.title,
    required this.detail,
    required this.action,
    required this.route,
    required this.expiresAt,
    required this.evidence,
  });
  final String id, title, detail, action, route;
  final DateTime expiresAt;
  final Map<String, Object?> evidence;
}

class InsightEngine {
  const InsightEngine();
  DailyInsight? recommend({
    required DateTime now,
    DailyMetrics? metrics,
    DailyScore? readiness,
    SleepSchedule? schedule,
    StrainReport? strain,
    bool restMode = false,
    Iterable<JournalEntry> journal = const [],
    double caffeineHalfLife = 5,
    double caffeineLeadHours = 9,
  }) {
    final expires = DateTime(now.year, now.month, now.day + 1);
    DailyInsight insight(
      String id,
      String title,
      String detail,
      String action,
      String route,
      Map<String, Object?> evidence,
    ) => DailyInsight(
      id: '${now.year}-${now.month}-${now.day}:$id',
      title: title,
      detail: detail,
      action: action,
      route: route,
      expiresAt: expires,
      evidence: {'ruleVersion': 2, 'date': now.toIso8601String(), ...evidence},
    );
    if (metrics == null || !metrics.hasAnyData) {
      return insight(
        'sync',
        'Bring your record up to date',
        'There are no readings for today. A sync may recover stored history.',
        'Open ring',
        '/settings',
        {'coverage': 'no-current-data'},
      );
    }
    if (restMode) {
      return insight(
        'rest',
        'Make room for rest',
        'Rest mode is on. Your record is still being collected; movement goals can wait.',
        'Review your routine',
        '/habits',
        {'restMode': true},
      );
    }
    if (strain?.isNotable == true) {
      return insight(
        'strain',
        'Check how you feel today',
        strain!.sentence,
        'Review the signals',
        '/body',
        {'level': strain.level.name, 'nights': strain.readableNights},
      );
    }
    if (schedule != null &&
        schedule.recordedDays >= 4 &&
        schedule.shortfallMinutes >= 120) {
      return insight(
        'shortfall',
        'Protect tonight’s sleep window',
        '${schedule.shortfallMinutes ~/ 60}h ${schedule.shortfallMinutes % 60}m short of your chosen goal across ${schedule.recordedDays} recorded days. Missing days are unknown.',
        'Review bedtime',
        '/schedule',
        {
          'shortfallMinutes': schedule.shortfallMinutes,
          'recordedDays': schedule.recordedDays,
        },
      );
    }
    final currentScore =
        readiness != null &&
        readiness.isReady &&
        readiness.date.year == now.year &&
        readiness.date.month == now.month &&
        readiness.date.day == now.day;
    if (currentScore && readiness.value < 70) {
      return insight(
        'readiness',
        'Consider a gentler day',
        readiness.summary,
        'See contributors',
        '/score/readiness',
        {'score': readiness.value, 'algorithm': readiness.algorithm},
      );
    }
    if (schedule != null) {
      const caffeine = CaffeineService();
      final cutoff = caffeine.cutoff(
        schedule.bedtime,
        leadHours: caffeineLeadHours,
      );
      final projection = caffeine.estimate(
        journal.where((entry) => !entry.at.isAfter(now)),
        schedule.bedtime,
        halfLifeHours: caffeineHalfLife,
      );
      // A small planning cue, not a measured clearance or safe-dose threshold.
      if (!now.isBefore(cutoff) && projection.milligrams >= 25) {
        return insight(
          'caffeine',
          'Check tonight’s caffeine estimate',
          'Your logs project about ${projection.milligrams.round()} mg at your planned bedtime using a ${caffeineHalfLife.toStringAsFixed(1)}-hour half-life. This is a model, not a ring measurement.',
          'Review caffeine logs',
          '/habits',
          {
            'projectedMg': projection.milligrams,
            'assumedHalfLifeHours': caffeineHalfLife,
            'planningLeadHours': caffeineLeadHours,
            'planningCueMg': 25,
          },
        );
      }
      return insight(
        'routine',
        'Keep a routine that works for you',
        'Your next planned sleep window starts around ${schedule.bedtime.hour.toString().padLeft(2, '0')}:${schedule.bedtime.minute.toString().padLeft(2, '0')}. You can adjust it to fit your day.',
        'Review your routine',
        '/schedule',
        {
          'bedtime': schedule.bedtime.toIso8601String(),
          'recordedDays': schedule.recordedDays,
        },
      );
    }
    return null;
  }
}
