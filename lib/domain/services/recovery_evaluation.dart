import 'package:ring_companion/domain/models/recovery_check_in.dart';

/// Descriptive counts, not fitted probabilities. Same-day fatigue is an
/// association; only future, fully labelled windows enter illness evaluation.
class EvaluationCounts {
  int positiveWithEvent = 0;
  int positiveWithoutEvent = 0;
  int negativeWithEvent = 0;
  int negativeWithoutEvent = 0;
  void add(bool prediction, bool event) {
    if (prediction && event) positiveWithEvent++;
    if (prediction && !event) positiveWithoutEvent++;
    if (!prediction && event) negativeWithEvent++;
    if (!prediction && !event) negativeWithoutEvent++;
  }

  int get total =>
      positiveWithEvent +
      positiveWithoutEvent +
      negativeWithEvent +
      negativeWithoutEvent;
  Map<String, Object> toJson() => {
    'n': total,
    'positiveWithEvent': positiveWithEvent,
    'positiveWithoutEvent': positiveWithoutEvent,
    'negativeWithEvent': negativeWithEvent,
    'negativeWithoutEvent': negativeWithoutEvent,
  };
}

class RecoveryEvaluation {
  const RecoveryEvaluation();
  Map<String, Object?> summarize(List<RecoveryCheckIn> entries) {
    final readiness = EvaluationCounts(),
        sleep = EvaluationCounts(),
        heart = EvaluationCounts();
    final illness = EvaluationCounts(), perceivedStress = EvaluationCounts();
    var excluded = 0;
    final byDay = {for (final e in entries) e.day: e};
    for (final entry in byDay.values) {
      final a = entry.assessment;
      final captured = DateTime.tryParse(a['capturedAt'] as String? ?? '');
      // Timing and algorithm must be known. Unknown score exposure is not blind.
      if (entry.correctedAt != null ||
          entry.viewedScore != false ||
          captured == null ||
          captured.isAfter(entry.recordedAt) ||
          a['algorithm'] != 'readiness-v4') {
        excluded++;
        continue;
      }
      final score = a['readiness'] as num?;
      final sleepMinutes = a['sleepMinutes'] as num?;
      final goal = a['sleepGoalMinutes'] as num?;
      final rhrDelta = a['restingHeartRateDelta'] as num?;
      // Compare all three rules on exactly the same labelled days.
      if (score != null &&
          sleepMinutes != null &&
          goal != null &&
          rhrDelta != null) {
        final fatigued = entry.fatigue >= 2;
        readiness.add(score < 70, fatigued);
        perceivedStress.add(score < 70, entry.stress == 2);
        sleep.add(sleepMinutes < goal - 60, fatigued);
        heart.add(rhrDelta >= 3, fatigued);
      }
      if (entry.unwell ||
          a['strainAlgorithm'] != 'strain-v2' ||
          a['strain'] == null ||
          a['strain'] == 'unknown') {
        continue;
      }
      final future = [
        for (var offset = 1; offset <= 3; offset++)
          byDay[DateTime(
            entry.day.year,
            entry.day.month,
            entry.day.day + offset,
          )],
      ];
      // No missing label is assumed healthy. Corrections cannot become ground truth.
      if (future.any(
        (e) =>
            e == null ||
            e.correctedAt != null ||
            !e.recordedAt.isAfter(captured),
      )) {
        continue;
      }
      illness.add(
        a['strain'] == 'watch' || a['strain'] == 'strained',
        future.any((e) => e!.unwell),
      );
    }
    var evaluatedOnsets = 0, missedOnsets = 0;
    final leadNights = <int>[];
    for (final entry in byDay.values) {
      if (!entry.unwell || entry.correctedAt != null) continue;
      final prior = [
        for (var offset = 1; offset <= 3; offset++)
          byDay[DateTime(
            entry.day.year,
            entry.day.month,
            entry.day.day - offset,
          )],
      ];
      // A known healthy lead-in distinguishes a new onset from an ongoing
      // episode. All prior days must have prospective usable assessments.
      if (prior.any(
        (e) =>
            e == null ||
            e.unwell ||
            e.correctedAt != null ||
            e.viewedScore != false ||
            e.assessment['algorithm'] != 'readiness-v4' ||
            e.assessment['strainAlgorithm'] != 'strain-v2' ||
            ![
              'watch',
              'strained',
              'clear',
              'settling',
            ].contains(e.assessment['strain']) ||
            DateTime.tryParse(e.assessment['capturedAt'] as String? ?? '') ==
                null ||
            DateTime.parse(
              e.assessment['capturedAt'] as String,
            ).isAfter(e.recordedAt) ||
            !e.recordedAt.isBefore(entry.recordedAt),
      )) {
        continue;
      }
      evaluatedOnsets++;
      final alerted = [
        for (var i = 0; i < prior.length; i++)
          if (['watch', 'strained'].contains(prior[i]!.assessment['strain']))
            i + 1,
      ];
      if (alerted.isEmpty) {
        missedOnsets++;
      } else {
        leadNights.add(alerted.last);
      }
    }
    return {
      'version': 1,
      'algorithm': 'readiness-v4',
      'checkInDays': byDay.length,
      'excludedDays': excluded,
      'sameDayFatigueAssociation': {
        'readinessBelow70': readiness.toJson(),
        'sleepShortfallOver60Minutes': sleep.toJson(),
        'restingHeartRateRiseAtLeast3': heart.toJson(),
      },
      'sameDayHighStressAssociation': perceivedStress.toJson(),
      'futureUnwellWithin3Days': illness.toJson(),
      'unwellOnsets': {
        'evaluable': evaluatedOnsets,
        'missed': missedOnsets,
        'leadCalendarDays': leadNights,
      },
      'interpretation':
          'Exploratory counts only. Self-reported outcomes, uncontrolled exposure, '
          'overlapping future windows and repeated observations are not independent. '
          'No accuracy claim or causal conclusion. No probability calibration applies to this heuristic score. '
          'Keep thresholds frozen during prospective evaluation; use independent participants for generalization.',
    };
  }
}
