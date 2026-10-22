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

  /// Minimum elapsed time for a supported estimate, not continuous sensing.
  static const restingWindowMinutes = 10;

  /// The ring supports periodic logs up to an hour apart. Three hourly
  /// observations support a sampled estimate, not a sustained ten-minute rate.
  static const maxRestingSampleGapMinutes = 60;

  /// Below this many good samples the night has not been measured, and a
  /// dash is a more honest answer than a number.
  static const minimumRestingSamples = 3;

  static bool isPlausibleSample(int bpm) =>
      bpm >= minSampleBpm && bpm <= maxSampleBpm;

  static bool isPlausibleResting(double bpm) =>
      bpm >= minSampleBpm && bpm <= maxSampleBpm;

  /// Applies the app's input bounds. A high or low value is not automatically
  /// an artifact. Optional outlier filtering is reserved for resting data;
  /// exercise peaks and transitions remain in the general trace.
  static List<HeartRateSample> clean(
    Iterable<HeartRateSample> samples, {
    bool rejectIsolatedOutliers = false,
  }) {
    final gated = samples.where((s) => isPlausibleSample(s.bpm)).toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return rejectIsolatedOutliers ? _rejectOutliers(gated) : gated;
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
      final neighbours = [
        for (var j = from; j < to; j++)
          if (sorted[j].source == sorted[i].source &&
              sorted[j].timestamp.difference(sorted[i].timestamp).abs() <=
                  const Duration(minutes: 30))
            sorted[j],
      ];
      // Sparse readings cannot establish an isolated optical artifact.
      if (neighbours.length < 2 * _hampelHalfWindow + 1 ||
          neighbours.first.timestamp == sorted[i].timestamp ||
          neighbours.last.timestamp == sorted[i].timestamp) {
        kept.add(sorted[i]);
        continue;
      }
      final window = [for (final sample in neighbours) sample.bpm.toDouble()];

      final median = _median(window);
      final mad = _median([for (final v in window) (v - median).abs()]);
      final threshold = math.max(_hampelSigmas * 1.4826 * mad, _hampelFloorBpm);

      final supportedByAdjacent = [i - 1, i + 1].any(
        (j) =>
            j >= 0 &&
            j < sorted.length &&
            sorted[j].source == sorted[i].source &&
            sorted[j].timestamp.difference(sorted[i].timestamp).abs() <=
                const Duration(minutes: 30) &&
            (sorted[j].bpm - sorted[i].bpm).abs() <= _hampelFloorBpm,
      );
      // Preserve a supported change, even when it differs from the local
      // median. Only an isolated observation is a rejection candidate.
      if (supportedByAdjacent || (sorted[i].bpm - median).abs() <= threshold) {
        kept.add(sorted[i]);
      }
    }
    return kept;
  }

  /// Resting heart rate over a window of samples, or null when the window was
  /// not measured well enough to produce one.
  ///
  /// [samples] must already be restricted to the intended resting context.
  /// Only periodic logs are used; live workout streams and spot checks have
  /// different sampling contexts and are kept separate from overnight trends.
  static RestingHeartRate? resting(Iterable<HeartRateSample> samples) {
    final logged = samples
        .where((s) => s.source == HeartRateSource.log)
        .toList();
    final accepted = clean(logged, rejectIsolatedOutliers: true);
    if (accepted.length < minimumRestingSamples) return null;

    final values = accepted.map((s) => s.bpm.toDouble()).toList();
    final average = values.reduce((a, b) => a + b) / values.length;
    final lowest = _lowestSampledMean(accepted);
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

  /// Lowest mean supported by at least three periodic observations spanning
  /// ten minutes or more, with no gap above the supported hourly cadence.
  /// Sparse observations are never described as continuous measurement.
  static double? _lowestSampledMean(List<HeartRateSample> sorted) {
    const window = Duration(minutes: restingWindowMinutes);
    const maxGap = Duration(minutes: maxRestingSampleGapMinutes);
    const maxSpan = Duration(minutes: maxRestingSampleGapMinutes * 2);

    double? lowest;
    for (var start = 0; start < sorted.length; start++) {
      var sum = 0;
      for (var end = start; end < sorted.length; end++) {
        if (end > start &&
            sorted[end].timestamp.difference(sorted[end - 1].timestamp) >
                maxGap) {
          break;
        }
        sum += sorted[end].bpm;
        final span = sorted[end].timestamp.difference(sorted[start].timestamp);
        if (span > maxSpan) break;
        if (span < window || end - start + 1 < minimumRestingSamples) continue;
        final mean = sum / (end - start + 1);
        if (lowest == null || mean < lowest) lowest = mean;
        break;
      }
    }

    // No supported sampling window means the estimate is unavailable.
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

  /// The headline figure: the lowest supported sampled mean of the night.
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
