import 'dart:math' as math;

import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/services/robust_stats.dart';

/// The character of a stretch of raw accelerometer data, in four numbers.
///
/// Only a session recorded with the phone connected has any: the ring streams
/// its accelerometer over the link and keeps none of it, so a workout found
/// afterwards in the history has steps and heart rate and nothing else.
///
/// These are deliberately *shape* measures rather than anything tied to a
/// public dataset. Published activity-recognition data was recorded on wrists,
/// chests and ankles at 50–100 Hz, and a finger-worn 12-bit sensor
/// streaming at its own pace does not look like any of it. What transfers is
/// the wearer's own recordings, so this reduces a session to quantities that
/// compare cleanly with the same wearer's last one: how much they moved, how
/// often it repeated, how regularly, and how steadily.
class MotionFeatures {
  const MotionFeatures({
    required this.energy,
    required this.burstiness,
    this.frequencyHz,
    this.regularity,
  });

  /// RMS of the movement left once gravity and slow drift are taken out, in g.
  final double energy;

  /// Coefficient of variation of that energy second to second. Steady
  /// pedalling is low; rallies and sets are high.
  final double burstiness;

  /// How often the movement repeats — the strongest repetition between
  /// 0.4 and 5 Hz — or null when nothing repeated.
  final double? frequencyHz;

  /// 0 to 1: how closely each repetition resembles the last. A run's stride
  /// scores high, a rally's strokes do not.
  final double? regularity;

  /// Ten seconds of data is the least that can show a repetition.
  static const _minimumSeconds = 10.0;

  static const _segmentSeconds = 8;
  static const _lowestHz = 0.4;
  static const _highestHz = 5.0;

  /// A segment quieter than this is the ring sitting still, and its
  /// "repetition" is sensor noise.
  static const _quietRms = 0.015;

  /// A repetition weaker than this is not one.
  static const _weakestRegularity = 0.15;

  static MotionFeatures? extract(List<AccelerometerSample> samples) {
    if (samples.length < 100) return null;

    final seconds =
        samples.last.timestamp
            .difference(samples.first.timestamp)
            .inMilliseconds /
        1000;
    if (seconds < _minimumSeconds) return null;

    // The rate is measured rather than assumed: it is the frames that arrived
    // over the time they took, and the ring's firmware streams at a pace of
    // its own choosing. Frames bunch up in the radio, so only the average is
    // trustworthy — the analysis below is by index, not by timestamp.
    final rate = (samples.length - 1) / seconds;
    if (rate < 5 || rate > 200) return null;

    final magnitude = [
      for (final s in samples) math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z),
    ];

    // Gravity is the same in every frame and the wrist turning is slow, so a
    // one-second moving average is both, and what is left is movement.
    final window = math.max(3, rate.round());
    final trend = _movingAverage(magnitude, window);
    final motion = [
      for (var i = 0; i < magnitude.length; i++) magnitude[i] - trend[i],
    ];

    final energy = _rms(motion, 0, motion.length);

    final perSecond = <double>[
      for (var from = 0; from + window <= motion.length; from += window)
        _rms(motion, from, from + window),
    ];

    final repetition = _repetition(motion, rate);

    return MotionFeatures(
      energy: energy,
      burstiness: RobustStats.coefficientOfVariation(perSecond) ?? 0,
      frequencyHz: repetition?.frequency,
      regularity: repetition?.strength,
    );
  }

  /// The strongest repetition, taken per eight-second segment and then across
  /// them by median, so one stretch of fumbling cannot set the figure.
  static ({double frequency, double strength})? _repetition(
    List<double> motion,
    double rate,
  ) {
    final length = (rate * _segmentSeconds).round();
    final shortest = math.max(2, (rate / _highestHz).floor());
    final longest = math.min(length ~/ 2, (rate / _lowestHz).ceil());
    if (length < 16 || longest <= shortest + 2) return null;

    final frequencies = <double>[];
    final strengths = <double>[];

    for (var from = 0; from + length <= motion.length; from += length) {
      if (_rms(motion, from, from + length) < _quietRms) continue;

      final mean = RobustStats.mean(motion.sublist(from, from + length))!;
      final segment = [
        for (var i = from; i < from + length; i++) motion[i] - mean,
      ];
      var energy = 0.0;
      for (final value in segment) {
        energy += value * value;
      }
      if (energy <= 0) continue;

      final correlation = List<double>.filled(longest + 2, 0);
      for (var lag = shortest - 1; lag <= longest + 1; lag++) {
        var sum = 0.0;
        for (var i = 0; i + lag < segment.length; i++) {
          sum += segment[i] * segment[i + lag];
        }
        correlation[lag] = sum / energy;
      }

      // The first peak is the repetition. Taking the tallest instead would
      // pick the whole-number multiples of it, which are always as strong.
      var bestLag = -1;
      for (var lag = shortest; lag <= longest; lag++) {
        final isPeak =
            correlation[lag] > correlation[lag - 1] &&
            correlation[lag] >= correlation[lag + 1];
        if (isPeak && correlation[lag] >= _weakestRegularity) {
          bestLag = lag;
          break;
        }
      }
      if (bestLag < 0) continue;

      frequencies.add(rate / bestLag);
      strengths.add(correlation[bestLag].clamp(0.0, 1.0));
    }

    if (frequencies.isEmpty) return null;
    return (
      frequency: RobustStats.median(frequencies)!,
      strength: RobustStats.median(strengths)!,
    );
  }

  static List<double> _movingAverage(List<double> values, int window) {
    final half = window ~/ 2;
    final prefix = List<double>.filled(values.length + 1, 0);
    for (var i = 0; i < values.length; i++) {
      prefix[i + 1] = prefix[i] + values[i];
    }
    return [
      for (var i = 0; i < values.length; i++)
        () {
          final from = math.max(0, i - half);
          final to = math.min(values.length, i + half + 1);
          return (prefix[to] - prefix[from]) / (to - from);
        }(),
    ];
  }

  static double _rms(List<double> values, int from, int to) {
    if (to <= from) return 0;
    var sum = 0.0;
    for (var i = from; i < to; i++) {
      sum += values[i] * values[i];
    }
    return math.sqrt(sum / (to - from));
  }
}
