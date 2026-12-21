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
            : 'Too much of this night is missing to score it. Check the times or sync again.',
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
            'Still learning your normal: '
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
      sessions.map(
        (s) => SleepScheduleService.minuteOfDay(s.bedtime).toDouble(),
      ),
    );
    final wakeSpread = SleepScheduleService.spread(
      sessions.map(
        (s) => SleepScheduleService.minuteOfDay(s.wakeTime).toDouble(),
      ),
    );
    if (bedSpread != null && wakeSpread != null) {
      contributors.add(
        ScoreContributor(
          label: 'Regularity',
          earned: 20 * (1 - ((bedSpread + wakeSpread) / 2 / 120)).clamp(0, 1),
          weight: 20,
          detail:
              'Bedtime varies by ${bedSpread.round()} min, wake-up by ${wakeSpread.round()} min',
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
          return '${hours}h ${minutes}m asleep. There isn’t enough stage detail to say how restful it was.';
        }
        if (value >= 85) {
          return '${hours}h ${minutes}m asleep, and a steady night.';
        }
        if (session.wakeEpisodes >= 3) {
          return '${hours}h ${minutes}m asleep, broken by '
              '${session.wakeEpisodes} wake-ups.';
        }
        if (session.asleepMinutes < profile.sleepGoalMinutes - 45) {
          return '${hours}h ${minutes}m asleep, short of your ${_duration(profile.sleepGoalMinutes)} goal.';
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
          '${hours}h ${minutes}m of your '
          '${_duration(profile.sleepGoalMinutes)} goal',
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

  static const readinessAlgorithm = 'readiness-v4';

  // Engineering weights, not fitted clinical coefficients. Related HRV and
  // HR-timing terms are deliberately not counted a second time.
  static const readinessWeights = {
    'Resting heart rate': 35.0,
    'Ring HRV deviation': 10.0,
    'Skin temperature': 20.0,
    'Last night': 25.0,
    'Sleep balance': 10.0,
  };

  DailyScore readinessScore({
    required DailyMetrics today,
    required DailyMetrics? yesterday,
    required List<DailyMetrics> recent,
    required Map<String, MetricBaseline> baselines,
    required UserProfile profile,
    required DailyScore sleep,
    required int nightsRecorded,
  }) {
    final contributors = <ScoreContributor>[];
    final notes = <String>[];
    final counts = <int>[];
    void signal(
      String key,
      String label,
      double? value,
      double Function(double z, double delta) ratio,
      String unit,
    ) {
      final baseline = baselines[key];
      if (value == null || !value.isFinite || baseline?.isUsable != true) {
        notes.add(
          '${ScoreContributor.titleOf(label)}: ${value == null || !value.isFinite ? 'no usable reading overnight' : 'not enough history to compare with yet'}.',
        );
        return;
      }
      counts.add(baseline!.sampleCount);
      final z = baseline.zScore(value);
      final delta = value - baseline.typical;
      final weight = readinessWeights[label]!;
      contributors.add(
        ScoreContributor(
          label: label,
          earned: weight * ratio(z, delta),
          weight: weight,
          detail: '${_amount(value)} $unit, ${_comparison(delta)}',
          value: value,
          baseline: baseline.typical,
        ),
      );
    }

    signal(
      BaselineMetric.restingHeartRate,
      'Resting heart rate',
      today.restingHeartRate,
      (z, delta) {
        if (z < -3) {
          notes.add(
            'Your resting heart rate was unusually low. Don’t ignore it if you feel off.',
          );
        }
        return z < -3
            ? _deviation(z / 3)
            : _rampDown(z).clamp(0, .9).toDouble();
      },
      'bpm',
    );
    signal(BaselineMetric.hrv, 'Ring HRV deviation', today.averageHrv, (
      z,
      delta,
    ) {
      if (z > 2) {
        notes.add(
          'Your HRV was unusually high, which isn’t always a good sign.',
        );
      }
      return z > 2
          ? (.8 - (z - 2) * .2).clamp(0, .8).toDouble()
          : _rampUp(z).clamp(0, .8).toDouble();
    }, 'units');
    signal(
      BaselineMetric.skinTemperature,
      'Skin temperature',
      today.skinTemperature,
      (z, delta) {
        // A deadband prevents tiny stable-sensor changes from dominating the score.
        // 0.3 C is provisional and must be checked against exact-ring repeatability.
        final departure = delta.abs() <= .3
            ? 0.0
            : (delta.abs() - .3) /
                  baselines[BaselineMetric.skinTemperature]!.standardDeviation;
        return _deviation(departure);
      },
      '°C',
    );
    if (today.sleep?.isUsable == true &&
        today.sleep!.night ==
            DateTime(today.date.year, today.date.month, today.date.day) &&
        profile.sleepGoalMinutes > 0) {
      final minutes = today.sleep!.asleepMinutes;
      contributors.add(
        ScoreContributor(
          label: 'Last night',
          weight: 25,
          earned: 25 * _ratio(minutes, profile.sleepGoalMinutes),
          detail:
              '${_duration(minutes)} of your ${_duration(profile.sleepGoalMinutes)} goal',
          value: minutes.toDouble(),
          baseline: profile.sleepGoalMinutes.toDouble(),
        ),
      );
    }
    final start = DateTime(
      today.date.year,
      today.date.month,
      today.date.day - 14,
    );
    final unique = <DateTime, DailyMetrics>{};
    for (final day in recent) {
      final date = DateTime(day.date.year, day.date.month, day.date.day);
      if (!date.isBefore(start) &&
          date.isBefore(today.date) &&
          day.sleep?.isUsable == true) {
        unique.putIfAbsent(date, () => day);
      }
    }
    if (unique.length >= 7 && profile.sleepGoalMinutes > 0) {
      final minutes =
          unique.values
              .map(
                (d) => SleepSession.unionMinutes([
                  d.sleep!,
                  ...d.naps.where((n) => n.napConfirmed && n.isUsable),
                ]),
              )
              .reduce((a, b) => a + b) /
          unique.length;
      contributors.add(
        ScoreContributor(
          label: 'Sleep balance',
          weight: 10,
          earned: 10 * _ratio(minutes, profile.sleepGoalMinutes),
          detail: unique.length == 14
              ? 'About ${_duration(minutes.round())} a night over two weeks'
              : 'About ${_duration(minutes.round())} a night, from ${unique.length} of the last 14',
          value: minutes,
          baseline: profile.sleepGoalMinutes.toDouble(),
        ),
      );
    }
    final weight = contributors.fold(0.0, (sum, c) => sum + c.weight);
    final evidence = ReadinessEvidence(
      availableWeight: weight,
      baselineDays: counts.isEmpty ? 0 : counts.reduce((a, b) => a < b ? a : b),
      missing: readinessWeights.keys
          .where((label) => !contributors.any((c) => c.label == label))
          .toList(),
      notes: notes,
      sleepEnd: today.sleep?.end,
      coverage: today.overnightCoverage.values.toList(),
      heartCoverage:
          today.nightHeartRateSummary ??
          today.restingHeartRateUnavailableReason,
    );
    if (nightsRecorded < requiredNights) {
      return DailyScore.unavailable(
        kind: ScoreKind.readiness,
        date: today.date,
        availability: ScoreAvailability.buildingBaseline,
        nightsRecorded: nightsRecorded,
        nightsRequired: requiredNights,
        algorithm: readinessAlgorithm,
        evidence: evidence,
        summary:
            'Still learning your normal: $nightsRecorded of $requiredNights nights.',
      );
    }
    // Vendor HRV alone cannot substitute for the core overnight heart signal.
    if (!contributors.any((c) => c.label == 'Resting heart rate') ||
        !contributors.any((c) => c.label == 'Last night') ||
        weight < 60) {
      return DailyScore.unavailable(
        kind: ScoreKind.readiness,
        date: today.date,
        availability: ScoreAvailability.noData,
        algorithm: readinessAlgorithm,
        nightsRecorded: nightsRecorded,
        evidence: evidence,
        summary:
            'Readiness needs last night’s sleep and your overnight heart rate. Wear your ring to bed, then sync.',
      );
    }
    final value =
        (100 * contributors.fold(0.0, (sum, c) => sum + c.earned) / weight)
            .round()
            .clamp(0, 100);
    final weakest = [...contributors]
      ..sort((a, b) => a.ratio.compareTo(b.ratio));
    final low = weakest.first;
    return DailyScore(
      kind: ScoreKind.readiness,
      date: today.date,
      value: value,
      contributors: contributors,
      availability: ScoreAvailability.ready,
      nightsRecorded: nightsRecorded,
      nightsRequired: requiredNights,
      algorithm: readinessAlgorithm,
      evidence: evidence,
      summary: low.ratio < .7
          ? _readinessConcern(low, value)
          : 'Your sleep and overnight readings look close to your usual.',
    );
  }

  /// What pulled readiness down the most, said the way a friend would. A
  /// good score mentions it in passing; only a lower one comes with advice.
  static String _readinessConcern(ScoreContributor low, int value) {
    final isAbove = (low.value ?? 0) > (low.baseline ?? 0);
    final (cause, advice) = switch (low.label) {
      'Last night' => (
        'last night fell short of your sleep goal',
        'Go easy if you feel it.',
      ),
      'Sleep balance' => (
        'you’ve been running short on sleep lately',
        'An early night would help.',
      ),
      'Skin temperature' => (
        'your skin ran ${isAbove ? 'warmer' : 'cooler'} than usual overnight',
        'See how you feel before you push it.',
      ),
      _ => (
        'your ${low.label == 'Resting heart rate' ? 'resting heart rate' : 'HRV'} '
            'was ${isAbove ? 'higher' : 'lower'} than usual overnight',
        'See how you feel before you push it.',
      ),
    };
    if (value >= 85) return 'Looking good today, though $cause.';
    return '${cause[0].toUpperCase()}${cause.substring(1)}. $advice';
  }

  /// `7h 3m`, or `8h` on the hour.
  static String _duration(int minutes) => minutes % 60 == 0
      ? '${minutes ~/ 60}h'
      : '${minutes ~/ 60}h ${minutes % 60}m';

  /// One decimal, and none where it would only be a zero.
  static String _amount(double value) {
    final text = value.toStringAsFixed(1);
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  static String _comparison(double delta) {
    final amount = _amount(delta.abs());
    if (amount == '0') return 'same as usual';
    return '$amount ${delta > 0 ? 'above' : 'below'} your usual';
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
        summary: 'Rest mode is on, so there’s no activity score today.',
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
        detail: '$weeklyActiveMinutes min of workouts this week',
        value: weeklyActiveMinutes.toDouble(),
        baseline: _weeklyActiveMinutesTarget,
      ),
      ScoreContributor(
        label: 'Confirmed training days',
        earned: 15 * _ratio(trainingDays, _weeklyTrainingDaysTarget),
        weight: 15,
        detail:
            '${trainingDays.round()} workout days in the last '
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
          return 'Goal met: ${today.steps} steps and '
              '${today.calories} kcal.';
        }
        return '${today.steps} steps so far.';
      },
    );
  }
}
