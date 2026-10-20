import 'dart:math' as math;

import 'package:ring_companion/domain/models/samples.dart';

/// Conservative software eligibility filters and a resting-rate estimator.
/// No waveform/contact-quality flag is available. Rejected samples are unknown,
/// and the cause cannot be diagnosed from whole BPM values. These limits and
/// windows are app heuristics, not manufacturer ranges or clinical thresholds.
class HeartRateQuality {
  HeartRateQuality._();

  /// Conservative accepted range for this app; values outside it stay unscored.
  static const minSampleBpm = 30;
  static const maxSampleBpm = 210;

  /// Additional conservative eligibility limits for our resting estimate.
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

    // No sustained qualifying window means the estimate is unavailable.
    return lowest;
  }

  static double _median(List<double> values) {
    final sorted = [...values]..sort();
    final middle = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[middle]
        : (sorted[middle - 1] + sorted[middle]) / 2;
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

  /// Samples the quality gates threw away. A high rejected count means coverage is uncertain; it does not identify the cause.
  final int rejectedCount;

  final DateTime from;
  final DateTime to;

  Duration get span => to.difference(from);
}
