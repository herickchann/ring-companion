import 'dart:math' as math;

import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/heart_rate_profile.dart';
import 'package:ring_companion/domain/services/robust_stats.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
import 'package:ring_companion/domain/services/workout_features.dart';

/// Finds effort that steps cannot see.
///
/// [WorkoutDetector] reads the step log, and a session of lifting, cycling or
/// anything done standing in one place leaves almost no steps in it — so it
/// is invisible there however hard it was. What it does leave is a heart that
/// stays well above resting for a sustained stretch while the legs go
/// nowhere. This looks for that.
///
/// It is a candidate finder, not a verdict. A heart rate held high with no
/// movement is also what a stressful meeting, a hot room or a large coffee
/// look like, so everything found here arrives unconfirmed and is put to the
/// wearer; one they dismiss is remembered, so it is not asked about again.
class EffortBoutDetector {
  const EffortBoutDetector({
    this.minimumIntensity = 0.40,
    this.minimumSamples = 3,
    this.minimumSpan = const Duration(minutes: 15),
    this.maximumStepsPerMinute = 40,
  });

  /// The bottom of ACSM's moderate band, as a share of heart-rate reserve.
  /// Lifting sits in or above it; ordinary standing and walking about does
  /// not.
  final double minimumIntensity;

  /// Readings in a row that must all clear the bar. One is a spike and two a
  /// coincidence.
  final int minimumSamples;

  /// How long the effort must last, first reading to last.
  final Duration minimumSpan;

  /// Above this the step detector is the one that should be describing it.
  final double maximumStepsPerMinute;

  /// Logging slower than this cannot show a sustained anything.
  static const _slowestUsefulLog = Duration(minutes: 20);

  /// [heartRate] must already be cleaned. [excluding] are the stretches already
  /// accounted for — step-detected sessions and sleep — and readings inside
  /// them are not looked at.
  List<DetectedWorkout> detect({
    required List<HeartRateSample> heartRate,
    required List<ActivityInterval> intervals,
    required HeartRateProfile profile,
    List<({DateTime start, DateTime end})> excluding = const [],
  }) {
    if (heartRate.length < minimumSamples) return const [];

    final samples = [...heartRate]
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final typical = _typicalGap(samples);
    if (typical == null || typical > _slowestUsefulLog) return const [];

    // Tolerates one reading missing from the run — a loose ring drops them —
    // but not a gap that is really two efforts.
    final longestGap = Duration(
      seconds: math.max((typical.inSeconds * 2.5).round(), 8 * 60),
    );
    final half = typical ~/ 2;

    bool isExcluded(DateTime time) => excluding.any(
      (span) => !time.isBefore(span.start) && time.isBefore(span.end),
    );

    final found = <DetectedWorkout>[];
    var run = <HeartRateSample>[];

    void flush() {
      final bout = _build(run, half, intervals);
      if (bout != null) found.add(bout);
      run = [];
    }

    final intensity = profile.smoothedIntensities(samples);
    for (var i = 0; i < samples.length; i++) {
      final sample = samples[i];
      final qualifies =
          intensity[i] >= minimumIntensity && !isExcluded(sample.timestamp);
      if (!qualifies) {
        flush();
        continue;
      }
      if (run.isNotEmpty &&
          sample.timestamp.difference(run.last.timestamp) > longestGap) {
        flush();
      }
      run.add(sample);
    }
    flush();

    return found;
  }

  DetectedWorkout? _build(
    List<HeartRateSample> run,
    Duration half,
    List<ActivityInterval> intervals,
  ) {
    if (run.length < minimumSamples) return null;
    if (run.last.timestamp.difference(run.first.timestamp) < minimumSpan) {
      return null;
    }

    final start = run.first.timestamp.subtract(half);
    final end = run.last.timestamp.add(half);
    final minutes = end.difference(start).inSeconds / 60;

    final activity = ActivityWindow.of(intervals, start, end);
    if (activity.steps / minutes > maximumStepsPerMinute) return null;

    final bpm = [for (final s in run) s.bpm];
    return DetectedWorkout(
      start: start,
      end: end,
      kind: WorkoutKind.other,
      steps: activity.steps.round(),
      calories: activity.kilocalories.round(),
      averageHeartRate: RobustStats.mean(bpm.map((b) => b.toDouble()))!.round(),
      peakHeartRate: WorkoutDetector.peakOf(bpm),
      origin: WorkoutOrigin.heartRate,
    );
  }

  /// The usual gap between readings, or null when there are none to measure.
  /// A median, so a night with the ring off does not stretch it.
  Duration? _typicalGap(List<HeartRateSample> sorted) {
    final gaps = <double>[
      for (var i = 1; i < sorted.length; i++)
        if (sorted[i].timestamp.difference(sorted[i - 1].timestamp) >
                Duration.zero &&
            sorted[i].timestamp.difference(sorted[i - 1].timestamp) <=
                const Duration(minutes: 60))
          sorted[i].timestamp
              .difference(sorted[i - 1].timestamp)
              .inSeconds
              .toDouble(),
    ];
    final median = RobustStats.median(gaps);
    return median == null ? null : Duration(seconds: median.round());
  }
}
