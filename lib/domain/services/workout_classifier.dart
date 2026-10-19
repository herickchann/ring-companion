import 'dart:math' as math;

import 'package:ring_companion/domain/models/exercise_reference.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/workout_features.dart';

/// A session the wearer has said what it was.
class LabelledWorkout {
  const LabelledWorkout({required this.kind, required this.features});

  final WorkoutKind kind;
  final WorkoutFeatures features;
}

/// What the guess rested on.
enum GuessBasis {
  /// No sessions of this kind on record: the published reference alone.
  preset,

  /// Both, the wearer's own sessions weighing more as there are more of them.
  blended,

  /// Mostly the wearer's own.
  personal,
}

class RankedKind {
  const RankedKind(this.kind, this.share);

  final WorkoutKind kind;

  /// This kind's share of the total fit, 0 to 1.
  final double share;
}

class WorkoutGuess {
  const WorkoutGuess({
    required this.kind,
    required this.confidence,
    required this.ranking,
    required this.basis,
    required this.examples,
  });

  final WorkoutKind kind;

  /// How far ahead of the next-best kind the answer is, 0.5 (a dead heat)
  /// to 1. Not a calibrated probability. It is measured against the runner-up
  /// rather than the whole field because what matters for asking is whether
  /// there is a close second, not how many distant ones there are.
  final double confidence;

  /// Every kind, best first, each with its share of the total fit.
  final List<RankedKind> ranking;

  final GuessBasis basis;

  /// How many of the wearer's own sessions of [kind] are on record.
  final int examples;

  WorkoutKind? get runnerUp => ranking.length > 1 ? ranking[1].kind : null;

  /// Why, in a sentence — the part that makes a guess something the wearer can
  /// agree or disagree with, instead of a label that appeared.
  String get reason => kind == WorkoutKind.other
      ? 'It does not clearly match any one activity yet. Tell it what this '
            'was and it will know the next time.'
      : _reason;

  String get _reason => switch (basis) {
    GuessBasis.preset =>
      'Steps and heart rate fit what ${kind.label.toLowerCase()} usually '
          'looks like. Tell it what this was and it will learn yours.',
    GuessBasis.blended =>
      'Fits ${kind.label.toLowerCase()} — it resembles '
          '${examples == 1 ? 'the one session' : '$examples of your sessions'} '
          "you've labelled, and the usual pattern.",
    GuessBasis.personal =>
      'Matches $examples of your ${kind.label.toLowerCase()} sessions.',
  };
}

/// How well the classifier is doing on the wearer's own record.
class LearningReport {
  const LearningReport({
    required this.labelled,
    required this.kinds,
    this.accuracy,
    this.presetAccuracy,
  });

  const LearningReport.empty()
    : labelled = 0,
      kinds = const {},
      accuracy = null,
      presetAccuracy = null;

  final int labelled;

  /// Per kind, how many sessions are on record and how often each was
  /// recognised when held out.
  final Map<WorkoutKind, KindLearning> kinds;

  /// The share of labelled sessions guessed right when each is held out and
  /// the rest are used to learn from. Null until there are enough to say.
  final double? accuracy;

  /// The same, using the published reference alone. The gap between the two is
  /// what the wearer's own data has added.
  final double? presetAccuracy;
}

class KindLearning {
  const KindLearning({required this.sessions, this.recognised});

  final int sessions;

  /// Of this kind's sessions, the share recognised when held out. Null until
  /// there are two to hold out against.
  final double? recognised;
}

/// Says what a session was, from the published reference at first and from
/// the wearer's own labelled sessions increasingly after.
///
/// Two judgements are made for each kind and blended:
///
///  * **The preset fit** — how well the session's effort (in METs), cadence
///    and steadiness match the Compendium-derived reference for the kind.
///    It needs no history, which is why a first workout is not a blank.
///  * **The personal fit** — how closely the session resembles the wearer's
///    own labelled sessions of that kind, over every measurement both have.
///    It needs no reference, and is what separates two activities the preset
///    cannot (badminton and tennis ask nearly the same of a heart).
///
/// The preset counts as [presetWeight] sessions' worth of evidence. With none
/// on record it is the whole answer; with three it is half; with thirty it is
/// a tenth. That one dial is the entire "gets better with use".
///
/// A kind's share of the wearer's history also counts — someone who has
/// labelled twenty badminton sessions and no tennis is more likely to have
/// played badminton again. It is damped (square root) so a first tennis
/// session is not buried by the habit.
class WorkoutClassifier {
  const WorkoutClassifier({
    this.presetWeight = 3,
    this.neighbours = 3,
    this.minimumShared = 3,
  });

  final double presetWeight;

  /// The closest sessions of a kind that its personal fit is taken from.
  final int neighbours;

  /// A comparison across fewer measurements than this is not a comparison.
  final int minimumShared;

  /// What a session that fits nothing in particular is worth. It has to beat
  /// every kind that fits badly and lose to every one that fits well.
  static const _otherFit = 0.3;

  /// How much of the wearer's own distribution to carry into the answer.
  static const _habitDamping = 0.5;

  /// Raises the fits before they are turned into shares, so that a clear
  /// winner reads as one.
  static const _sharpness = 3.0;

  /// A comparison scale per measurement, in its own units: roughly one and a
  /// half times the spread seen between two sessions of the same kind, so
  /// that sessions of the same kind land near a fit of 1.
  static const _scales = <String, _Scale>{
    Feature.duration: _Scale(1.0, weight: 0.6, logarithmic: true),
    Feature.cadence: _Scale(35),
    Feature.burstiness: _Scale(0.5),
    Feature.meanIntensity: _Scale(0.18),
    Feature.peakIntensity: _Scale(0.18),
    Feature.spread: _Scale(0.09),
    Feature.recovery: _Scale(0.3),
    Feature.startHour: _Scale(6, weight: 0.5, circular: 24),
    Feature.motionEnergy: _Scale(0.9, weight: 1.3, logarithmic: true),
    Feature.motionFrequency: _Scale(0.9, weight: 1.3),
    Feature.motionRegularity: _Scale(0.22, weight: 1.3),
    Feature.motionBurstiness: _Scale(0.6, weight: 1.3),
  };

  WorkoutGuess classify(
    WorkoutFeatures features,
    List<LabelledWorkout> examples,
  ) {
    final byKind = <WorkoutKind, List<LabelledWorkout>>{};
    for (final example in examples) {
      byKind.putIfAbsent(example.kind, () => []).add(example);
    }

    // The share of the wearer's history each kind holds, relative to the
    // busiest, so that with no history at all it is 1 for everyone.
    // Coarse history cannot distinguish racquet sports or strength patterns.
    final kinds = features[Feature.motionEnergy] == null
        ? [
            WorkoutKind.walk,
            WorkoutKind.brisk,
            WorkoutKind.run,
            WorkoutKind.other,
          ]
        : WorkoutKind.values;
    final total = examples.length;
    final habit = <WorkoutKind, double>{
      for (final kind in kinds)
        kind: (((byKind[kind]?.length ?? 0) + 1) / (total + kinds.length)),
    };
    final busiest = habit.values.reduce(math.max);

    final scores = <WorkoutKind, double>{};
    final weights = <WorkoutKind, double>{};
    final supporting = <WorkoutKind, int>{};

    for (final kind in kinds) {
      final preset = kind == WorkoutKind.other
          ? _otherFit
          : _presetFit(ExerciseReferences.of(kind), features);

      final similarities = <double>[];
      for (final example in byKind[kind] ?? const <LabelledWorkout>[]) {
        final similarity = _similarity(features, example.features);
        if (similarity != null) similarities.add(similarity);
      }

      var fit = preset;
      var weight = 0.0;
      if (similarities.isNotEmpty) {
        similarities.sort((a, b) => b.compareTo(a));
        final closest = similarities.take(neighbours);
        final personal = closest.reduce((a, b) => a + b) / closest.length;
        weight = similarities.length / (similarities.length + presetWeight);
        fit = (1 - weight) * preset + weight * personal;
      }

      weights[kind] = weight;
      supporting[kind] = similarities.length;
      scores[kind] = math
          .pow(
            fit * math.pow(habit[kind]! / busiest, _habitDamping),
            _sharpness,
          )
          .toDouble();
    }

    final sum = scores.values.fold<double>(0, (a, b) => a + b);
    final ranking = [
      for (final kind in kinds)
        RankedKind(kind, sum <= 0 ? 1 / kinds.length : scores[kind]! / sum),
    ]..sort((a, b) => b.share.compareTo(a.share));

    final best = ranking.first.kind;
    final bestWeight = weights[best]!;
    final lead = ranking.first.share;
    final second = ranking.length > 1 ? ranking[1].share : 0.0;
    return WorkoutGuess(
      kind: best,
      confidence: lead + second <= 0 ? 0.5 : lead / (lead + second),
      ranking: ranking,
      basis: bestWeight < 0.2
          ? GuessBasis.preset
          : bestWeight < 0.6
          ? GuessBasis.blended
          : GuessBasis.personal,
      examples: supporting[best]!,
    );
  }

  /// Whether this guess is worth putting to the wearer.
  ///
  /// Early on, everything: each answer is worth the most when there is the
  /// least to go on. Once a kind has a few confirmed sessions behind it and
  /// the answer is clear, the app stops asking and shows what it decided,
  /// still correctable. A guess is never trained on until it is confirmed, so
  /// a run of wrong ones cannot reinforce themselves.
  bool needsLabel(WorkoutGuess guess, List<LabelledWorkout> examples) {
    final known = examples.where((e) => e.kind == guess.kind).length;
    return guess.confidence < 0.6 || known < 3;
  }

  /// Holds each labelled session out in turn and sees whether the rest would
  /// have called it right — the honest measure of whether the app is learning,
  /// since it only ever scores sessions it was not shown.
  LearningReport evaluate(List<LabelledWorkout> examples) {
    if (examples.isEmpty) return const LearningReport.empty();

    final counts = <WorkoutKind, int>{};
    for (final example in examples) {
      counts[example.kind] = (counts[example.kind] ?? 0) + 1;
    }

    final hits = <WorkoutKind, int>{};
    var correct = 0;
    var presetCorrect = 0;
    for (var i = 0; i < examples.length; i++) {
      final held = examples[i];
      final rest = [...examples.sublist(0, i), ...examples.sublist(i + 1)];
      if (classify(held.features, rest).kind == held.kind) {
        correct++;
        hits[held.kind] = (hits[held.kind] ?? 0) + 1;
      }
      if (classify(held.features, const []).kind == held.kind) presetCorrect++;
    }

    final enough = examples.length >= 6 && counts.length >= 2;
    return LearningReport(
      labelled: examples.length,
      accuracy: enough ? correct / examples.length : null,
      presetAccuracy: enough ? presetCorrect / examples.length : null,
      kinds: {
        for (final entry in counts.entries)
          entry.key: KindLearning(
            sessions: entry.value,
            recognised: entry.value >= 2 && enough
                ? (hits[entry.key] ?? 0) / entry.value
                : null,
          ),
      },
    );
  }

  /// How well [features] fit the published reference, 0 to 1, as the weighted
  /// geometric mean of the fit on each measurement the session has. A
  /// geometric mean so that one measurement being badly off cannot be made up
  /// for by the others being fine.
  double _presetFit(ExerciseReference reference, WorkoutFeatures features) {
    var logSum = 0.0;
    var weightSum = 0.0;

    void add(double? value, ValueRange range, double margin, double weight) {
      if (value == null) return;
      logSum += weight * math.log(range.fit(value, margin: margin));
      weightSum += weight;
    }

    add(features.met, reference.met, 1.5, 1.0);
    add(features.cadence, reference.cadence, 20, 1.2);
    add(features.spread, reference.spread, 0.05, 0.6);

    // Nothing measured that the reference speaks to: no evidence either way.
    if (weightSum == 0) return 0.5;
    return math.exp(logSum / weightSum);
  }

  /// The most a single measurement may count against a match, in scale units.
  /// Past this, being further off adds nothing: a session that is at the other
  /// end of the day is not *more* different than one that is merely at another
  /// time.
  static const _farthest = 3.0;

  /// How alike two sessions are, 0 to 1, over the measurements both carry, or
  /// null when they share too few to compare.
  ///
  /// The differences are combined as a power mean of order four rather than as
  /// an average of squares. An average lets six measurements that agree
  /// outvote one that is wildly off — a session at 165 steps a minute and one
  /// at 55 would come out "fairly similar" because both had a similar
  /// heart-rate spread — whereas the larger the exponent, the more a single
  /// glaring difference dominates, which is how a person would compare them.
  double? _similarity(WorkoutFeatures a, WorkoutFeatures b) {
    var sum = 0.0;
    var weights = 0.0;
    var shared = 0;
    for (final entry in _scales.entries) {
      final left = a[entry.key];
      final right = b[entry.key];
      if (left == null || right == null) continue;
      final difference = math.min(
        entry.value.distance(left, right).abs(),
        _farthest,
      );
      sum += entry.value.weight * math.pow(difference, 4);
      weights += entry.value.weight;
      shared++;
    }
    if (shared < minimumShared || weights == 0) return null;
    return math.exp(-math.sqrt(sum / weights) / 2);
  }
}

class _Scale {
  const _Scale(
    this.size, {
    this.weight = 1,
    this.logarithmic = false,
    this.circular,
  });

  /// One unit of difference, in the measurement's own units (or its logarithm).
  final double size;
  final double weight;

  /// Compared as ratios — a 90-minute session is as far from a 60-minute one
  /// as a 30 is from a 20.
  final bool logarithmic;

  /// The period of a measurement that wraps, such as the hour of the day.
  final double? circular;

  double distance(double a, double b) {
    if (logarithmic) {
      return (math.log(math.max(a, 1e-3)) - math.log(math.max(b, 1e-3))) / size;
    }
    var difference = (a - b).abs();
    final period = circular;
    if (period != null) difference = math.min(difference, period - difference);
    return difference / size;
  }
}
