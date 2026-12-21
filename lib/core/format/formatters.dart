import 'package:intl/intl.dart';

/// Presentation helpers. Kept in one place so a duration reads the same on
/// every screen.
class Format {
  Format._();

  static final _time = DateFormat('HH:mm');
  static final _weekday = DateFormat('EEE');
  static final _dayMonth = DateFormat('d MMM');
  static final _longDate = DateFormat('EEEE d MMMM');
  static final _weekdayLong = DateFormat('EEEE');
  static final _date = DateFormat('d MMM y');
  static final _month = DateFormat('MMMM');
  static final _monthYear = DateFormat('MMMM y');

  static String time(DateTime value) => _time.format(value);
  static String clockTime(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';
  static String weekday(DateTime value) => _weekday.format(value);
  static String dayMonth(DateTime value) => _dayMonth.format(value);
  static String weekdayDate(DateTime value) =>
      '${weekday(value)} ${dayMonth(value)}';
  static String month(DateTime value) => _month.format(value);
  static String monthYear(DateTime value) => _monthYear.format(value);
  static String longDate(DateTime value) => _longDate.format(value);
  static String weekdayLong(DateTime value) => _weekdayLong.format(value);
  static String dateTime(DateTime value) =>
      '${_date.format(value)} · ${time(value)}';

  /// `7h 42m`, or `42m` when under an hour.
  static String duration(int minutes) {
    if (minutes <= 0) return '0m';
    final hours = minutes ~/ 60;
    final remainder = minutes % 60;
    if (hours == 0) return '${remainder}m';
    return '${hours}h ${remainder}m';
  }

  /// A duration without empty minutes, for goals and scales: `8h`, `7h 30m`.
  static String compactDuration(int minutes) =>
      minutes >= 60 && minutes % 60 == 0
      ? '${minutes ~/ 60}h'
      : duration(minutes);

  static String shortDuration(int minutes) {
    final hours = minutes / 60;
    return hours >= 1 ? '${hours.toStringAsFixed(1)}h' : '${minutes}m';
  }

  /// Thousands separators, because six-figure step counts happen.
  static String count(num value) => NumberFormat.decimalPattern().format(value);

  static String distance(int meters) {
    if (meters < 1000) return '$meters m';
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }

  static String percent(double fraction) => '${(fraction * 100).round()}%';

  static String signedTemperature(double delta) {
    final sign = delta >= 0 ? '+' : '−';
    return '$sign${delta.abs().toStringAsFixed(2)} °C';
  }

  static String signed(num delta, {String unit = ''}) {
    final sign = delta >= 0 ? '+' : '−';
    return '$sign${delta.abs().round()}$unit';
  }

  /// "just now", "12 min ago", "3 h ago", "yesterday", or a date.
  /// How long ago something was, as a span rather than as a moment: "3 days"
  /// rather than "3 days ago", for sentences that bring their own verb.
  static String elapsed(DateTime? value, {DateTime? now}) {
    if (value == null) return 'unknown';
    return span((now ?? DateTime.now()).difference(value));
  }

  /// A length of time in the one unit that reads naturally for its size.
  static String span(Duration difference) {
    if (difference.inMinutes < 60) return '${difference.inMinutes} min';
    if (difference.inHours < 48) return '${difference.inHours} h';
    return '${difference.inDays} days';
  }

  static String relative(DateTime? value, {DateTime? now}) {
    if (value == null) return 'never';
    final clock = now ?? DateTime.now();
    final difference = clock.difference(value);

    if (difference.inSeconds < 90) return 'just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes} min ago';
    if (difference.inHours < 24) return '${difference.inHours} h ago';
    if (difference.inDays == 1) return 'yesterday';
    if (difference.inDays < 7) return '${difference.inDays} days ago';
    return dayMonth(value);
  }
}
