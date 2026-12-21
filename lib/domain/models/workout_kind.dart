/// What a session was.
///
/// Stored by [name], so a value must never be renamed once a wearer has
/// sessions saved under it. [other] is where anything unrecognised lands, and
/// is also what a stored name from a newer build falls back to.
enum WorkoutKind {
  walk('Walk'),
  brisk('Brisk walk'),
  run('Run'),
  cycle('Cycling'),
  badminton('Badminton'),
  tennis('Tennis'),
  teamSport('Team sport'),
  strength('Strength'),
  hiit('HIIT'),
  other('Activity');

  const WorkoutKind(this.label);

  final String label;

  /// The order the pickers offer them in: the ones this ring tells apart best
  /// first, the catch-all last.
  static const pickerOrder = [
    run,
    badminton,
    strength,
    walk,
    brisk,
    cycle,
    tennis,
    teamSport,
    hiit,
    other,
  ];

  /// The kind stored under [name], or [other] for a name this build does not
  /// know.
  static WorkoutKind fromName(String? name) {
    for (final kind in values) {
      if (kind.name == name) return kind;
    }
    return other;
  }
}

/// How a session came to be on record.
///
/// The distinction decides what a re-sync may do to it: a detected session is
/// recomputed from scratch each time, while one the wearer recorded or
/// labelled is theirs and is only ever refreshed in place.
enum WorkoutOrigin {
  /// A sustained run of steps in the 15-minute activity log.
  steps,

  /// Heart rate held well above resting with little movement — the way
  /// lifting, or anything done without walking, shows up.
  heartRate,

  /// Started and stopped by the wearer inside the app.
  recorded,

  /// Imported from Apple Health or Health Connect.
  imported;

  bool get isDetection => this == steps || this == heartRate;

  static WorkoutOrigin fromName(String? name) {
    for (final origin in values) {
      if (origin.name == name) return origin;
    }
    return steps;
  }
}
