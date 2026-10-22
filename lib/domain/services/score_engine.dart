import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/services/heart_rate_quality.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/baseline_engine.dart';

/// Turns a day's measurements into the three headline scores.
///
/// Two rules shape everything here. First, no contributor is scored in
/// absolute terms where a personal baseline exists — the question is always
/// "compared to your normal", which is what makes the number mean anything.
/// Second, a contributor with no data is *dropped and the rest re-weighted*,
/// never silently defaulted, so a score never implies knowledge the app does
/// not have.
class ScoreEngine {
  const ScoreEngine();

  /// Below this many nights of sleep history, sleep and readiness report
  /// progress toward a baseline instead of a number.
  static const requiredNights = BaselineEngine.requiredNights;

  // Ideal targets used only where no personal baseline is available yet.
  static const _idealEfficiency = 0.90;
  static const _weeklyActiveMinutesTarget = 150.0;
  static const _weeklyTrainingDaysTarget = 4.0;

  // --------------------------------------------------------------- helpers

  /// Maps a z-score onto a 0..1 ratio where being above the personal mean is
  /// good. Two standard deviations below scores zero; half a deviation above
  /// scores full.
  double _rampUp(double z) => ((z + 2.0) / 2.5).clamp(0.0, 1.0);

  /// The same ramp for metrics where lower is better, such as resting heart
  /// rate and stress.
  double _rampDown(double z) => _rampUp(-z);

  /// For metrics where any departure from normal is the signal, in either
  /// direction — body temperature above all.
  double _deviation(double z) => (1 - (z.abs() / 2.0)).clamp(0.0, 1.0);

  double _ratio(num value, num target) =>
      target <= 0 ? 0 : (value / target).clamp(0.0, 1.0).toDouble();

  String _signed(double value, {int decimals = 1, String unit = ''}) {
    final sign = value >= 0 ? '+' : '−';
    return '$sign${value.abs().toStringAsFixed(decimals)}$unit';
  }

  /// Combines contributors, re-weighting around any that had no data.
  DailyScore _assemble({
    required ScoreKind kind,
    required DateTime date,
    required List<ScoreContributor> contributors,
    required String Function(int value) summarise,
    int nightsRecorded = 0,
  }) {
    if (contributors.isEmpty) {
      return DailyScore.unavailable(
        kind: kind,
        date: date,
        availability: ScoreAvailability.noData,
        nightsRecorded: nightsRecorded,
        nightsRequired: requiredNights,
      );
    }

    final totalWeight = contributors.fold<double>(
      0,
      (sum, c) => sum + c.weight,
    );
    final earned = contributors.fold<double>(0, (sum, c) => sum + c.earned);
    final value = totalWeight <= 0
        ? 0
        : (earned / totalWeight * 100).round().clamp(0, 100);

    return DailyScore(
      kind: kind,
      date: date,
      value: value,
      contributors: contributors,
      availability: ScoreAvailability.ready,
      nightsRecorded: nightsRecorded,
      nightsRequired: requiredNights,
      summary: summarise(value),
    );
  }

  // ------------------------------------------------------------------ sleep

  DailyScore sleepScore({
    required DailyMetrics today,
    required Map<String, MetricBaseline> baselines,
    required UserProfile profile,
    required int nightsRecorded,
    List<DailyMetrics> recent = const [],
  }) {
    final session = today.sleep;
    if (session == null || session.asleepMinutes <= 0 || !session.isUsable) {
      return DailyScore.unavailable(
        kind: ScoreKind.sleep,
        date: today.date,
        availability: ScoreAvailability.noData,
        nightsRecorded: nightsRecorded,
        nightsRequired: requiredNights,
        summary: session == null
            ? 'Wear your ring overnight to see a sleep score.'
            : 'Sleep is recorded, but too much of its duration is unclassified. '
                  'Check the recorded times or sync again.',
      );
    }
    if (nightsRecorded < requiredNights) {
      return DailyScore.unavailable(
        kind: ScoreKind.sleep,
        date: today.date,
        availability: ScoreAvailability.buildingBaseline,
        nightsRecorded: nightsRecorded,
        nightsRequired: requiredNights,
        summary:
            'Building your baseline — '
            '$nightsRecorded of $requiredNights nights.',
      );
    }

    final contributors = <ScoreContributor>[
      _sleepDuration(session, profile),
      if (session.hasUsableStages) ...[
        _sleepEfficiency(session),
        _sleepRestfulness(session),
      ],
    ];

    final recentStart = DateTime(
      today.date.year,
      today.date.month,
      today.date.day - 13,
    );
    final sessions = [today, ...recent]
        .where(
          (d) =>
              !d.date.isBefore(recentStart) &&
              !d.date.isAfter(today.date) &&
              d.sleep?.isUsable == true,
        )
        .map((d) => d.sleep!)
        .toList();
    final bedSpread = SleepScheduleService.spread(
      sessions.map((s) => SleepScheduleService.minuteOfDay(s.start).toDouble()),
    );
    final wakeSpread = SleepScheduleService.spread(
      sessions.map((s) => SleepScheduleService.minuteOfDay(s.end).toDouble()),
    );
    if (bedSpread != null && wakeSpread != null) {
      contributors.add(
        ScoreContributor(
          label: 'Regularity',
          earned: 20 * (1 - ((bedSpread + wakeSpread) / 2 / 120)).clamp(0, 1),
          weight: 20,
          detail:
              '${sessions.length} recorded sleeps; bedtime spread ${bedSpread.round()} min, wake spread ${wakeSpread.round()} min',
          value: (bedSpread + wakeSpread) / 2,
          baseline: 0,
        ),
      );
    }

    return _assemble(
      kind: ScoreKind.sleep,
      date: today.date,
      contributors: contributors,
      nightsRecorded: nightsRecorded,
      summarise: (value) {
        final hours = session.asleepMinutes ~/ 60;
        final minutes = session.asleepMinutes % 60;
        if (!session.hasUsableStages) {
          return '${hours}h ${minutes}m recorded. This estimate uses sleep duration '
              'and timing; stage coverage is too limited to assess restfulness.';
        }
        if (value >= 85) {
          return '${hours}h ${minutes}m asleep with a settled sleep pattern.';
        }
        if (session.wakeEpisodes >= 3) {
          return '${hours}h ${minutes}m asleep, broken by '
              '${session.wakeEpisodes} wake-ups.';
        }
        if (session.asleepMinutes < profile.sleepGoalMinutes - 45) {
          return '${hours}h ${minutes}m asleep — short of your '
              '${profile.sleepGoalMinutes ~/ 60}h goal.';
        }
        return '${hours}h ${minutes}m asleep.';
      },
    );
  }

  ScoreContributor _sleepDuration(SleepSession session, UserProfile profile) {
    const weight = 45.0;
    final ratio = _ratio(session.asleepMinutes, profile.sleepGoalMinutes);
    final hours = session.asleepMinutes ~/ 60;
    final minutes = session.asleepMinutes % 60;
    return ScoreContributor(
      label: 'Total sleep',
      earned: weight * ratio,
      weight: weight,
      detail:
          '${hours}h ${minutes}m of a '
          '${profile.sleepGoalMinutes ~/ 60}h goal',
      value: session.asleepMinutes.toDouble(),
      baseline: profile.sleepGoalMinutes.toDouble(),
    );
  }

  ScoreContributor _sleepEfficiency(SleepSession session) {
    const weight = 20.0;
    final ratio = _ratio(session.efficiency, _idealEfficiency);
    return ScoreContributor(
      label: 'Efficiency',
      earned: weight * ratio,
      weight: weight,
      detail: '${(session.efficiency * 100).round()}% of time in bed asleep',
      value: session.efficiency * 100,
      baseline: _idealEfficiency * 100,
    );
  }

  ScoreContributor _sleepRestfulness(SleepSession session) {
    const weight = 15.0;
    final episodes = session.wakeEpisodes;
    final ratio = (1 - (episodes / 6)).clamp(0.0, 1.0);
    return ScoreContributor(
      label: 'Restfulness',
      earned: weight * ratio,
      weight: weight,
      detail: episodes == 0
          ? 'Slept through the night'
          : '$episodes wake-up${episodes == 1 ? '' : 's'}, '
                '${session.awakeMinutes} min awake',
      value: episodes.toDouble(),
      baseline: 0,
    );
  }

  // -------------------------------------------------------------- readiness

  DailyScore readinessScore({
    required DailyMetrics today,
    required DailyMetrics? yesterday,
    required List<DailyMetrics> recent,
    required Map<String, MetricBaseline> baselines,
    required UserProfile profile,
    required DailyScore sleep,
    required int nightsRecorded,
  }) {
    if (nightsRecorded < requiredNights) {
      return DailyScore.unavailable(
        kind: ScoreKind.readiness,
        date: today.date,
        availability: ScoreAvailability.buildingBaseline,
        nightsRecorded: nightsRecorded,
        nightsRequired: requiredNights,
        summary:
            'Building your baseline — '
            '$nightsRecorded of $requiredNights nights.',
      );
    }

    final qualifiedCardio =
        (today.restingHeartRate != null &&
            baselines[BaselineMetric.restingHeartRate]?.isUsable == true) ||
        (today.averageHrv != null &&
            baselines[BaselineMetric.hrv]?.isUsable == true);
    if (today.sleep?.isUsable != true || !qualifiedCardio) {
      return DailyScore.unavailable(
        kind: ScoreKind.readiness,
        date: today.date,
        availability: ScoreAvailability.noData,
        summary: 'Sync a night of sleep and heart data to estimate readiness.',
      );
    }
    final contributors = <ScoreContributor>[];

    final restingHeartRate = today.restingHeartRate;
    final rhrBaseline = baselines[BaselineMetric.restingHeartRate];
    if (restingHeartRate != null &&
        rhrBaseline != null &&
        rhrBaseline.isUsable) {
      final z = rhrBaseline.zScore(restingHeartRate);
      contributors.add(
        ScoreContributor(
          label: 'Resting heart rate',
          earned: 20 * (z < -3 ? _deviation(z / 3) : _rampDown(z)),
          weight: 20,
          detail:
              '${restingHeartRate.round()} bpm, '
              '${_signed(restingHeartRate - rhrBaseline.typical, decimals: 0)} '
              'vs your ${rhrBaseline.typical.round()} bpm baseline',
          value: restingHeartRate,
          baseline: rhrBaseline.typical,
        ),
      );
    }

    final hrv = today.averageHrv;
    final hrvBaseline = baselines[BaselineMetric.hrv];
    if (hrv != null && hrvBaseline != null && hrvBaseline.isUsable) {
      final z = hrvBaseline.zScore(hrv);
      contributors.add(
        ScoreContributor(
          label: 'Ring HRV deviation',
          earned: 15 * _rampUp(z),
          weight: 15,
          detail:
              '${hrv.round()} vendor units, '
              '${_signed(hrv - hrvBaseline.typical, decimals: 0, unit: ' units')} '
              'vs baseline',
          value: hrv,
          baseline: hrvBaseline.typical,
        ),
      );
    }

    final recentStart = DateTime(
      today.date.year,
      today.date.month,
      today.date.day - 14,
    );
    final recentHrv = recent
        .where(
          (d) =>
              !d.date.isBefore(recentStart) &&
              d.date.isBefore(today.date) &&
              d.averageHrv != null,
        )
        .map((d) => d.averageHrv!)
        .toList();
    if (recentHrv.length >= 7 && hrvBaseline != null && hrvBaseline.isUsable) {
      final average = recentHrv.reduce((a, b) => a + b) / recentHrv.length;
      contributors.add(
        ScoreContributor(
          label: 'Recent Ring HRV',
          earned: 5 * _rampUp(hrvBaseline.zScore(average)),
          weight: 5,
          detail:
              '${recentHrv.length} of 14 prior days; ${average.round()} vendor units against ${hrvBaseline.typical.round()}',
          value: average,
          baseline: hrvBaseline.typical,
        ),
      );
    }
    final temperature = today.skinTemperature;
    final tempBaseline = baselines[BaselineMetric.skinTemperature];
    if (temperature != null && tempBaseline != null && tempBaseline.isUsable) {
      final z = tempBaseline.zScore(temperature);
      final delta = temperature - tempBaseline.typical;
      contributors.add(
        ScoreContributor(
          label: 'Skin temperature',
          earned: 15 * _deviation(z),
          weight: 15,
          // Absolute finger temperature means nothing; the deviation does.
          detail: '${_signed(delta, unit: ' °C')} from your baseline',
          value: temperature,
          baseline: tempBaseline.typical,
        ),
      );
    }

    if (sleep.isReady) {
      contributors.add(
        ScoreContributor(
          label: 'Last night',
          earned: 15 * _ratio(sleep.value, 85),
          weight: 15,
          detail: 'Sleep score ${sleep.value}',
          value: sleep.value.toDouble(),
          baseline: 85,
        ),
      );
    }

    final sleepBalance = _sleepBalance(recent, profile);
    if (sleepBalance != null) contributors.add(sleepBalance);

    final strain = _previousDayStrain(yesterday, baselines);
    if (strain != null) contributors.add(strain);

    final recovery = _recoveryIndex(today);
    if (recovery != null) contributors.add(recovery);

    return _assemble(
      kind: ScoreKind.readiness,
      date: today.date,
      contributors: contributors,
      nightsRecorded: nightsRecorded,
      summarise: (value) => _readinessSummary(value, contributors),
    );
  }

  String _readinessSummary(int value, List<ScoreContributor> contributors) {
    // Lead with the weakest real signal rather than a generic sentiment.
    final sorted = [...contributors]
      ..sort((a, b) => a.ratio.compareTo(b.ratio));
    final weakest = sorted.firstOrNull;

    if (value >= 85) {
      return 'Your available signals are near your baseline. Check how you feel before planning today.';
    }
    if (weakest != null && weakest.ratio < 0.55) {
      return switch (weakest.label) {
        'Ring HRV deviation' =>
          '${weakest.detail}. This is below your usual range; consider a gentler day.',
        'Resting heart rate' => '${weakest.detail}. Consider an easy day.',
        'Skin temperature' =>
          '${weakest.detail} — skin temperature can vary with fit, environment and recovery.',
        'Last night' => 'Short on recovery sleep. Keep today light.',
        _ => '${weakest.label} is below your baseline: ${weakest.detail}.',
      };
    }
    return 'Close to your baseline across the board.';
  }

  ScoreContributor? _sleepBalance(
    List<DailyMetrics> recent,
    UserProfile profile,
  ) {
    if (recent.isEmpty) return null;
    final anchor = recent
        .map((d) => d.date)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final start = DateTime(anchor.year, anchor.month, anchor.day - 13);
    final nights = recent
        .where((d) => !d.date.isBefore(start) && d.sleep?.isUsable == true)
        .map(
          (d) => SleepScheduleService.unionSleepMinutes([
            d.sleep!,
            ...d.naps.where((n) => n.napConfirmed && n.isUsable),
          ]),
        )
        .toList();
    if (nights.length < 7) return null;

    final average = nights.reduce((a, b) => a + b) / nights.length;
    return ScoreContributor(
      label: 'Sleep balance',
      earned: 10 * _ratio(average, profile.sleepGoalMinutes),
      weight: 10,
      detail:
          '${(average / 60).toStringAsFixed(1)}h average over '
          '${nights.length} night${nights.length == 1 ? '' : 's'}',
      value: average,
      baseline: profile.sleepGoalMinutes.toDouble(),
    );
  }

  /// Both a very hard day and a completely sedentary one leave you less ready,
  /// so this scores the distance from your normal load in either direction.
  ScoreContributor? _previousDayStrain(
    DailyMetrics? yesterday,
    Map<String, MetricBaseline> baselines,
  ) {
    if (yesterday == null || yesterday.activityIntervals.isEmpty) return null;
    final baseline = baselines[BaselineMetric.activeMinutes];
    if (baseline == null || !baseline.isUsable) return null;

    final z = baseline.zScore(yesterday.activeMinutes.toDouble());
    return ScoreContributor(
      label: 'Yesterday',
      earned: 10 * _deviation(z),
      weight: 10,
      detail:
          '${yesterday.activeMinutes} active minutes vs your usual '
          '${baseline.typical.round()}',
      value: yesterday.activeMinutes.toDouble(),
      baseline: baseline.typical,
    );
  }

  /// How early in the night the heart rate settled to its floor. Bottoming out
  /// in the first half of the night is the signature of good recovery.
  ScoreContributor? _recoveryIndex(DailyMetrics today) {
    final session = today.sleep;
    if (session == null) return null;

    if (today.restingHeartRate == null) return null;
    final nightSamples = HeartRateQuality.clean(
      today.overnightHeartRateSamples.where(
        (s) =>
            s.source == HeartRateSource.log &&
            !s.timestamp.isBefore(session.start) &&
            s.timestamp.isBefore(session.end),
      ),
    );
    if (nightSamples.length < 6) return null;
    HeartRateSample? lowest;
    double? lowestMean;
    for (var i = 0; i < nightSamples.length - 1; i++) {
      final current = nightSamples[i], next = nightSamples[i + 1];
      final gap = next.timestamp.difference(current.timestamp).inMinutes;
      if (gap < 10 || gap > 30) continue;
      final mean = (current.bpm + next.bpm) / 2;
      if (lowestMean == null || mean < lowestMean) {
        lowestMean = mean;
        lowest = current;
      }
    }
    if (lowest == null) return null;

    final totalMinutes = session.timeInBed.inMinutes;
    if (totalMinutes <= 0) return null;
    final elapsed = lowest.timestamp.difference(session.start).inMinutes;
    final fraction = (elapsed / totalMinutes).clamp(0.0, 1.0);
    // Reaching the floor at the halfway point or earlier scores full marks.
    final ratio = (1 - ((fraction - 0.5) / 0.5)).clamp(0.0, 1.0);

    return ScoreContributor(
      label: 'Recovery index',
      earned: 10 * ratio,
      weight: 10,
      detail:
          'Lowest sustained heart-rate window began ${(fraction * 100).round()}% '
          'through the night at ${lowest.bpm} bpm',
      value: fraction * 100,
      baseline: 50,
    );
  }

  // --------------------------------------------------------------- activity

  DailyScore activityScore({
    required DailyMetrics today,
    required List<DailyMetrics> recent,
    required UserProfile profile,
    bool restMode = false,
    int? stepGoalOverride,
  }) {
    if (restMode) {
      return DailyScore.unavailable(
        kind: ScoreKind.activity,
        date: today.date,
        availability: ScoreAvailability.noData,
        summary:
            'Rest mode is on. Tracking continues without a movement score.',
      );
    }
    final goal = stepGoalOverride ?? profile.stepGoal;
    // An activity score needs activity, not merely *some* data. `hasAnyData`
    // is also true when the only thing recorded is a manual heart-rate
    // reading, and scoring on that let the "Staying active" contributor claim
    // a full fifteen points for a day with no movement log at all — because
    // no logged buckets means no idle hours found, and an absence was being
    // read as evidence of moving. The activity log is the only record of
    // movement there is, so it is the thing to require.
    if (today.activityIntervals.isEmpty) {
      return DailyScore.unavailable(
        kind: ScoreKind.activity,
        date: today.date,
        availability: ScoreAvailability.noData,
        summary: 'No activity recorded yet today.',
      );
    }

    final start = DateTime(
      today.date.year,
      today.date.month,
      today.date.day - 6,
    );
    final week = [
      today,
      ...recent.where(
        (d) => !d.date.isBefore(start) && d.date.isBefore(today.date),
      ),
    ];
    final weeklyActiveMinutes = week.fold<int>(
      0,
      (sum, day) => sum + day.confirmedWorkoutMinutes,
    );
    final trainingDays = week
        .where((day) => day.confirmedWorkouts > 0)
        .length
        .toDouble();

    final contributors = <ScoreContributor>[
      ScoreContributor(
        label: 'Steps',
        earned: 70 * _ratio(today.steps, goal),
        weight: 70,
        detail: '${today.steps} of $goal steps',
        value: today.steps.toDouble(),
        baseline: goal.toDouble(),
      ),
      ScoreContributor(
        label: 'Confirmed workout time',
        earned: 15 * _ratio(weeklyActiveMinutes, _weeklyActiveMinutesTarget),
        weight: 15,
        detail: '$weeklyActiveMinutes confirmed workout minutes this week',
        value: weeklyActiveMinutes.toDouble(),
        baseline: _weeklyActiveMinutesTarget,
      ),
      ScoreContributor(
        label: 'Confirmed training days',
        earned: 15 * _ratio(trainingDays, _weeklyTrainingDaysTarget),
        weight: 15,
        detail:
            '${trainingDays.round()} active days in the last '
            '${week.length}',
        value: trainingDays,
        baseline: _weeklyTrainingDaysTarget,
      ),
      if (today.inactiveHours != null)
        ScoreContributor(
          label: 'Staying active',
          earned: 15 * (1 - (today.inactiveHours! / 6)).clamp(0.0, 1.0),
          weight: 15,
          detail: today.inactiveHours == 0
              ? 'No long idle stretches'
              : '${today.inactiveHours}h with almost no movement',
          value: today.inactiveHours!.toDouble(),
          baseline: 0,
        ),
    ];

    return _assemble(
      kind: ScoreKind.activity,
      date: today.date,
      contributors: contributors,
      summarise: (value) {
        final remaining = goal - today.steps;
        if (remaining > 0 && remaining < goal) {
          return '$remaining steps to your goal.';
        }
        if (today.steps >= goal) {
          return 'Goal met — ${today.steps} steps and '
              '${today.calories} kcal.';
        }
        return '${today.steps} steps so far.';
      },
    );
  }
}
