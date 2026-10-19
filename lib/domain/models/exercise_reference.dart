import 'package:ring_companion/domain/models/workout_kind.dart';

/// A band of plausible values, with a soft edge.
///
/// Inside the band a value fits completely. Outside it the fit falls away
/// linearly over [margin] to a floor rather than to zero: every one of these
/// numbers is read off a consumer optical sensor, and no single measurement
/// should be able to rule an activity out on its own.
class ValueRange {
  const ValueRange(this.low, this.high);

  final double low;
  final double high;

  /// The fit of [value] to the band, from [floor] to 1.
  double fit(double value, {required double margin, double floor = 0.05}) {
    if (value >= low && value <= high) return 1;
    final distance = value < low ? low - value : value - high;
    return (1 - distance / margin).clamp(floor, 1.0);
  }
}

/// What a kind of session looks like in the three things this ring can see of
/// it: how hard the heart works, how many steps it takes, and how steady the
/// effort is.
///
/// **Where the numbers come from** matters, because only some of them are
/// published:
///
///  * [met] is read straight from the 2024 Adult Compendium of Physical
///    Activities (pacompendium.com). The range spans the Compendium entries
///    for the activity, from its gentlest listed effort to its hardest, and
///    the codes are given beside each one.
///  * [cadence] for walking and running follows the CADENCE-Adults study
///    (Tudor-Locke et al., Int J Behav Nutr Phys Act, 2019): 100 steps a
///    minute is moderate effort at about 3 METs, and 130 is vigorous at about
///    6. Every other kind's cadence is reasoning from how the activity is
///    played, not a published figure.
///  * [spread] — how much the heart rate moves around within a session — is
///    likewise reasoning: steady aerobic work holds a plateau, while rallies,
///    sets and intervals do not.
///
/// They are a starting point. The moment a wearer labels sessions, their own
/// examples start to outweigh these, which is the whole design: the preset
/// answers the first week, the wearer's data answers every week after.
class ExerciseReference {
  const ExerciseReference({
    required this.kind,
    required this.met,
    required this.cadence,
    required this.spread,
    required this.compendium,
  });

  final WorkoutKind kind;

  /// Metabolic equivalents, from the Compendium.
  final ValueRange met;

  /// Steps a minute averaged over the session, rests included.
  final ValueRange cadence;

  /// Standard deviation of heart-rate intensity (as a fraction of reserve)
  /// across the session's samples.
  final ValueRange spread;

  /// The Compendium entries [met] was drawn from.
  final String compendium;
}

/// The presets, one per kind.
class ExerciseReferences {
  ExerciseReferences._();

  static const walk = ExerciseReference(
    kind: WorkoutKind.walk,
    met: ValueRange(2.3, 3.8),
    cadence: ValueRange(55, 105),
    spread: ValueRange(0, 0.12),
    compendium: '17151 strolling 2.3 · 17170 3.0 · 17190 moderate 3.8',
  );

  static const brisk = ExerciseReference(
    kind: WorkoutKind.brisk,
    met: ValueRange(3.8, 5.8),
    cadence: ValueRange(100, 135),
    spread: ValueRange(0, 0.12),
    compendium:
        '17190 3.8 · 17200 brisk 4.8 · 17220 very brisk 5.5 · '
        '17361 treadmill 4.0–4.4 mph 5.8',
  );

  static const run = ExerciseReference(
    kind: WorkoutKind.run,
    met: ValueRange(6.5, 14.8),
    cadence: ValueRange(130, 200),
    spread: ValueRange(0, 0.14),
    compendium:
        '12028 4–4.2 mph 6.5 · 12030 5 mph 8.5 · 12050 6 mph 9.3 · '
        '12070 7 mph 11.0 · 12120 10 mph 14.8',
  );

  static const cycle = ExerciseReference(
    kind: WorkoutKind.cycle,
    met: ValueRange(3.5, 10),
    cadence: ValueRange(0, 40),
    spread: ValueRange(0, 0.16),
    compendium:
        '01018 leisure 3.5 · 01010 4.0 · 01020 6.8 · 01030 8.0 · '
        '01040 10.0',
  );

  static const badminton = ExerciseReference(
    kind: WorkoutKind.badminton,
    met: ValueRange(5.5, 9),
    cadence: ValueRange(25, 95),
    spread: ValueRange(0.06, 0.22),
    compendium:
        '15030 social 5.5 · 15020 competitive 7.0 · '
        '15025 match play 9.0',
  );

  static const tennis = ExerciseReference(
    kind: WorkoutKind.tennis,
    met: ValueRange(4.5, 8),
    cadence: ValueRange(20, 85),
    spread: ValueRange(0.06, 0.22),
    compendium:
        '15685 doubles 4.5 · 15680 doubles 6.0 · 15675 6.8 · '
        '15690 singles 8.0',
  );

  static const teamSport = ExerciseReference(
    kind: WorkoutKind.teamSport,
    met: ValueRange(6, 9.5),
    cadence: ValueRange(40, 120),
    spread: ValueRange(0.08, 0.25),
    compendium:
        '15050 basketball 6.0 · 15610 soccer casual 7.0 · '
        '15040 basketball game 8.0 · 15605 soccer competitive 9.5',
  );

  // The Compendium's lifting entries run 3.5 to 6.0, but the figure compared
  // against it is worked out from heart rate, and lifting lifts the heart
  // rate well beyond what its oxygen cost accounts for — straining against a
  // load raises blood pressure, and the heart answers it. The upper edge is
  // opened to 7.5 for that; the size of the allowance is judgement, not a
  // published number.
  static const strength = ExerciseReference(
    kind: WorkoutKind.strength,
    met: ValueRange(3.5, 7.5),
    cadence: ValueRange(0, 35),
    spread: ValueRange(0.06, 0.25),
    compendium:
        '02054 8–15 reps 3.5 · 02052 squats, deadlift 5.0 · '
        '02050 vigorous 6.0',
  );

  static const hiit = ExerciseReference(
    kind: WorkoutKind.hiit,
    met: ValueRange(5, 11),
    cadence: ValueRange(10, 110),
    spread: ValueRange(0.1, 0.3),
    compendium:
        '02035 circuit 5.0 · 02210 HIIT 7.0 · 02040 7.5 · '
        '02214 vigorous 11.0',
  );

  /// No information to go on, so it fits almost anything about as well as
  /// nothing else does. It only wins when everything else fits worse.
  static const other = ExerciseReference(
    kind: WorkoutKind.other,
    met: ValueRange(2, 12),
    cadence: ValueRange(0, 200),
    spread: ValueRange(0, 0.3),
    compendium: '',
  );

  static const all = [
    walk,
    brisk,
    run,
    cycle,
    badminton,
    tennis,
    teamSport,
    strength,
    hiit,
    other,
  ];

  static ExerciseReference of(WorkoutKind kind) =>
      all.firstWhere((reference) => reference.kind == kind);

  /// Where the physiology behind the presets comes from, for the screen that
  /// shows what the app is using and why.
  static const sources = [
    ReferenceSource(
      'Energy cost of each activity',
      '2024 Adult Compendium of Physical Activities',
      'pacompendium.com',
    ),
    ReferenceSource(
      'Maximum heart rate, 208 − 0.7 × age',
      'Tanaka, Monahan & Seals, J Am Coll Cardiol, 2001',
      null,
    ),
    ReferenceSource(
      'Fitness from resting and maximum heart rate',
      'Uth et al., Eur J Appl Physiol, 2004',
      null,
    ),
    ReferenceSource(
      'Calories from heart rate',
      'Keytel et al., J Sports Sci, 2005',
      null,
    ),
    ReferenceSource(
      'Effort bands as a share of heart-rate reserve',
      'American College of Sports Medicine',
      null,
    ),
    ReferenceSource(
      'Steps a minute and effort',
      'CADENCE-Adults, Tudor-Locke et al., Int J Behav Nutr Phys Act, 2019',
      null,
    ),
  ];
}

class ReferenceSource {
  const ReferenceSource(this.used, this.citation, this.site);

  /// What the app uses it for.
  final String used;
  final String citation;
  final String? site;
}
