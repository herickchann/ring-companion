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

  /// How many standard errors the medians of [recent] and [reference] sit
  /// apart, signed like `recent - reference`.
  ///
  /// The error uses the standard deviation, which outliers widen, so one odd
  /// night makes a difference harder to call rather than easier. [floor] is
  /// the smallest spread either group may claim. Zero when either group is
  /// too small to vary.
  static double separation(
    List<double> recent,
    List<double> reference, {
    required double floor,
  }) {
    if (recent.length < 2 || reference.length < 2) return 0;
    double variance(List<double> values) =>
        math.pow(math.max(standardDeviation(values)!, floor), 2) /
        values.length;
    final error =
        _medianInefficiency * math.sqrt(variance(recent) + variance(reference));
    return (median(recent)! - median(reference)!) / error;
  }

  /// A median's standard error over a mean's, for normally distributed data.
  static const _medianInefficiency = 1.2533;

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
