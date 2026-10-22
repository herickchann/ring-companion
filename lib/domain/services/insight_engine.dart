import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/journal_entry.dart';
import 'package:ring_companion/domain/services/caffeine_service.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';
import 'package:intl/intl.dart';

class DailyInsight {
  const DailyInsight({
    required this.id,
    required this.title,
    required this.detail,
    required this.action,
    required this.route,
    required this.expiresAt,
    required this.evidence,
    required this.explanation,
  });
  final String id, title, detail, action, route;
  final String explanation;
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
    String time(DateTime date) => DateFormat.jm().format(date);
    String duration(int minutes) => minutes % 60 == 0
        ? '${minutes ~/ 60}h'
        : '${minutes ~/ 60}h ${minutes % 60}m';
    final wakeTime = schedule == null
        ? ''
        : time(
            DateTime(
              now.year,
              now.month,
              now.day,
              schedule.wakeMinutes ~/ 60,
              schedule.wakeMinutes % 60,
            ),
          );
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
      evidence: {'ruleVersion': 3, 'date': now.toIso8601String(), ...evidence},
      explanation: switch (id) {
        'sync' =>
          'There are no recorded readings for today. Connecting your ring and syncing can bring across history stored on the ring.',
        'rest' =>
          'You turned on rest mode. It pauses movement goals while your readings continue to be recorded.',
        'strain' =>
          'Eligible readings differ from your personal reference. Open the signals to see what changed; checking how you feel adds context.',
        'shortfall' =>
          'This compares usable sleep records from the past seven days with your selected sleep goal. Confirmed naps count once, and missing days are left out.',
        'readiness' =>
          'Your current readiness score is below 70. Open its contributors to see which available signals affected it.',
        'caffeine' =>
          'Your logged drinks are used to estimate caffeine remaining at your planned bedtime. The estimate uses your editable half-life assumption; the ring does not measure caffeine.',
        'routine' =>
          schedule?.hasPersonalPlan != true
              ? 'A sleep plan gives bedtime suggestions and optional wind-down reminders a target. You can choose a wake time and sleep goal on the next screen.'
              : schedule!.bedtimeCustomized
              ? 'This uses your custom bedtime. Your wake time and sleep goal are shown in the sleep plan so you can check that they fit together.'
              : 'Bedtime is calculated from your ${duration(schedule.goalMinutes)} sleep goal and ${schedule.learnedWake ? 'usual recorded' : 'selected'} $wakeTime wake time. You can change either in your sleep plan.',
        _ => detail,
      },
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
        'Manage rest mode',
        '/activity',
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
        'Adjust sleep plan',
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
          '/habits?tab=caffeine',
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
        schedule.hasPersonalPlan ? 'Your planned bedtime' : 'Plan your sleep',
        !schedule.hasPersonalPlan
            ? 'Choose a wake time and sleep goal to get a bedtime suggestion.'
            : schedule.bedtimeCustomized
            ? 'Your next bedtime is ${time(schedule.bedtime)}. Wake time: $wakeTime. Sleep goal: ${duration(schedule.goalMinutes)}.'
            : 'Aim for ${time(schedule.bedtime)} to allow ${duration(schedule.goalMinutes)} before your ${schedule.learnedWake ? 'usual' : 'planned'} $wakeTime wake time.',
        schedule.hasPersonalPlan ? 'Adjust sleep plan' : 'Set sleep plan',
        '/schedule',
        {
          'bedtime': schedule.bedtime.toIso8601String(),
          'recordedDays': schedule.recordedDays,
          'sleepGoalMinutes': schedule.goalMinutes,
          'wakeMinutes': schedule.wakeMinutes,
          'bedtimeCustomized': schedule.bedtimeCustomized,
        },
      );
    }
    return null;
  }
}
