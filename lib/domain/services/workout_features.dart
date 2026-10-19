import 'dart:convert';
import 'dart:math' as math;

import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/services/heart_rate_profile.dart';
import 'package:ring_companion/domain/services/motion_features.dart';
import 'package:ring_companion/domain/services/robust_stats.dart';

/// The names a session's measurements are stored and compared under.
///
/// They are keys in saved JSON, so they must not change once a wearer has
/// sessions on record. A feature a session lacks is simply absent: a workout
/// found in the history has no motion features, one logged without a heart
/// rate has no intensity, and comparing two sessions uses only what both have.
abstract final class Feature {
  static const duration = 'duration';
  static const cadence = 'cadence';
  static const burstiness = 'burstiness';
  static const meanIntensity = 'meanIntensity';
  static const peakIntensity = 'peakIntensity';
  static const spread = 'spread';
  static const met = 'met';
  static const recovery = 'recovery';
  static const startHour = 'startHour';
  static const motionEnergy = 'motionEnergy';
  static const motionFrequency = 'motionFrequency';
  static const motionRegularity = 'motionRegularity';
  static const motionBurstiness = 'motionBurstiness';

  /// How many heart-rate readings the figures above rest on. Not compared —
  /// it says how much to trust them.
  static const heartRateSamples = 'heartRateSamples';
}

/// What one session looked like, reduced to a handful of numbers.
///
/// A session is kept as these and not as the samples they came from: they are
/// all a comparison needs, they are a few hundred bytes where the raw stream
/// is megabytes, and they let a better classifier be run over every labelled
/// session on record without having kept the sensor data.
class WorkoutFeatures {
  const WorkoutFeatures(this.values);

  const WorkoutFeatures.empty() : values = const {};

  final Map<String, double> values;

  bool get isEmpty => values.isEmpty;
  bool get isNotEmpty => values.isNotEmpty;

  double? operator [](String key) => values[key];

  double? get cadence => values[Feature.cadence];
  double? get met => values[Feature.met];
  double? get spread => values[Feature.spread];
  double? get meanIntensity => values[Feature.meanIntensity];
  int get heartRateSamples => (values[Feature.heartRateSamples] ?? 0).round();

  WorkoutFeatures merged(Map<String, double> extra) =>
      WorkoutFeatures({...values, ...extra});

  /// Tolerant of anything: a row written by another build, an empty column,
  /// or a value that is not a number reads as "no feature" rather than failing
  /// the load of every session.
  factory WorkoutFeatures.fromJson(String? json) {
    if (json == null || json.trim().isEmpty) {
      return const WorkoutFeatures.empty();
    }
    try {
      final decoded = jsonDecode(json);
      if (decoded is! Map<String, dynamic>) {
        return const WorkoutFeatures.empty();
      }
      return WorkoutFeatures({
        for (final entry in decoded.entries)
          if (entry.value is num && (entry.value as num).isFinite)
            entry.key: (entry.value as num).toDouble(),
      });
    } on Object {
      return const WorkoutFeatures.empty();
    }
  }

  String toJson() => jsonEncode(values);

  /// The motion measurements as feature entries, for [merged].
  static Map<String, double> fromMotion(MotionFeatures motion) => {
    Feature.motionEnergy: motion.energy,
    Feature.motionBurstiness: motion.burstiness,
    if (motion.frequencyHz != null)
      Feature.motionFrequency: motion.frequencyHz!,
    if (motion.regularity != null) Feature.motionRegularity: motion.regularity!,
  };
}

/// Measures a session from the record.
class WorkoutFeatureExtractor {
  const WorkoutFeatureExtractor();

  /// How long after the end a heart-rate reading still counts as recovery.
  /// The first few minutes carry the drop; after half an hour it is the
  /// evening, not the workout, being measured.
  static const _recoveryFrom = Duration(minutes: 5);
  static const _recoveryTo = Duration(minutes: 30);

  /// [heartRate] must already be cleaned — see `HeartRateQuality.clean` — and
  /// may extend either side of the session; recovery is read from after it.
  WorkoutFeatures extract({
    required DateTime start,
    required DateTime end,
    required List<ActivityInterval> intervals,
    required List<HeartRateSample> heartRate,
    required HeartRateProfile profile,
    MotionFeatures? motion,
  }) {
    final minutes = end.difference(start).inSeconds / 60;
    if (minutes <= 0) return const WorkoutFeatures.empty();

    final values = <String, double>{
      Feature.duration: minutes,
      Feature.startHour: start.hour + start.minute / 60,
    };

    final window = ActivityWindow.of(intervals, start, end);
    values[Feature.cadence] = window.steps / minutes;
    final burstiness = RobustStats.coefficientOfVariation(window.rates);
    if (burstiness != null) values[Feature.burstiness] = burstiness;

    final during = heartRate
        .where((s) => !s.timestamp.isBefore(start) && s.timestamp.isBefore(end))
        .toList();
    if (during.isNotEmpty) {
      final intensities = [for (final s in during) profile.intensityOf(s.bpm)];
      final mean = RobustStats.mean(intensities)!;
      final peak = _peak(intensities);

      values[Feature.heartRateSamples] = during.length.toDouble();
      values[Feature.meanIntensity] = mean;
      values[Feature.peakIntensity] = peak;
      values[Feature.met] = profile.estimatedMets(mean);
      final spread = RobustStats.standardDeviation(intensities);
      if (intensities.length >= 3 && spread != null) {
        values[Feature.spread] = spread;
      }

      final recovery = _recovery(heartRate, end, peak, profile);
      if (recovery != null) values[Feature.recovery] = recovery;
    }

    if (motion != null) values.addAll(WorkoutFeatures.fromMotion(motion));

    return WorkoutFeatures(values);
  }

  /// The effort the session peaked at. Averaged over the top two readings once
  /// there are enough of them: a single reading is what a motion artefact
  /// looks like, and two that agree are what a peak looks like.
  double _peak(List<double> intensities) {
    final sorted = [...intensities]..sort((a, b) => b.compareTo(a));
    if (sorted.length < 4) return sorted.first;
    return (sorted[0] + sorted[1]) / 2;
  }

  /// How much of the peak effort had come off by shortly after stopping, 0 to
  /// 1. A fitter heart sheds it faster, which is why it is worth keeping, and
  /// a session that was easy to begin with has little to shed — so it is
  /// measured against the peak rather than against rest.
  double? _recovery(
    List<HeartRateSample> heartRate,
    DateTime end,
    double peak,
    HeartRateProfile profile,
  ) {
    if (peak < 0.25) return null;
    final after = [
      for (final s in heartRate)
        if (!s.timestamp.isBefore(end.add(_recoveryFrom)) &&
            !s.timestamp.isAfter(end.add(_recoveryTo)))
          profile.intensityOf(s.bpm),
    ];
    if (after.isEmpty) return null;
    final settled = RobustStats.mean(after)!;
    return math.max(0, math.min(1, (peak - settled) / peak));
  }
}

/// What a stretch of the activity log accounts for.
///
/// The log is hourly, and a workout rarely fills the hours it falls in: a
/// forty-five minute run from 18:40 puts twenty minutes of its steps in the
/// 18:00 row and twenty-five in the 19:00 one, alongside whatever else the
/// wearer did in those hours. Sharing a row out by how much of it the session
/// covers would credit a third of an hour with a third of the steps — and the
/// run, which is where nearly all of them were, looks a third as fast.
///
/// So the part of each row *outside* the session is assumed to have gone the
/// way the rest of the day did, and that is taken off instead. What is left is
/// the session. For a row the session covers entirely nothing comes off.
class ActivityWindow {
  const ActivityWindow({
    required this.steps,
    required this.kilocalories,
    required this.rates,
  });

  final double steps;
  final double kilocalories;

  /// Steps a minute in each row that the session mostly filled, for judging
  /// how steady it was. Empty when the rows are too coarse to say.
  final List<double> rates;

  /// A row must be at least this share inside the session to speak for its
  /// pace; a sliver of one at the edge says nothing about the rest.
  static const _minimumShare = 1 / 3;

  static ActivityWindow of(
    List<ActivityInterval> intervals,
    DateTime start,
    DateTime end,
  ) {
    final bucket = intervals.bucketSpan;
    final bucketMinutes = bucket.inSeconds / 60;

    // The day's own idle pace: the median row, which on any day is one where
    // little happened.
    final idle =
        RobustStats.median([
          for (final interval in intervals) interval.steps / bucketMinutes,
        ]) ??
        0;

    var steps = 0.0;
    var kilocalories = 0.0;
    final rates = <double>[];
    for (final interval in intervals) {
      final from = interval.timestamp.isAfter(start)
          ? interval.timestamp
          : start;
      final bucketEnd = interval.timestamp.add(bucket);
      final to = bucketEnd.isBefore(end) ? bucketEnd : end;
      final overlap = to.difference(from);
      if (overlap <= Duration.zero) continue;

      final share = overlap.inSeconds / bucket.inSeconds;
      final outside = idle * bucketMinutes * (1 - share);
      final inside = math.max(
        0,
        math.min(interval.steps.toDouble(), interval.steps - outside),
      );
      steps += inside;
      if (interval.steps > 0) {
        kilocalories += interval.kilocalories * (inside / interval.steps);
      }
      if (share >= _minimumShare) rates.add(inside / (overlap.inSeconds / 60));
    }
    return ActivityWindow(
      steps: steps,
      kilocalories: kilocalories,
      rates: rates,
    );
  }
}
