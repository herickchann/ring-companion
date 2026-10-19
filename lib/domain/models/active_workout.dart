import 'package:ring_companion/domain/models/workout_kind.dart';

/// A workout the wearer has started in the app and not yet ended.
class ActiveWorkout {
  const ActiveWorkout({
    required this.start,
    this.kind,
    this.heartRate,
    this.heartRateReadings = 0,
    this.motionFrames = 0,
    this.capturingLive = false,
  });

  final DateTime start;

  /// What they said they were doing, or null for "decide when it is over".
  final WorkoutKind? kind;

  /// The latest reading, while the ring is streaming them.
  final int? heartRate;

  final int heartRateReadings;
  final int motionFrames;

  /// Whether the ring is streaming heart rate to the app right now. Without
  /// it the workout is still recorded — its start and end are known and the
  /// ring's own log fills in the rest at the next sync — but with none of the
  /// detail that makes it a good example to learn from.
  final bool capturingLive;

  Duration get elapsed => DateTime.now().difference(start);

  ActiveWorkout copyWith({
    WorkoutKind? kind,
    bool clearKind = false,
    int? heartRate,
    int? heartRateReadings,
    int? motionFrames,
    bool? capturingLive,
  }) {
    return ActiveWorkout(
      start: start,
      kind: clearKind ? null : (kind ?? this.kind),
      heartRate: heartRate ?? this.heartRate,
      heartRateReadings: heartRateReadings ?? this.heartRateReadings,
      motionFrames: motionFrames ?? this.motionFrames,
      capturingLive: capturingLive ?? this.capturingLive,
    );
  }
}
