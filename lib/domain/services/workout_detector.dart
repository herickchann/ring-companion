import 'dart:math' as math;

import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/heart_rate_profile.dart';
import 'package:ring_companion/domain/services/robust_stats.dart';
import 'package:ring_companion/domain/services/workout_features.dart';

/// A session on record: found in the history, or recorded by the wearer.
class DetectedWorkout {
  const DetectedWorkout({
    required this.start,
    required this.end,
    required this.kind,
    required this.steps,
    required this.calories,
    this.averageHeartRate,
    this.peakHeartRate,
    this.origin = WorkoutOrigin.steps,
    this.confirmed = false,
    this.confidence,
    this.features = const WorkoutFeatures.empty(),
    this.caloriesFromHeartRate = false,
  });

  final DateTime start;
  final DateTime end;
  final WorkoutKind kind;
  final int steps;

  /// Active kilocalories. From heart rate where [caloriesFromHeartRate], and
  /// otherwise the ring's own step-derived figure, which knows nothing of
  /// effort and so reads a racquet sport much like a brisk walk.
  final int calories;
  final int? averageHeartRate;
  final int? peakHeartRate;

  final WorkoutOrigin origin;

  /// Whether the session was labelled by the wearer or imported from a health store.
  /// Classifier training also requires ring-derived features.
  final bool confirmed;

  /// How far ahead of the other kinds the answer was, for a guess. Null for
  /// anything the wearer decided.
  final double? confidence;

  final WorkoutFeatures features;
  final bool caloriesFromHeartRate;

  Duration get duration => end.difference(start);
  double get stepsPerMinute {
    final minutes = duration.inMinutes;
    return minutes <= 0 ? 0 : steps / minutes;
  }

  DetectedWorkout copyWith({
    DateTime? start,
    DateTime? end,
    WorkoutKind? kind,
    int? steps,
    int? calories,
    int? averageHeartRate,
    int? peakHeartRate,
    bool? confirmed,
    double? confidence,
    WorkoutFeatures? features,
    bool? caloriesFromHeartRate,
  }) {
    return DetectedWorkout(
      start: start ?? this.start,
      end: end ?? this.end,
      kind: kind ?? this.kind,
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      averageHeartRate: averageHeartRate ?? this.averageHeartRate,
      peakHeartRate: peakHeartRate ?? this.peakHeartRate,
      origin: origin,
      confirmed: confirmed ?? this.confirmed,
      confidence: confidence ?? this.confidence,
      features: features ?? this.features,
      caloriesFromHeartRate:
          caloriesFromHeartRate ?? this.caloriesFromHeartRate,
    );
  }
}

/// Finds sustained bouts of movement in the activity log.
///
/// The ring has no workout button, so a session is any run of consecutive
/// buckets above a movement floor. This finds *when*; what it was is decided
/// afterwards by the classifier, which has the heart rate and the wearer's own
/// history to go on. The cadence rule below is only the answer for a session
/// seen without either.
///
/// The log is hourly, which makes "when" coarse: a run from 18:40 to 19:25 is
/// two whole rows, 18:00 to 20:00. Where a heart-rate profile is available
/// the bout is trimmed to the stretch the heart was actually working, which
/// is what the rest of the pipeline should be measuring.
class WorkoutDetector {
  const WorkoutDetector({
    this.minimumStepsPerQuarterHour = 400,
    this.minimumActiveMinutes = 20,
    this.minimumDuration = const Duration(minutes: 30),
  });

  /// Steps in a quarter-hour — roughly 27 a minute, enough to rule out
  /// ordinary pottering about. Scales to longer buckets, up to the floor
  /// [minimumActiveMinutes] sets.
  final int minimumStepsPerQuarterHour;

  /// A longer bucket averages effort away: an hour at 27 steps a minute is
  /// just a busy hour. So a bucket longer than a quarter-hour must hold at
  /// least this many minutes of real walking — counted at 100 steps a minute,
  /// the CADENCE-Adults cut-off for moderate effort — to be active at all.
  final int minimumActiveMinutes;

  /// A bout must cover at least this much of the log, so a single busy
  /// quarter-hour of housework isn't logged as a workout. One hourly row is
  /// enough; one quarter-hour is not.
  final Duration minimumDuration;

  static const _quarterHour = 15;
  static const _moderateCadence = 100;

  /// Effort below this is not distinguishable from being up and about, so a
  /// stretch has to clear it to seed a trimmed bout.
  static const _seedIntensity = 0.30;

  /// A session's edges are where effort falls to this share of its own level,
  /// and never below this floor, which is where ordinary standing about sits.
  static const _edgeShare = 0.7;
  static const _floorIntensity = 0.2;

  /// Shorter than this and a trimmed bout is a blip, not the session.
  static const _shortestTrimmed = Duration(minutes: 10);

  double _floorFor(Duration span) {
    final scaled = minimumStepsPerQuarterHour * span.inMinutes / _quarterHour;
    if (span.inMinutes <= _quarterHour) return scaled;
    return math.max(
      scaled,
      (minimumActiveMinutes * _moderateCadence).toDouble(),
    );
  }

  List<DetectedWorkout> detect(
    List<ActivityInterval> intervals, {
    List<HeartRateSample> heartRate = const [],
    HeartRateProfile? profile,
  }) {
    if (intervals.isEmpty) return const [];

    final sorted = [...intervals]
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final span = sorted.bucketSpan;
    final floor = _floorFor(span);
    // A gap of a third of a bucket past its length is a bucket missing.
    final longestGap = span + span ~/ 3;

    final runs = <List<ActivityInterval>>[];
    var run = <ActivityInterval>[];

    void flush() {
      if (run.length * span.inMinutes >= minimumDuration.inMinutes) {
        runs.add(run);
      }
      run = [];
    }

    for (final interval in sorted) {
      final isActive = interval.steps >= floor;

      if (!isActive) {
        flush();
        continue;
      }
      // A gap in the log ends the bout even if the next interval is active.
      if (run.isNotEmpty) {
        final gap = interval.timestamp.difference(run.last.timestamp);
        if (gap > longestGap) flush();
      }
      run.add(interval);
    }
    flush();

    // Each bout may grow into the quiet rows beside it, but never into its
    // neighbours: the one before has already claimed its stretch, and the one
    // after owns its own rows.
    final workouts = <DetectedWorkout>[];
    for (var i = 0; i < runs.length; i++) {
      workouts.add(
        _buildWorkout(
          runs[i],
          sorted,
          span,
          heartRate,
          profile,
          notBefore: workouts.lastOrNull?.end,
          notAfter: i + 1 < runs.length ? runs[i + 1].first.timestamp : null,
        ),
      );
    }
    return workouts;
  }

  DetectedWorkout _buildWorkout(
    List<ActivityInterval> run,
    List<ActivityInterval> intervals,
    Duration span,
    List<HeartRateSample> heartRate,
    HeartRateProfile? profile, {
    DateTime? notBefore,
    DateTime? notAfter,
  }) {
    var start = run.first.timestamp;
    var end = run.last.timestamp.add(span);

    if (profile != null && span.inMinutes > _quarterHour) {
      final earliest = start.subtract(span);
      final latest = end.add(span);
      final trimmed = _trimToEffort(
        start,
        end,
        notBefore != null && notBefore.isAfter(earliest) ? notBefore : earliest,
        notAfter != null && notAfter.isBefore(latest) ? notAfter : latest,
        heartRate,
        profile,
      );
      if (trimmed != null) {
        start = trimmed.start;
        end = trimmed.end;
      }
    }

    // Measured over the session as trimmed, so the cadence below is the
    // session's own steps over its own minutes and not the whole rows' steps
    // over part of them.
    final activity = ActivityWindow.of(intervals, start, end);

    final duringWorkout = heartRate
        .where((s) => !s.timestamp.isBefore(start) && s.timestamp.isBefore(end))
        .map((s) => s.bpm)
        .toList();
    final averageHeartRate = duringWorkout.isEmpty
        ? null
        : (duringWorkout.reduce((a, b) => a + b) / duringWorkout.length)
              .round();

    final minutes = end.difference(start).inSeconds / 60;
    final cadence = minutes <= 0 ? 0.0 : activity.steps / minutes;

    return DetectedWorkout(
      start: start,
      end: end,
      kind: _classify(cadence, averageHeartRate),
      steps: activity.steps.round(),
      calories: activity.kilocalories.round(),
      averageHeartRate: averageHeartRate,
      peakHeartRate: peakOf(duringWorkout),
    );
  }

  /// The stretch of the day the heart was actually working, around a bout the
  /// step log can only place to the bucket — or null when there is no clear
  /// one.
  ///
  /// It is found in two steps. First a seed: the longest unbroken stretch,
  /// inside the bout's own buckets, where effort is plainly above resting.
  /// Then it is grown outward, no further than [earliest] and [latest], for
  /// as long as effort stays above a share of the seed's own level. Growing is what lets
  /// a walk that began at 13:39 and ended at 14:12 be one session rather than
  /// the 13:00 row's worth of it, and measuring against the seed's level —
  /// not a fixed line — is what keeps an easy session's tail from being cut
  /// short and a hard one's cool-down from being kept.
  ({DateTime start, DateTime end})? _trimToEffort(
    DateTime from,
    DateTime to,
    DateTime earliest,
    DateTime latest,
    List<HeartRateSample> heartRate,
    HeartRateProfile profile,
  ) {
    final window = [
      for (final s in heartRate)
        if (!s.timestamp.isBefore(earliest) && s.timestamp.isBefore(latest)) s,
    ]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    if (window.length < 3) return null;

    final gaps = <double>[
      for (var i = 1; i < window.length; i++)
        window[i].timestamp
            .difference(window[i - 1].timestamp)
            .inSeconds
            .toDouble(),
    ];
    final typical = Duration(seconds: RobustStats.median(gaps)!.round());
    if (typical <= Duration.zero) return null;
    final longestGap = Duration(seconds: (typical.inSeconds * 2.5).round());
    final half = typical ~/ 2;

    final intensity = profile.smoothedIntensities(window);
    bool joins(int i, int j) =>
        window[j].timestamp.difference(window[i].timestamp).abs() <= longestGap;

    // The seed: the longest run, inside the bout, that clears the bar.
    var seedFrom = -1;
    var seedTo = -1;
    var runFrom = -1;
    for (var i = 0; i <= window.length; i++) {
      final inBout =
          i < window.length &&
          !window[i].timestamp.isBefore(from) &&
          window[i].timestamp.isBefore(to) &&
          intensity[i] >= _seedIntensity &&
          (runFrom < 0 || joins(i - 1, i));
      if (inBout) {
        if (runFrom < 0) runFrom = i;
      } else if (runFrom >= 0) {
        if (seedFrom < 0 || (i - runFrom) > (seedTo - seedFrom + 1)) {
          seedFrom = runFrom;
          seedTo = i - 1;
        }
        runFrom = -1;
        // The sample that ended the run may itself start the next one.
        if (i < window.length &&
            !window[i].timestamp.isBefore(from) &&
            window[i].timestamp.isBefore(to) &&
            intensity[i] >= _seedIntensity) {
          runFrom = i;
        }
      }
    }
    if (seedFrom < 0) return null;

    final level = RobustStats.median(intensity.sublist(seedFrom, seedTo + 1))!;
    final bar = math.max(_floorIntensity, _edgeShare * level);

    var left = seedFrom;
    while (left > 0 && intensity[left - 1] >= bar && joins(left - 1, left)) {
      left--;
    }
    var right = seedTo;
    while (right < window.length - 1 &&
        intensity[right + 1] >= bar &&
        joins(right, right + 1)) {
      right++;
    }

    // Smoothing blurs the first and last reading of a short session into their
    // quiet neighbours, so growing by the smoothed figure stops one reading
    // early at each end. One more is taken at each edge if the reading itself,
    // unsmoothed, was still working — which a cool-down reading is not.
    if (left > 0 &&
        profile.intensityOf(window[left - 1].bpm) >= bar &&
        joins(left - 1, left)) {
      left--;
    }
    if (right < window.length - 1 &&
        profile.intensityOf(window[right + 1].bpm) >= bar &&
        joins(right, right + 1)) {
      right++;
    }

    // Half a reading's gap either side, since a reading speaks for the time
    // around it, but not past the limits.
    var start = window[left].timestamp.subtract(half);
    if (start.isBefore(earliest)) start = earliest;
    var end = window[right].timestamp.add(half);
    if (end.isAfter(latest)) end = latest;
    if (end.difference(start) < _shortestTrimmed) return null;
    return (start: start, end: end);
  }

  /// The effort the session peaked at, in bpm. The mean of the top two once
  /// there are four readings to choose from: one reading is what a motion
  /// artefact looks like, and two that agree are what a peak looks like.
  static int? peakOf(List<int> bpm) {
    if (bpm.isEmpty) return null;
    final sorted = [...bpm]..sort((a, b) => b.compareTo(a));
    if (sorted.length < 4) return sorted.first;
    return ((sorted[0] + sorted[1]) / 2).round();
  }

  WorkoutKind _classify(double cadence, int? averageHeartRate) {
    if (cadence >= 130) return WorkoutKind.run;
    if (cadence >= 100) {
      // A high heart rate at walking cadence still reads as running effort.
      return (averageHeartRate ?? 0) >= 140
          ? WorkoutKind.run
          : WorkoutKind.brisk;
    }
    if (cadence >= 60) return WorkoutKind.walk;
    return WorkoutKind.other;
  }
}
