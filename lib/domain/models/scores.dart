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

  /// Identifies the input in stored scores, so it never changes. [title] is
  /// what people read.
  final String label;
  final double earned;
  final double weight;
  final String detail;
  final double? value;
  final double? baseline;

  String get title => titleOf(label);

  static String titleOf(String label) => switch (label) {
    'Ring HRV deviation' => 'Heart rate variability',
    'Sleep balance' => 'Recent sleep',
    'Confirmed workout time' => 'Workout time',
    'Confirmed training days' => 'Workout days',
    _ => label,
  };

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
    this.algorithm = 'r09-v3',
    this.evidence,
    this.calculatedAt,
  });

  final String algorithm;
  final ReadinessEvidence? evidence;
  final DateTime? calculatedAt;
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
    String algorithm = 'r09-v3',
    ReadinessEvidence? evidence,
  }) {
    return DailyScore(
      kind: kind,
      date: date,
      value: 0,
      algorithm: algorithm,
      evidence: evidence,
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
  bool get isUsable =>
      sampleCount >= 7 &&
      typical.isFinite &&
      standardDeviation.isFinite &&
      standardDeviation > 0;

  /// How far [value] sits from the personal norm, in standard deviations.
  double zScore(double value) {
    if (!isUsable) return 0;
    return (value - typical) / standardDeviation;
  }
}

/// Completeness describes available inputs, never predictive confidence.
class ReadinessEvidence {
  const ReadinessEvidence({
    required this.availableWeight,
    required this.baselineDays,
    required this.missing,
    required this.notes,
    this.sleepEnd,
    this.heartCoverage,
    this.coverage = const [],
  });
  final double availableWeight;
  final int baselineDays;
  final List<String> missing;
  final List<String> notes;
  final DateTime? sleepEnd;
  final String? heartCoverage;
  final List<String> coverage;
  bool get provisional => baselineDays < 21;
  Map<String, Object?> toJson() => {
    'availableWeight': availableWeight,
    'baselineDays': baselineDays,
    'missing': missing,
    'notes': notes,
    'sleepEnd': sleepEnd?.toIso8601String(),
    'heartCoverage': heartCoverage,
    'coverage': coverage,
  };
  factory ReadinessEvidence.fromJson(Map<String, dynamic> json) =>
      ReadinessEvidence(
        availableWeight: (json['availableWeight'] as num).toDouble(),
        baselineDays: json['baselineDays'] as int,
        missing: (json['missing'] as List).cast<String>(),
        notes: (json['notes'] as List).cast<String>(),
        sleepEnd: DateTime.tryParse(json['sleepEnd'] as String? ?? ''),
        heartCoverage: json['heartCoverage'] as String?,
        coverage: (json['coverage'] as List? ?? const []).cast<String>(),
      );
}
