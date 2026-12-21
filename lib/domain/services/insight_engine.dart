import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/journal_entry.dart';
import 'package:ring_companion/domain/services/caffeine_service.dart';
import 'package:ring_companion/domain/services/day_brief.dart';
import 'package:ring_companion/domain/services/movement_goal_service.dart';
import 'package:ring_companion/domain/services/sleep_debt_service.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';
import 'package:ring_companion/domain/services/trend_engine.dart';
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

  /// Recovery and planning cues stop being useful once the day is mostly over.
  static const _dayEndsHour = 18;
  static const _movementFromHour = 14;

  /// Longest shortfall a single walk can reasonably close, in steps.
  static const _walkableSteps = 4500;

  /// How long after bedtime a reminder of it still helps.
  static const _pastBedtime = Duration(hours: 3);

  /// A usual bedtime this many minutes later than before is worth raising.
  static const _laterBedtime = 60;

  /// Bedtimes spread wider than this, in minutes, are worth raising.
  static const _irregularBedtime = 60;

  /// The most relevant suggestion, or null when nothing applies.
  DailyInsight? recommend({
    required DateTime now,
    DailyMetrics? metrics,
    DailyScore? readiness,
    SleepSchedule? schedule,
    StrainReport? strain,
    MovementGoal? movementGoal,
    MetricTrend? bedtimeTrend,
    MetricTrend? sleepTrend,
    bool restMode = false,
    Iterable<JournalEntry> journal = const [],
    double caffeineHalfLife = 5,
    double caffeineLeadHours = 9,
  }) => suggestions(
    now: now,
    metrics: metrics,
    readiness: readiness,
    schedule: schedule,
    strain: strain,
    movementGoal: movementGoal,
    bedtimeTrend: bedtimeTrend,
    sleepTrend: sleepTrend,
    restMode: restMode,
    journal: journal,
    caffeineHalfLife: caffeineHalfLife,
    caffeineLeadHours: caffeineLeadHours,
  ).firstOrNull;

  /// Everything today's readings and the time of day call for, most pressing
  /// first, so hiding one uncovers the next.
  List<DailyInsight> suggestions({
    required DateTime now,
    DailyMetrics? metrics,
    DailyScore? readiness,
    SleepSchedule? schedule,
    StrainReport? strain,
    MovementGoal? movementGoal,
    MetricTrend? bedtimeTrend,
    MetricTrend? sleepTrend,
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
      Map<String, Object?> evidence, {
      DateTime? day,
    }) => DailyInsight(
      id: '${(day ?? now).year}-${(day ?? now).month}-${(day ?? now).day}:$id',
      title: title,
      detail: detail,
      action: action,
      route: route,
      expiresAt: expires,
      evidence: {'ruleVersion': 5, 'date': now.toIso8601String(), ...evidence},
      explanation: switch (id) {
        'sync' =>
          'Nothing has come in from your ring today. It stores recent history, so a sync should catch you up.',
        'rest' =>
          'You turned on rest mode, so movement goals are paused. Your ring keeps recording.',
        'strain' =>
          'Your overnight readings were off your usual. Open them to see which ones.',
        'later-bedtime' =>
          'Your bedtimes over the last week, against the four weeks before. It only shows up when the change is bigger than your normal ups and downs.',
        'shortfall' =>
          'Your last 14 days of sleep against your goal. Long nights and confirmed naps pay back short ones, and missing days don’t count.',
        'bedtime' => 'Based on the bedtime in your sleep plan.',
        'missing-sleep' =>
          'Your ring has readings for today, but none of last night’s sleep.',
        'movement' =>
          'Today’s steps against your goal, at about 100 steps a minute.',
        'regularity' =>
          'How much your bedtimes varied over the last seven nights.',
        'settling' =>
          'You had at least two nights off your usual, and now you’re back.',
        'ready' =>
          'Your readiness is 85 or higher. How you feel still matters more.',
        'readiness' =>
          'Your readiness is below 70. Open it to see what pulled it down.',
        'caffeine' =>
          'Worked out from the drinks you logged and your half-life setting. Your ring can’t measure caffeine.',
        'routine' =>
          schedule?.hasPersonalPlan != true
              ? 'Pick a wake time and a sleep goal, and you’ll get a bedtime to aim for.'
              : schedule!.bedtimeCustomized
              ? 'This is the custom bedtime you set in your sleep plan.'
              : 'Bedtime is calculated from your ${duration(schedule.goalMinutes)} sleep goal and ${schedule.learnedWake ? 'usual recorded' : 'selected'} $wakeTime wake time. You can change either in your sleep plan.',
        _ => detail,
      },
    );
    bool isToday(DateTime date) =>
        date.year == now.year && date.month == now.month && date.day == now.day;
    final found = <DailyInsight>[];

    // An empty record in the small hours is a day that has only just begun.
    final hasData = metrics?.hasAnyData ?? false;
    if (!hasData && now.hour >= 5) {
      found.add(
        insight(
          'sync',
          'Sync your ring',
          'Nothing from your ring yet today. A sync should catch you up.',
          'Open ring',
          '/settings',
          {'coverage': 'no-current-data'},
        ),
      );
    }
    if (restMode) {
      found.add(
        insight(
          'rest',
          'Take it easy',
          'Rest mode is on. Goals can wait.',
          'Manage rest mode',
          '/activity',
          {'restMode': true},
        ),
      );
    }
    final isStrained =
        strain?.level == StrainLevel.watch ||
        strain?.level == StrainLevel.strained;
    if (isStrained) {
      found.add(
        insight(
          'strain',
          'How are you feeling?',
          strain!.sentence,
          'See what changed',
          '/body',
          {'level': strain.level.name, 'nights': strain.readableNights},
        ),
      );
    }
    if (schedule != null && schedule.hasPersonalPlan) {
      final next = schedule.bedtime;
      final previous = DateTime(
        next.year,
        next.month,
        next.day - 1,
        next.hour,
        next.minute,
      );
      final isPast = now.difference(previous) <= _pastBedtime;
      if (isPast || !now.isBefore(schedule.windDown)) {
        final bedtime = isPast ? previous : next;
        found.add(
          insight(
            'bedtime',
            isPast ? 'Past your planned bedtime' : 'Time to wind down',
            isPast
                ? 'You planned to be in bed at ${time(bedtime)}. There’s still time to get some of your ${duration(schedule.goalMinutes)} in.'
                : 'Bedtime is ${time(bedtime)}, in ${(bedtime.difference(now).inSeconds / 60).ceil()} minutes.',
            'Open sleep plan',
            '/schedule',
            {'bedtime': bedtime.toIso8601String()},
            // One evening is one suggestion, even across midnight.
            day: bedtime,
          ),
        );
      }
    }
    if (hasData &&
        !metrics!.hasSleep &&
        schedule != null &&
        schedule.recordedDays >= 3 &&
        now.hour * 60 + now.minute >= schedule.wakeMinutes + 120) {
      found.add(
        insight(
          'missing-sleep',
          'Last night’s sleep is missing',
          'Try a sync. If it’s still missing, check your ring was charged and snug overnight.',
          'Open ring',
          '/settings',
          {'recordedDays': schedule.recordedDays},
        ),
      );
    }
    final hasLaterBedtime =
        bedtimeTrend != null &&
        bedtimeTrend.isClear &&
        bedtimeTrend.change! >= _laterBedtime;
    if (hasLaterBedtime) {
      final clock = BaselineMetric.bedtimeClockMinutes(bedtimeTrend.typical);
      final usual = time(
        DateTime(now.year, now.month, now.day, clock ~/ 60, clock % 60),
      );
      final lostSleep = sleepTrend != null && sleepTrend.isClear
          ? -sleepTrend.change!.round()
          : 0;
      found.add(
        insight(
          'later-bedtime',
          'Your bedtime has moved later',
          'You’ve been falling asleep around $usual, ${duration(bedtimeTrend.change!.round())} later than before.'
              '${lostSleep > 0 ? ' It’s costing you about ${duration(lostSleep)} of sleep a night.' : ''}',
          'Adjust sleep plan',
          '/schedule',
          {
            'bedtimeChangeMinutes': bedtimeTrend.change!.round(),
            'sleepChangeMinutes': sleepTrend?.change?.round(),
          },
        ),
      );
    }
    final hasShortfall =
        schedule != null &&
        schedule.debt.isReady &&
        schedule.debt.level.index >= SleepDebtLevel.moderate.index;
    if (hasShortfall) {
      // Half an hour is easier to find; an hour only when that drags on.
      final extra = schedule.debt.nightsToClear(30) <= 14 ? 30 : 60;
      final nights = schedule.debt.nightsToClear(extra);
      found.add(
        insight(
          'shortfall',
          'Get to bed a little earlier',
          'You’re ${duration(schedule.debt.minutes)} short over the last two weeks. An extra ${duration(extra)} a night would clear it in about $nights nights.',
          'Adjust sleep plan',
          '/schedule',
          {
            'debtMinutes': schedule.debt.minutes,
            'recordedDays': schedule.debt.recordedDays,
          },
        ),
      );
    }
    final currentReadiness =
        readiness != null && readiness.isReady && isToday(readiness.date)
        ? readiness
        : null;
    final goalSteps = movementGoal?.steps;
    if (currentReadiness != null &&
        currentReadiness.value < 70 &&
        !restMode &&
        now.hour < _dayEndsHour) {
      found.add(
        insight(
          'readiness',
          'Maybe take it easier today',
          '${_heldBack(currentReadiness)}'
              '${goalSteps == null ? '' : ' Today’s step goal is ${_count.format(goalSteps)}.'}',
          'See why',
          '/score/readiness',
          {
            'score': currentReadiness.value,
            'algorithm': currentReadiness.algorithm,
          },
        ),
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
        found.add(
          insight(
            'caffeine',
            'You may still have caffeine in you',
            'About ${projection.milligrams.round()} mg could still be in your system at bedtime. That’s an estimate from what you logged.',
            'Review caffeine logs',
            '/habits?tab=caffeine',
            {
              'projectedMg': projection.milligrams,
              'assumedHalfLifeHours': caffeineHalfLife,
              'planningLeadHours': caffeineLeadHours,
              'planningCueMg': 25,
            },
          ),
        );
      }
    }
    if (goalSteps != null &&
        !isStrained &&
        // Not beside a suggestion to take the day gently.
        (currentReadiness == null || currentReadiness.value >= 70) &&
        now.hour >= _movementFromHour &&
        (schedule == null ||
            schedule.bedtime.difference(now) > const Duration(hours: 2)) &&
        _hasRecentActivity(metrics, now)) {
      final remaining = goalSteps - metrics!.steps;
      if (metrics.steps > 0 && remaining > 0 && remaining <= _walkableSteps) {
        found.add(
          insight(
            'movement',
            'You’re close to your step goal',
            DayBrief.activitySentence(
              metrics.steps,
              goal: goalSteps,
              isToday: true,
            ),
            'See today’s activity',
            '/activity',
            {'steps': metrics.steps, 'goal': goalSteps},
          ),
        );
      }
    }
    final spread = schedule?.bedtimeSpread;
    final hasIrregularBedtime = spread != null && spread >= _irregularBedtime;
    if (hasIrregularBedtime && !hasLaterBedtime) {
      found.add(
        insight(
          'regularity',
          'Your bedtime’s been shifting',
          'Your bedtime moved around by about ±${duration((spread / 5).round() * 5)} this week. A steadier bedtime can help you sleep better.',
          'Open sleep plan',
          '/schedule',
          {'bedtimeSpreadMinutes': spread.round()},
        ),
      );
    }
    if (strain?.level == StrainLevel.settling) {
      found.add(
        insight(
          'settling',
          strain!.headline,
          strain.sentence,
          'See what changed',
          '/body',
          {'level': strain.level.name, 'nights': strain.readableNights},
        ),
      );
    }
    if (currentReadiness != null &&
        currentReadiness.value >= 85 &&
        goalSteps != null &&
        !isStrained &&
        // Settled signals are not the whole picture while sleep is slipping.
        !hasLaterBedtime &&
        !hasShortfall &&
        !hasIrregularBedtime &&
        now.hour < _dayEndsHour) {
      found.add(
        insight(
          'ready',
          'You’re looking good today',
          'Readiness is ${currentReadiness.value}. If you feel good, go for it. Your step goal is ${_count.format(goalSteps)}.',
          'See why',
          '/score/readiness',
          {
            'score': currentReadiness.value,
            'algorithm': currentReadiness.algorithm,
          },
        ),
      );
    }
    if (found.isEmpty && schedule != null) {
      found.add(
        insight(
          'routine',
          schedule.hasPersonalPlan ? 'Your planned bedtime' : 'Plan your sleep',
          !schedule.hasPersonalPlan
              ? 'Choose a wake time and sleep goal to get a bedtime suggestion.'
              : schedule.bedtimeCustomized
              ? 'In bed by ${time(schedule.bedtime)}, up at $wakeTime. Your goal is ${duration(schedule.goalMinutes)}.'
              : 'Aim for ${time(schedule.bedtime)} to allow ${duration(schedule.goalMinutes)} before you’re up at $wakeTime.',
          schedule.hasPersonalPlan ? 'Adjust sleep plan' : 'Set sleep plan',
          '/schedule',
          {
            'bedtime': schedule.bedtime.toIso8601String(),
            'recordedDays': schedule.recordedDays,
            'sleepGoalMinutes': schedule.goalMinutes,
            'wakeMinutes': schedule.wakeMinutes,
            'bedtimeCustomized': schedule.bedtimeCustomized,
          },
        ),
      );
    }
    return found;
  }

  static final _count = NumberFormat.decimalPattern();

  /// The contributors that cost [score] the most points, in a sentence.
  static String _heldBack(DailyScore score) {
    final costly =
        score.contributors.where((c) => c.weight - c.earned >= 5).toList()
          ..sort(
            (a, b) => (b.weight - b.earned).compareTo(a.weight - a.earned),
          );
    final names = costly
        .take(2)
        .map(
          (c) => switch (c.label) {
            'Resting heart rate' => 'resting heart rate',
            'Ring HRV deviation' => 'HRV',
            'Skin temperature' => 'skin temperature',
            'Last night' => 'last night’s sleep',
            'Sleep balance' => 'sleep over the last two weeks',
            final label => label.toLowerCase(),
          },
        );
    return names.isEmpty
        ? 'Readiness is ${score.value}.'
        : 'Readiness is ${score.value}, mostly because of ${names.join(' and ')}.';
  }

  /// Whether today's steps are current enough to say how many remain. The
  /// ring logs by the hour, so the latest bucket can be over an hour old.
  static bool _hasRecentActivity(DailyMetrics? metrics, DateTime now) =>
      metrics != null &&
      metrics.activityIntervals.any(
        (interval) =>
            now.difference(interval.timestamp) <= const Duration(hours: 3),
      );
}
