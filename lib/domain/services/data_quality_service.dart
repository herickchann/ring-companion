/// Coverage is an engineering eligibility gate, not a sensor accuracy claim.
class SignalCoverage {
  const SignalCoverage(this.observed, this.expected, this.largestGapMinutes);
  final int observed;
  final int expected;
  final int largestGapMinutes;
  double get fraction => expected <= 0 ? 0 : (observed / expected).clamp(0, 1);
  bool get isSufficient =>
      observed >= 3 && fraction >= .7 && largestGapMinutes <= 120;
}

class DataQualityService {
  const DataQualityService();
  SignalCoverage coverage(
    Iterable<DateTime> timestamps,
    DateTime start,
    DateTime end, {
    required Duration cadence,
  }) {
    if (cadence <= Duration.zero) {
      throw ArgumentError.value(cadence, 'cadence', 'Must be positive.');
    }
    final times =
        timestamps
            .where((t) => !t.isBefore(start) && t.isBefore(end))
            .toSet()
            .toList()
          ..sort();
    final expected = end.isAfter(start)
        ? (end.difference(start).inMicroseconds / cadence.inMicroseconds).ceil()
        : 0;
    final occupied = {
      for (final time in times)
        time.difference(start).inMicroseconds ~/ cadence.inMicroseconds,
    };
    var gap = 0;
    var previous = start;
    for (final time in [...times, end]) {
      final minutes = time.difference(previous).inMinutes;
      if (minutes > gap) gap = minutes;
      previous = time;
    }
    return SignalCoverage(occupied.length, expected, gap);
  }
}
