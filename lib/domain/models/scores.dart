enum ScoreKind {
  readiness,
  sleep,
  activity;

  String get label => switch (this) {
    ScoreKind.readiness => 'Readiness',
    ScoreKind.sleep => 'Sleep',
    ScoreKind.activity => 'Activity',
  };
}

/// One weighted input to a score, retained so any number can be explained
/// months later. [value] and [baseline] are shown verbatim in the breakdown.
class ScoreContributor {
  const ScoreContributor({
    required this.label,
    required this.earned,
    required this.weight,
    required this.detail,
    this.value,
    this.baseline,
  });

  final String label;
  final double earned;
  final double weight;
  final String detail;
  final double? value;
  final double? baseline;

  /// 0..1 share of this contributor's available points that were earned.
  double get ratio => weight <= 0 ? 0 : (earned / weight).clamp(0.0, 1.0);
}

/// Why a score cannot be shown, if it cannot.
enum ScoreAvailability {
  /// Enough history exists; [DailyScore.value] is meaningful.
  ready,

  /// Fewer than the required nights of history — show progress, not a number.
  buildingBaseline,

  /// The underlying stream has no data for this day at all.
  noData,
}

class DailyScore {
  const DailyScore({
    required this.kind,
    required this.date,
    required this.value,
    required this.contributors,
    required this.availability,
    this.nightsRecorded = 0,
    this.nightsRequired = 0,
    this.summary = '',
    this.algorithm = 'r09-v2',
  });

  final String algorithm;
  final ScoreKind kind;
  final DateTime date;
  final int value;
  final List<ScoreContributor> contributors;
  final ScoreAvailability availability;
  final int nightsRecorded;
  final int nightsRequired;

  /// A short, data-grounded sentence. Never generic encouragement.
  final String summary;

  bool get isReady => availability == ScoreAvailability.ready;

  factory DailyScore.unavailable({
    required ScoreKind kind,
    required DateTime date,
    required ScoreAvailability availability,
    int nightsRecorded = 0,
    int nightsRequired = 0,
    String summary = '',
  }) {
    return DailyScore(
      kind: kind,
      date: date,
      value: 0,
      contributors: const [],
      availability: availability,
      nightsRecorded: nightsRecorded,
      nightsRequired: nightsRequired,
      summary: summary,
    );
  }

  String get label => switch (value) {
    >= 85 => 'Optimal',
    >= 70 => 'Good',
    >= 60 => 'Fair',
    _ => 'Pay attention',
  };
}

/// The typical value and spread for one metric, the reference every
/// contributor is scored against.
class MetricBaseline {
  const MetricBaseline({
    required this.metric,
    required this.typical,
    required this.standardDeviation,
    required this.sampleCount,
  });

  /// An empty baseline, for a metric with no history at all.
  const MetricBaseline.none(this.metric)
    : typical = 0,
      standardDeviation = 0,
      sampleCount = 0;

  final String metric;

  /// The median of the window. See `BaselineEngine` for why not the mean.
  final double typical;

  /// A robust estimate of the standard deviation, from the median absolute
  /// deviation, so it reads on the same scale a z-score expects.
  final double standardDeviation;
  final int sampleCount;

  /// Usable once there are enough days to compare against. The spread is
  /// floored by the baseline engine, so it is always positive.
  bool get isUsable => sampleCount >= 7 && standardDeviation > 0;

  /// How far [value] sits from the personal norm, in standard deviations.
  double zScore(double value) {
    if (!isUsable) return 0;
    return (value - typical) / standardDeviation;
  }
}
