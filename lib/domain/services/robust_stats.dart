import 'dart:math' as math;

/// The handful of summary statistics the body analyses share.
///
/// Medians rather than means throughout: a week with two feverish nights in
/// it is exactly the data these are used on, and a mean lets those two nights
/// drag the "usual" toward them.
class RobustStats {
  RobustStats._();

  /// Scales a median absolute deviation to the standard deviation it
  /// estimates for normally distributed data, so z-scores keep their meaning.
  static const madToStandardDeviation = 1.4826;

  static double? median(Iterable<double> values) {
    final sorted = values.toList()..sort();
    if (sorted.isEmpty) return null;
    final middle = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[middle]
        : (sorted[middle - 1] + sorted[middle]) / 2;
  }

  static double? mean(Iterable<double> values) {
    final list = values.toList();
    if (list.isEmpty) return null;
    return list.reduce((a, b) => a + b) / list.length;
  }

  /// The median absolute deviation from the median, scaled to a standard
  /// deviation. Zero for fewer than two values.
  static double robustSpread(Iterable<double> values) {
    final list = values.toList();
    if (list.length < 2) return 0;
    final centre = median(list)!;
    return median(list.map((v) => (v - centre).abs()))! *
        madToStandardDeviation;
  }

  /// Sample standard deviation over mean. Null when the mean is not positive
  /// or there are fewer than three values to vary.
  static double? coefficientOfVariation(Iterable<double> values) {
    final list = values.toList();
    if (list.length < 3) return null;
    final average = mean(list)!;
    if (average <= 0) return null;
    return standardDeviation(list)! / average;
  }

  static double? standardDeviation(Iterable<double> values) {
    final list = values.toList();
    if (list.length < 2) return null;
    final average = mean(list)!;
    final variance =
        list.map((v) => (v - average) * (v - average)).reduce((a, b) => a + b) /
            (list.length - 1);
    return math.sqrt(variance);
  }
}
