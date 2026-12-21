import 'package:ring_companion/core/format/formatters.dart';

/// How much of the sleep record one page shows.
enum SleepRange {
  night('Night'),
  week('Week'),
  month('Month'),
  year('Year');

  const SleepRange(this.label);
  final String label;
}

/// A week, month or year of nights. Weeks are counted back from today, so the
/// latest one always holds seven nights; months and years follow the calendar.
class SleepPeriod {
  const SleepPeriod._(this.range, this.from, this.to);

  factory SleepPeriod.containing(
    DateTime date, {
    required SleepRange range,
    required DateTime today,
  }) {
    switch (range) {
      case SleepRange.night:
        return SleepPeriod._(range, date, date);
      case SleepRange.week:
        // Counted in UTC: a daylight-saving change must not move a week.
        final daysAgo = DateTime.utc(
          today.year,
          today.month,
          today.day,
        ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;
        final end = DateTime(
          today.year,
          today.month,
          today.day - daysAgo ~/ 7 * 7,
        );
        return SleepPeriod._(
          range,
          DateTime(end.year, end.month, end.day - 6),
          end,
        );
      case SleepRange.month:
        return SleepPeriod._(
          range,
          DateTime(date.year, date.month),
          DateTime(date.year, date.month + 1, 0),
        );
      case SleepRange.year:
        return SleepPeriod._(
          range,
          DateTime(date.year),
          DateTime(date.year, 12, 31),
        );
    }
  }

  final SleepRange range;

  /// First and last day, both included. The last may still be to come.
  final DateTime from;
  final DateTime to;

  DateTime get dayBefore => DateTime(from.year, from.month, from.day - 1);
  DateTime get dayAfter => DateTime(to.year, to.month, to.day + 1);

  String labelFor(DateTime today) => switch (range) {
    SleepRange.night => Format.dayMonth(from),
    SleepRange.week =>
      to == today
          ? 'Past 7 nights'
          : '${Format.dayMonth(from)} – ${Format.dayMonth(to)}',
    SleepRange.month => Format.monthYear(from),
    SleepRange.year => '${from.year}',
  };

  /// Names the period in a sentence about the one after it.
  String get asComparison => switch (range) {
    SleepRange.night || SleepRange.week => 'the week before',
    SleepRange.month => Format.month(from),
    SleepRange.year => '${from.year}',
  };
}
