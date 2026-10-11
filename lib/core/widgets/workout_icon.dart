import 'package:colmi_portal/domain/models/workout_kind.dart';
import 'package:flutter/material.dart';

/// Icons live beside the widgets, not on the domain enum, so that the
/// workout logic stays plain Dart that can be run without Flutter.
extension WorkoutKindIcon on WorkoutKind {
  IconData get icon => switch (this) {
        WorkoutKind.walk || WorkoutKind.brisk => Icons.directions_walk,
        WorkoutKind.run => Icons.directions_run,
        WorkoutKind.cycle => Icons.directions_bike,
        WorkoutKind.badminton => Icons.sports,
        WorkoutKind.tennis => Icons.sports_tennis,
        WorkoutKind.teamSport => Icons.sports_soccer,
        WorkoutKind.strength => Icons.fitness_center,
        WorkoutKind.hiit => Icons.local_fire_department_outlined,
        WorkoutKind.other => Icons.bolt_outlined,
      };
}
