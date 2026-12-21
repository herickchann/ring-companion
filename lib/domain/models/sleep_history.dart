import 'package:ring_companion/domain/models/sleep.dart';

/// Everything slept on one calendar day: the main sleep and any naps.
class SleepDay {
  const SleepDay({required this.date, this.sleep, this.naps = const []});

  final DateTime date;
  final SleepSession? sleep;
  final List<SleepSession> naps;

  /// Whether the main sleep is covered well enough to count its length. A
  /// partly recorded night would read as a short one.
  bool get isUsable => sleep?.isUsable == true && sleep!.asleepMinutes > 0;

  /// Main sleep plus the naps the wearer confirmed, or null when unknown.
  int? get totalMinutes => isUsable
      ? SleepSession.unionMinutes([
          sleep!,
          ...naps.where((nap) => nap.napConfirmed && nap.isUsable),
        ])
      : null;
}

/// The whole sleep record by day, so any range can be read without a query.
class SleepHistory {
  const SleepHistory._(this._days, this.firstDate);

  factory SleepHistory.fromSessions(List<SleepSession> sessions) {
    final grouped = <DateTime, List<SleepSession>>{};
    for (final session in sessions) {
      grouped.putIfAbsent(session.night, () => []).add(session);
    }
    DateTime? first;
    final days = <DateTime, SleepDay>{};
    for (final MapEntry(key: date, value: sleeps) in grouped.entries) {
      // The longest sleep of a day is its night, as on the night view.
      sleeps.sort((a, b) => b.asleepMinutes.compareTo(a.asleepMinutes));
      days[date] = SleepDay(
        date: date,
        sleep: sleeps.first,
        naps: sleeps.skip(1).toList(),
      );
      if (first == null || date.isBefore(first)) first = date;
    }
    return SleepHistory._(days, first);
  }

  final Map<DateTime, SleepDay> _days;

  /// The earliest day on record. Null when nothing has been recorded.
  final DateTime? firstDate;

  SleepDay day(DateTime date) => _days[date] ?? SleepDay(date: date);

  /// Every day from [from] to [to], both included, recorded or not.
  List<SleepDay> between(DateTime from, DateTime to) => [
    for (
      var date = from;
      !date.isAfter(to);
      date = DateTime(date.year, date.month, date.day + 1)
    )
      day(date),
  ];
}
