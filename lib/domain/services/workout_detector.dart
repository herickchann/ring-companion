import 'package:colmi_portal/domain/models/samples.dart';

enum WorkoutKind {
  walk,
  brisk,
  run,
  other;

  String get label => switch (this) {
        WorkoutKind.walk => 'Walk',
        WorkoutKind.brisk => 'Brisk walk',
        WorkoutKind.run => 'Run',
        WorkoutKind.other => 'Activity',
      };
}

class DetectedWorkout {
  const DetectedWorkout({
    required this.start,
    required this.end,
    required this.kind,
    required this.steps,
    required this.calories,
    this.averageHeartRate,
  });

  final DateTime start;
  final DateTime end;
  final WorkoutKind kind;
  final int steps;
  final int calories;
  final int? averageHeartRate;

  Duration get duration => end.difference(start);
  double get stepsPerMinute {
    final minutes = duration.inMinutes;
    return minutes <= 0 ? 0 : steps / minutes;
  }
}

/// Finds sustained bouts of movement in the 15-minute activity log.
///
/// The ring has no workout button, so a session is any run of consecutive
/// intervals above a movement floor. Cadence separates a walk from a run;
/// heart rate, when present, refines the classification.
class WorkoutDetector {
  const WorkoutDetector({
    this.minimumStepsPerInterval = 400,
    this.minimumIntervals = 2,
  });

  /// Roughly 27 steps a minute — enough to rule out ordinary pottering about.
  final int minimumStepsPerInterval;

  /// A bout must span at least this many intervals to count, so a single busy
  /// quarter-hour of housework isn't logged as a workout.
  final int minimumIntervals;

  List<DetectedWorkout> detect(
    List<ActivityInterval> intervals, {
    List<HeartRateSample> heartRate = const [],
  }) {
    if (intervals.isEmpty) return const [];

    final sorted = [...intervals]
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final workouts = <DetectedWorkout>[];
    var run = <ActivityInterval>[];

    void flush() {
      if (run.length >= minimumIntervals) {
        workouts.add(_buildWorkout(run, heartRate));
      }
      run = [];
    }

    for (var i = 0; i < sorted.length; i++) {
      final interval = sorted[i];
      final isActive = interval.steps >= minimumStepsPerInterval;

      if (!isActive) {
        flush();
        continue;
      }
      // A gap in the log ends the bout even if the next interval is active.
      if (run.isNotEmpty) {
        final gap = interval.timestamp.difference(run.last.timestamp);
        if (gap > const Duration(minutes: 20)) flush();
      }
      run.add(interval);
    }
    flush();

    return workouts;
  }

  DetectedWorkout _buildWorkout(
    List<ActivityInterval> run,
    List<HeartRateSample> heartRate,
  ) {
    final start = run.first.timestamp;
    final end = run.last.timestamp.add(const Duration(minutes: 15));
    final steps = run.fold<int>(0, (sum, i) => sum + i.steps);
    final calories =
        run.fold<double>(0, (sum, i) => sum + i.kilocalories).round();

    final duringWorkout = heartRate
        .where(
          (s) =>
              !s.timestamp.isBefore(start) && s.timestamp.isBefore(end),
        )
        .map((s) => s.bpm)
        .toList();
    final averageHeartRate = duringWorkout.isEmpty
        ? null
        : (duringWorkout.reduce((a, b) => a + b) / duringWorkout.length)
            .round();

    final minutes = end.difference(start).inMinutes;
    final cadence = minutes <= 0 ? 0.0 : steps / minutes;

    return DetectedWorkout(
      start: start,
      end: end,
      kind: _classify(cadence, averageHeartRate),
      steps: steps,
      calories: calories,
      averageHeartRate: averageHeartRate,
    );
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
