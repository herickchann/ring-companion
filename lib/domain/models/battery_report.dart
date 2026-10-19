import 'package:ring_companion/data/local/app_database.dart';

/// What the ring's charge is doing, as distinct from what it claims.
///
/// Every reading taken within days of a charge has said 100, and the one
/// taken after eight days with nothing in between said 3. Nothing has yet
/// shown what the figure does across that stretch, so the absolute number is
/// treated as carrying little information and no threshold on it is trusted
/// to fire in time. What does carry information is movement: the first step
/// down off the post-charge plateau.
enum BatteryTrend {
  /// Nothing recorded yet.
  unknown,

  /// On the charger now.
  charging,

  /// Reporting the same level it has reported since it was last charged.
  /// The normal state, and it says nothing about how much is left.
  holding,

  /// The level has left its plateau. On a gauge that sits still and then
  /// falls off a cliff, this is the signal.
  falling,
}

/// The charge, read as a trend rather than as a percentage.
class BatteryReport {
  const BatteryReport({
    this.level,
    this.readAt,
    this.steadySince,
    this.steadyReadings = 0,
    this.trend = BatteryTrend.unknown,
    this.lastChargeAt,
    this.longestRun,
    this.runsWatched = 0,
  });

  /// What the ring claims, verbatim. Shown with its age rather than mapped
  /// onto a word, because the word would be the same every day for a week.
  final int? level;
  final DateTime? readAt;

  /// When the level last changed — the start of the run it is sitting in.
  final DateTime? steadySince;

  /// How many readings that run holds. "Flat for 15 days" and "the same in
  /// eight readings" are different claims, and only the second is what was
  /// observed.
  final int steadyReadings;

  final BatteryTrend trend;

  /// When the most recent charge was first seen. Null if the app has never
  /// had the ring connected while it was on the charger — which says nothing
  /// about whether it was charged, only that nobody was watching.
  final DateTime? lastChargeAt;

  /// The longest stretch between two charges that the app watched all the way
  /// through, or null until it has watched two. This is what the ring has
  /// been seen to last, not what it can last: a charge topped up early ends a
  /// run early, which is why the longest is kept rather than the average.
  final Duration? longestRun;

  /// How many such stretches [longestRun] was picked from.
  final int runsWatched;

  /// Worth saying out loud. The threshold is generous because the time left
  /// once this gauge starts moving is short.
  bool get needsAttention =>
      level != null && level! <= 20 && trend != BatteryTrend.charging;

  bool isStale({DateTime? now}) =>
      readAt == null ||
      (now ?? DateTime.now()).difference(readAt!) > const Duration(minutes: 15);

  /// How far through [longestRun] the ring is, as time rather than as a
  /// reading: 0.6 is "60% of the longest it has been seen to last". Past 1 it
  /// is already beyond anything seen. Null when either end is unknown, or on
  /// the charger.
  double? runFraction({DateTime? now}) {
    final charged = lastChargeAt;
    final run = longestRun;
    if (charged == null ||
        run == null ||
        run.inMinutes <= 0 ||
        trend == BatteryTrend.charging) {
      return null;
    }
    final elapsed = (now ?? DateTime.now()).difference(charged);
    return elapsed.inMinutes / run.inMinutes;
  }

  /// Two charges closer than this are one charge with the ring lifted off and
  /// put back, and a run shorter than this is not a run.
  static const _minRun = Duration(hours: 12);

  /// The longest silence a run can contain and still count as watched. Past
  /// this, the ring could have run flat and been charged again without the
  /// app ever seeing either.
  static const _watchGap = Duration(days: 2);

  /// Reads the trend out of the recorded history.
  ///
  /// [history] is oldest first. The run of rows matching the level the ring
  /// reports now is the current plateau; the row before that run says which
  /// way we arrived on it, and that is the whole test. Arriving from a higher
  /// level means discharging. Arriving from a lower one means it was charged,
  /// and this plateau is the new full.
  static BatteryReport from({
    required int? level,
    required DateTime? readAt,
    required bool charging,
    required List<BatteryReadingRow> history,
  }) {
    if (level == null) return const BatteryReport();

    final chargeStarts = _chargeStarts(history);
    final runs = _watchedRuns(history, chargeStarts);
    final longest = runs.length >= 2
        ? runs.reduce((a, b) => a > b ? a : b)
        : null;

    if (charging) {
      return BatteryReport(
        level: level,
        readAt: readAt,
        trend: BatteryTrend.charging,
        lastChargeAt: chargeStarts.lastOrNull ?? readAt,
        longestRun: longest,
        runsWatched: runs.length,
      );
    }

    var matched = 0;
    for (var i = history.length - 1; i >= 0; i--) {
      if (history[i].level != level) break;
      matched++;
    }

    final priorIndex = history.length - 1 - matched;
    final prior = priorIndex >= 0 ? history[priorIndex] : null;

    return BatteryReport(
      level: level,
      readAt: readAt,
      steadySince: matched > 0
          ? history[history.length - matched].timestamp
          : readAt,
      steadyReadings: matched,
      trend: prior != null && prior.level > level
          ? BatteryTrend.falling
          : BatteryTrend.holding,
      lastChargeAt: chargeStarts.lastOrNull,
      longestRun: longest,
      runsWatched: runs.length,
    );
  }

  /// The first reading of each stretch of charging readings.
  ///
  /// The start is when the app first saw the ring on the charger, which can
  /// trail the real start by however long the phone took to notice — small
  /// against a run of days.
  static List<DateTime> _chargeStarts(List<BatteryReadingRow> history) {
    final starts = <DateTime>[];
    for (var i = 0; i < history.length; i++) {
      final reading = history[i];
      if (!reading.charging) continue;
      if (i > 0 && history[i - 1].charging) continue;
      if (starts.isNotEmpty &&
          reading.timestamp.difference(starts.last) < _minRun) {
        continue;
      }
      starts.add(reading.timestamp);
    }
    return starts;
  }

  /// The length of every stretch between two charges that the app was in
  /// contact with the ring throughout.
  static List<Duration> _watchedRuns(
    List<BatteryReadingRow> history,
    List<DateTime> starts,
  ) {
    final runs = <Duration>[];
    for (var k = 0; k + 1 < starts.length; k++) {
      final from = starts[k];
      final to = starts[k + 1];
      final inside = [
        for (final reading in history)
          if (!reading.timestamp.isBefore(from) &&
              !reading.timestamp.isAfter(to))
            reading.timestamp,
      ];
      var watched = true;
      for (var i = 1; i < inside.length; i++) {
        if (inside[i].difference(inside[i - 1]) > _watchGap) {
          watched = false;
          break;
        }
      }
      if (watched) runs.add(to.difference(from));
    }
    return runs;
  }
}

/// How much of the record the app was actually watching.
///
/// A line that never moves across a fortnight reads as a fortnight of
/// watching. The charge can only be asked for while the app is connected to
/// the ring, so the line is as much a record of when the phone was nearby as
/// of what the ring said — and this is the part that says which.
class BatteryCoverage {
  const BatteryCoverage({
    this.readings = 0,
    this.daysSeen = 0,
    this.spanDays = 0,
    this.longestSilence = Duration.zero,
    this.silenceFrom,
    this.silenceTo,
  });

  /// [history] is oldest first. The span runs from the first reading's day to
  /// today, and the silence includes the stretch since the last reading.
  factory BatteryCoverage.of(List<BatteryReadingRow> history, {DateTime? now}) {
    if (history.isEmpty) return const BatteryCoverage();
    final clock = now ?? DateTime.now();

    var longest = Duration.zero;
    DateTime? from;
    DateTime? to;
    void consider(DateTime start, DateTime end) {
      final gap = end.difference(start);
      if (gap <= longest) return;
      longest = gap;
      from = start;
      to = end;
    }

    for (var i = 1; i < history.length; i++) {
      consider(history[i - 1].timestamp, history[i].timestamp);
    }
    consider(history.last.timestamp, clock);

    final daysSeen = {
      for (final reading in history) _dayNumber(reading.timestamp),
    };

    return BatteryCoverage(
      readings: history.length,
      daysSeen: daysSeen.length,
      spanDays: _dayNumber(clock) - _dayNumber(history.first.timestamp) + 1,
      longestSilence: longest,
      silenceFrom: from,
      silenceTo: to,
    );
  }

  final int readings;

  /// Calendar days with at least one reading.
  final int daysSeen;

  /// Calendar days from the first reading to today, inclusive.
  final int spanDays;

  final Duration longestSilence;
  final DateTime? silenceFrom;
  final DateTime? silenceTo;

  /// Counted in UTC so that a daylight-saving change cannot make a day 23
  /// hours long and swallow one from the count.
  static int _dayNumber(DateTime time) =>
      DateTime.utc(time.year, time.month, time.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
}
