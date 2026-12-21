import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/services/baseline_engine.dart';
import 'package:ring_companion/domain/services/robust_stats.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';
import 'package:intl/intl.dart';

/// Which way the week's temperature has been going.
enum TemperatureTrend {
  unknown,
  steady,

  /// Warmer over the last few nights, not yet for the week as a whole.
  rising,

  /// Warm for most of the week.
  raised,

  /// Warm earlier in the week, back to usual since.
  settling,

  /// Cooler than usual for most of the week.
  lower,
}

enum ReviewTone { good, neutral, attention }

/// One sentence of the weekly review.
class ReviewLine {
  const ReviewLine(this.text, this.tone);

  final String text;
  final ReviewTone tone;
}

/// One measure this week beside the same measure over the weeks before.
class WeekComparison {
  const WeekComparison({this.thisWeek, this.usual});

  final double? thisWeek;
  final double? usual;

  double? get change =>
      thisWeek == null || usual == null ? null : thisWeek! - usual!;
}

class BodyWeek {
  const BodyWeek({
    required this.nights,
    required this.temperatureChanges,
    required this.temperatureTrend,
    required this.temperatureWeekChange,
    required this.temperatureRecentChange,
    required this.temperatureLine,
    required this.temperatureRange,
    required this.restingHeartRate,
    required this.hrv,
    required this.hrvSwing,
    required this.heartRateDip,
    required this.oxygenDips,
    required this.sleep,
    required this.bedtimeSpread,
    required this.steps,
    required this.review,
  });

  /// The week's nights, oldest first.
  final List<DateTime> nights;

  /// Each night's temperature less the usual, oldest first. Null for a night
  /// without a reading.
  final List<double?> temperatureChanges;

  final TemperatureTrend temperatureTrend;

  /// The week's median change, and the last three nights'.
  final double? temperatureWeekChange;
  final double? temperatureRecentChange;

  /// What the trend means, in a sentence.
  final ReviewLine? temperatureLine;

  /// Median overnight swing, °C.
  final WeekComparison temperatureRange;

  final WeekComparison restingHeartRate;
  final WeekComparison hrv;

  /// Night-to-night variation in HRV, as a coefficient of variation in
  /// percent, against the same figure for the four weeks before.
  final WeekComparison hrvSwing;

  /// Median sleeping heart rate dip, percent.
  final WeekComparison heartRateDip;

  /// Dip hours summed over the week, against the usual per night times the
  /// nights measured.
  final WeekComparison oxygenDips;

  /// Median minutes asleep.
  final WeekComparison sleep;

  /// Standard deviation of bedtime, in minutes.
  final double? bedtimeSpread;

  /// Average steps over the last seven complete days.
  final WeekComparison steps;

  /// The noteworthy findings, most pressing first.
  final List<ReviewLine> review;
}

/// Reads the last seven nights against the four weeks before them.
///
/// The strain watch asks whether any night was off. This asks what the week
/// as a whole did — whether temperature has been creeping up, whether HRV
/// has turned erratic, whether bedtime has drifted — which no single night
/// can show. Only findings past a threshold make the review, so a quiet
/// week reads as a short list rather than a page of "about the same".
class BodyWeekAnalysis {
  const BodyWeekAnalysis([this._baselines = const BaselineEngine()]);

  final BaselineEngine _baselines;

  static const _nights = StrainWatch.nights;

  /// Median change, °C, that makes a week warm or cool.
  static const _warmWeek = 0.2;

  /// Median change over the last three nights that counts as rising.
  static const _risingNights = 0.25;

  /// Below this the last three nights are back to usual.
  static const _settledNights = 0.1;

  /// Fewer nights than this and a weekly figure is a guess.
  static const _minimumNights = 4;

  static final _count = NumberFormat.decimalPattern();

  int get historyDays => _nights + _baselines.windowDays;

  /// [history] is newest first and ends today.
  BodyWeek analyse({
    required List<DailyMetrics> history,
    required StrainReport strain,
    Set<DateTime> unwellDays = const {},
    bool raisedTemperature = false,
  }) {
    final week = history.take(_nights).toList();
    final usual = week.isEmpty
        ? const <String, MetricBaseline>{}
        : _baselines.computeAll(
            history,
            before: week.last.date,
            skipping: unwellDays,
          );

    double? usualOf(String metric) {
      final baseline = usual[metric];
      return baseline != null && baseline.isUsable ? baseline.typical : null;
    }

    List<double> valuesOf(Iterable<DailyMetrics> days, String metric) => [
      for (final day in days) ?day.metric(metric),
    ];

    double? weekly(String metric, double? Function(Iterable<double>) summary) {
      final values = valuesOf(week, metric);
      return values.length < _minimumNights ? null : summary(values);
    }

    WeekComparison compare(String metric) => WeekComparison(
      thisWeek: weekly(metric, RobustStats.median),
      usual: usualOf(metric),
    );

    // Temperature, night by night, against one fixed usual so the chart has
    // a single zero line.
    final usualTemperature = usualOf(BaselineMetric.skinTemperature);
    final changes = [
      for (final day in week.reversed)
        day.skinTemperature == null || usualTemperature == null
            ? null
            : day.skinTemperature! - usualTemperature,
    ];
    final present = changes.whereType<double>().toList();
    final recent = changes.skip(_nights - 3).whereType<double>().toList();
    final weekChange = present.length < _minimumNights
        ? null
        : RobustStats.median(present);
    final recentChange = recent.length < 2 ? null : RobustStats.median(recent);
    final trend = _temperatureTrend(weekChange, recentChange);

    final hrvSwing = WeekComparison(
      thisWeek: _swing(valuesOf(week, BaselineMetric.hrv)),
      usual: RobustStats.median([
        for (var block = 1; block * _nights < history.length; block++)
          ?_swing(
            valuesOf(
              history
                  .skip(block * _nights)
                  .take(_nights)
                  .where((day) => !unwellDays.contains(startOfDay(day.date))),
              BaselineMetric.hrv,
            ),
          ),
      ]),
    );

    final dipNights = [for (final day in week) ?day.spO2Dips];
    final usualDips = usualOf(BaselineMetric.spO2Dips);
    final oxygenDips = WeekComparison(
      thisWeek: dipNights.length < _minimumNights
          ? null
          : dipNights.fold<int>(0, (sum, n) => sum + n).toDouble(),
      usual: usualDips == null ? null : usualDips * dipNights.length,
    );

    // Today's steps are still being taken, so the week is the seven complete
    // days before it.
    final stepDays = valuesOf(
      history.skip(1).take(_nights),
      BaselineMetric.steps,
    );
    final steps = WeekComparison(
      thisWeek: stepDays.length < _minimumNights
          ? null
          : RobustStats.mean(stepDays),
      usual: usualOf(BaselineMetric.steps),
    );

    final sleep = compare(BaselineMetric.sleepDuration);
    final bedtimeSpread = weekly(
      BaselineMetric.bedtimeMinutes,
      RobustStats.standardDeviation,
    );

    final restingHeartRate = compare(BaselineMetric.restingHeartRate);
    final hrv = compare(BaselineMetric.hrv);
    final heartRateDip = compare(BaselineMetric.heartRateDip);
    final temperatureLine = _temperatureLine(
      trend,
      weekChange: weekChange,
      recentChange: recentChange,
      raisedTemperature: raisedTemperature,
    );

    return BodyWeek(
      nights: [for (final day in week.reversed) day.date],
      temperatureChanges: changes,
      temperatureTrend: trend,
      temperatureWeekChange: weekChange,
      temperatureRecentChange: recentChange,
      temperatureLine: temperatureLine,
      temperatureRange: compare(BaselineMetric.temperatureRange),
      restingHeartRate: restingHeartRate,
      hrv: hrv,
      hrvSwing: hrvSwing,
      heartRateDip: heartRateDip,
      oxygenDips: oxygenDips,
      sleep: sleep,
      bedtimeSpread: bedtimeSpread,
      steps: steps,
      review: [
        ?_strainLine(strain),
        ?temperatureLine,
        ?_restingHeartRateLine(restingHeartRate),
        ?_hrvLine(hrv),
        ?_hrvSwingLine(hrvSwing),
        ?_heartRateDipLine(heartRateDip),
        ?_oxygenLine(oxygenDips),
        ?_sleepLine(sleep),
        ?_bedtimeLine(bedtimeSpread),
        ?_stepsLine(steps),
      ],
    );
  }

  /// Coefficient of variation in percent, from at least [_minimumNights].
  static double? _swing(List<double> values) {
    if (values.length < _minimumNights) return null;
    final cv = RobustStats.coefficientOfVariation(values);
    return cv == null ? null : cv * 100;
  }

  static TemperatureTrend _temperatureTrend(double? week, double? recent) {
    if (week == null) return TemperatureTrend.unknown;
    if (week >= _warmWeek) {
      return recent != null && recent < _settledNights
          ? TemperatureTrend.settling
          : TemperatureTrend.raised;
    }
    if (recent != null && recent >= _risingNights) {
      return TemperatureTrend.rising;
    }
    if (week <= -_warmWeek) return TemperatureTrend.lower;
    return TemperatureTrend.steady;
  }

  // ---------------------------------------------------------------- review

  static ReviewLine? _strainLine(StrainReport strain) {
    final readable = strain.readableNights;
    if (readable == 0) return null;
    final strained = strain.strainedNights;
    if (readable == 1) {
      return strained == 0
          ? const ReviewLine(
              'Only one night to go on, and it looked normal.',
              ReviewTone.neutral,
            )
          : const ReviewLine(
              'Only one night to go on, and it was off your usual.',
              ReviewTone.attention,
            );
    }
    if (strained == 0) {
      return ReviewLine(
        'None of the last $readable nights showed signs of strain.',
        ReviewTone.good,
      );
    }
    return ReviewLine(
      '${strained == 1 ? 'One' : '$strained'} of the last $readable nights '
      'showed signs of strain.',
      ReviewTone.attention,
    );
  }

  static ReviewLine? _temperatureLine(
    TemperatureTrend trend, {
    required double? weekChange,
    required double? recentChange,
    required bool raisedTemperature,
  }) {
    return switch (trend) {
      TemperatureTrend.unknown => null,
      TemperatureTrend.steady => const ReviewLine(
        'Temperature held steady all week.',
        ReviewTone.good,
      ),
      TemperatureTrend.rising => ReviewLine(
        'Temperature has climbed over the last few nights, to about '
        '${_temperature(recentChange!)} above your usual.',
        ReviewTone.attention,
      ),
      TemperatureTrend.raised =>
        raisedTemperature
            ? ReviewLine(
                'You ran about ${_temperature(weekChange!)} warmer than usual, which fits this part of your cycle.',
                ReviewTone.neutral,
              )
            : ReviewLine(
                'Temperature ran about ${_temperature(weekChange!)} warmer '
                'than usual for most of the week.',
                ReviewTone.attention,
              ),
      TemperatureTrend.settling => const ReviewLine(
        'Temperature ran warm earlier in the week and has settled back.',
        ReviewTone.good,
      ),
      TemperatureTrend.lower => ReviewLine(
        'You ran about ${_temperature(weekChange!)} cooler than usual. A colder room can do that.',
        ReviewTone.neutral,
      ),
    };
  }

  static ReviewLine? _restingHeartRateLine(WeekComparison rhr) {
    final change = rhr.change;
    if (change == null) return null;
    if (change >= 3) {
      return ReviewLine(
        'Resting heart rate ran ${change.round()} bpm above your usual.',
        ReviewTone.attention,
      );
    }
    if (change <= -2) {
      return ReviewLine(
        'Resting heart rate was ${change.abs().round()} bpm below your usual. Nice.',
        ReviewTone.good,
      );
    }
    return null;
  }

  static ReviewLine? _hrvLine(WeekComparison hrv) {
    final change = hrv.change;
    if (change == null || hrv.usual! <= 0) return null;
    final relative = change / hrv.usual!;
    if (relative <= -0.1) {
      return ReviewLine(
        'HRV ran ${change.abs().round()} units below your usual.',
        ReviewTone.attention,
      );
    }
    if (relative >= 0.1) {
      return ReviewLine(
        'HRV ran ${change.round()} units above your usual.',
        ReviewTone.good,
      );
    }
    return null;
  }

  static ReviewLine? _hrvSwingLine(WeekComparison swing) {
    final thisWeek = swing.thisWeek;
    final usual = swing.usual;
    if (thisWeek == null || usual == null) return null;
    if (thisWeek < usual * 1.5 || thisWeek - usual < 5) return null;
    return const ReviewLine(
      'Your HRV jumped around more than usual this week.',
      ReviewTone.attention,
    );
  }

  static ReviewLine? _heartRateDipLine(WeekComparison dip) {
    final change = dip.change;
    if (change == null || change > -4) return null;
    return const ReviewLine(
      'Your heart rate dropped less overnight than usual. Late meals, alcohol and a busy mind can all do that.',
      ReviewTone.attention,
    );
  }

  static ReviewLine? _oxygenLine(WeekComparison dips) {
    final thisWeek = dips.thisWeek;
    final usual = dips.usual;
    if (thisWeek == null || usual == null) return null;
    if (thisWeek < 3 || thisWeek < usual + 3) return null;
    return ReviewLine(
      'Your oxygen dipped in ${thisWeek.round()} overnight hours this week, more than usual.',
      ReviewTone.attention,
    );
  }

  static ReviewLine? _sleepLine(WeekComparison sleep) {
    final change = sleep.change;
    if (change == null || change.abs() < 30) return null;
    final amount = _duration(change.abs().round());
    return change > 0
        ? ReviewLine(
            'You slept $amount more a night than usual.',
            ReviewTone.good,
          )
        : ReviewLine(
            'You slept $amount less a night than usual.',
            ReviewTone.attention,
          );
  }

  static ReviewLine? _bedtimeLine(double? spread) {
    if (spread == null) return null;
    if (spread <= 30) {
      return const ReviewLine(
        'You went to bed within about half an hour of the same time all '
        'week.',
        ReviewTone.good,
      );
    }
    if (spread >= 60) {
      return ReviewLine(
        'Bedtime varied by about ±${_duration((spread / 5).round() * 5)} '
        'this week.',
        ReviewTone.attention,
      );
    }
    return null;
  }

  static ReviewLine? _stepsLine(WeekComparison steps) {
    final change = steps.change;
    if (change == null || steps.usual! <= 0) return null;
    final relative = change / steps.usual!;
    final average = _count.format(steps.thisWeek!.round());
    if (relative >= 0.2) {
      return ReviewLine(
        'You moved more than usual, about $average steps a day.',
        ReviewTone.good,
      );
    }
    if (relative <= -0.2) {
      return ReviewLine(
        'You moved less than usual, about $average steps a day.',
        ReviewTone.neutral,
      );
    }
    return null;
  }

  /// The size of a change, without its sign: the sentence carries the
  /// direction.
  static String _temperature(double change) =>
      '${change.abs().toStringAsFixed(1)} °C';

  /// "35 min", "1h 10m".
  static String _duration(int minutes) {
    if (minutes < 60) return '$minutes min';
    final rest = minutes % 60;
    return rest == 0 ? '${minutes ~/ 60}h' : '${minutes ~/ 60}h ${rest}m';
  }
}
