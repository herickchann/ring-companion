import 'dart:math' as math;

import 'package:ring_companion/domain/models/samples.dart';

/// Signal quality gates and the resting-heart-rate estimator.
///
/// The ring hands us a single number per sample with no confidence flag and no
/// access to the underlying PPG waveform, so every quality judgement has to be
/// made from the sequence of numbers itself. Three defences, in order:
///
///  1. A physiological gate, which throws away values the optical sensor
///     cannot legitimately produce. These are parsing or contact artefacts,
///     not heartbeats.
///  2. A Hampel filter, which throws away values that disagree with their own
///     neighbours. A loose ring briefly locking onto a motion harmonic reports
///     150 in the middle of a run of 54s; a real heart does not do that.
///  3. An aggregate that cannot be moved by what survives anyway: the lowest
///     sustained ten-minute mean, rather than a minimum or a bare percentile.
///
/// The window and the aggregate follow Oura's published method — resting heart
/// rate is read from time in bed, sampled every ten minutes, and reported as
/// both an average and a lowest value. The physiological band follows Apple's
/// published sensor range of 30–210 bpm.
class HeartRateQuality {
  HeartRateQuality._();

  /// The widest band the optical sensor can legitimately report. Apple
  /// publishes 30–210 bpm for this class of PPG sensor; outside it a value is
  /// an artefact by definition, whatever the ring claims.
  static const minSampleBpm = 30;
  static const maxSampleBpm = 210;

  /// A *resting* figure is a far narrower claim than an instantaneous one.
  /// Below 35 the sensor is almost certainly counting every other beat; above
  /// 120 it is almost certainly not measuring rest. Either way the number is
  /// not one to put on a screen next to the word "resting".
  static const minRestingBpm = 35;
  static const maxRestingBpm = 120;

  /// Samples either side of a value that the Hampel filter judges it against.
  static const _hampelHalfWindow = 3;

  /// Standard Hampel rejection: three scaled median absolute deviations.
  static const _hampelSigmas = 3.0;

  /// Floor under the rejection threshold, in bpm.
  ///
  /// Overnight heart rate is quantised to whole numbers and often sits dead
  /// flat for half an hour at a time, which drives the median absolute
  /// deviation to zero and would make the filter reject every ordinary breath
  /// of variation. Nothing within 12 bpm of its neighbours is ever discarded.
  static const _hampelFloorBpm = 12.0;

  /// Oura samples resting heart rate every ten minutes. Averaging over at
  /// least that much time is what stops one bad sample setting the figure.
  static const restingWindowMinutes = 10;

  /// Below this many good samples the night has not been measured, and a
  /// dash is a more honest answer than a number.
  static const minimumRestingSamples = 6;

  static bool isPlausibleSample(int bpm) =>
      bpm >= minSampleBpm && bpm <= maxSampleBpm;

  static bool isPlausibleResting(double bpm) =>
      bpm >= minRestingBpm && bpm <= maxRestingBpm;

  /// Drops values outside the sensor's range, then values that disagree with
  /// their neighbours. Input need not be sorted; output is, by time.
  static List<HeartRateSample> clean(Iterable<HeartRateSample> samples) {
    final gated = samples.where((s) => isPlausibleSample(s.bpm)).toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return _rejectOutliers(gated);
  }

  /// Hampel filter over a sliding window of [_hampelHalfWindow] samples each
  /// side. Rejected samples are dropped rather than replaced: an invented
  /// value would be indistinguishable from a measured one downstream, and a
  /// gap in a chart is the truth about a gap in the data.
  static List<HeartRateSample> _rejectOutliers(List<HeartRateSample> sorted) {
    if (sorted.length < 2 * _hampelHalfWindow + 1) return sorted;

    final kept = <HeartRateSample>[];
    for (var i = 0; i < sorted.length; i++) {
      final from = math.max(0, i - _hampelHalfWindow);
      final to = math.min(sorted.length, i + _hampelHalfWindow + 1);
      final window = [for (var j = from; j < to; j++) sorted[j].bpm.toDouble()];

      final median = _median(window);
      final mad = _median([for (final v in window) (v - median).abs()]);
      final threshold = math.max(_hampelSigmas * 1.4826 * mad, _hampelFloorBpm);

      if ((sorted[i].bpm - median).abs() <= threshold) kept.add(sorted[i]);
    }
    return kept;
  }

  /// Resting heart rate over a window of samples, or null when the window was
  /// not measured well enough to produce one.
  ///
  /// [samples] should already be restricted to the night. Only the ring's own
  /// periodic log is used: live and manual readings are taken while the user
  /// is awake, holding still and watching a screen, which is a different
  /// physiological state and a much noisier signal.
  static RestingHeartRate? resting(Iterable<HeartRateSample> samples) {
    final logged = samples
        .where((s) => s.source == HeartRateSource.log)
        .toList();
    final accepted = clean(logged);
    if (accepted.length < minimumRestingSamples) return null;

    final values = accepted.map((s) => s.bpm.toDouble()).toList();
    final average = values.reduce((a, b) => a + b) / values.length;
    final lowest = _lowestSustainedMean(accepted);
    if (lowest == null || !isPlausibleResting(lowest)) return null;

    return RestingHeartRate(
      bpm: lowest,
      averageBpm: average,
      sampleCount: accepted.length,
      rejectedCount: logged.length - accepted.length,
      from: accepted.first.timestamp,
      to: accepted.last.timestamp,
    );
  }

  /// The lowest mean of any run of samples spanning at least
  /// [restingWindowMinutes].
  ///
  /// A nightly minimum tracks whichever single sample read lowest, and a bare
  /// percentile of the whole night is pulled around by how much of the window
  /// the user actually spent asleep. The quietest sustained ten minutes is
  /// neither: it needs several samples to agree before it will move.
  ///
  /// Runs that only span that long by bridging a gap in the data are skipped —
  /// two samples an hour apart are not ten minutes of anything.
  static double? _lowestSustainedMean(List<HeartRateSample> sorted) {
    if (sorted.isEmpty) return null;
    if (sorted.length == 1) return sorted.first.bpm.toDouble();

    const window = Duration(minutes: restingWindowMinutes);
    final maxSpan = window * 3;

    double? lowest;
    for (var start = 0; start < sorted.length; start++) {
      var sum = 0;
      for (var end = start; end < sorted.length; end++) {
        sum += sorted[end].bpm;
        final span = sorted[end].timestamp.difference(sorted[start].timestamp);
        if (span < window) continue;
        if (span > maxSpan) break;
        final mean = sum / (end - start + 1);
        if (lowest == null || mean < lowest) lowest = mean;
        break;
      }
    }

    // A sampling interval longer than the window — the ring logging every
    // half hour, say — never produces a run, so fall back to the tenth
    // percentile of the night rather than reporting nothing at all.
    return lowest ?? _percentile(sorted.map((s) => s.bpm.toDouble()), 0.1);
  }

  static double _median(List<double> values) {
    final sorted = [...values]..sort();
    final middle = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[middle]
        : (sorted[middle - 1] + sorted[middle]) / 2;
  }

  static double _percentile(Iterable<double> values, double fraction) {
    final sorted = values.toList()..sort();
    final index = ((sorted.length - 1) * fraction).round().clamp(
      0,
      sorted.length - 1,
    );
    return sorted[index];
  }
}

/// A night's resting heart rate, with enough context to say how well it was
/// measured.
class RestingHeartRate {
  const RestingHeartRate({
    required this.bpm,
    required this.averageBpm,
    required this.sampleCount,
    required this.rejectedCount,
    required this.from,
    required this.to,
  });

  /// The headline figure: the quietest sustained stretch of the night.
  final double bpm;

  /// The mean across the whole window, which sits above [bpm] and is what
  /// moves when a night is genuinely restless rather than briefly noisy.
  final double averageBpm;

  final int sampleCount;

  /// Samples the quality gates threw away. A high count next to a low
  /// [sampleCount] means the ring was loose, not that the heart was strange.
  final int rejectedCount;

  final DateTime from;
  final DateTime to;

  Duration get span => to.difference(from);
}
