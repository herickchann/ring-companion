import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/scores.dart';

/// Locations the app navigates to by name.
///
/// The pages pushed over the tabs each carry the day they show, so a page
/// opens on the day it was opened from rather than always on today.
class AppRoutes {
  AppRoutes._();

  static const today = '/';
  static const trends = '/trends';
  static const ring = '/settings';
  static const vitals = '/vitals';
  static const firmware = '/firmware';
  static const battery = '/battery';
  static const pairing = '/pairing';
  static const workout = '/workout';
  static const training = '/training';

  /// The last week of overnight signals. Not a day page: it reads seven
  /// nights at once, so it carries no date.
  static const body = '/body';

  static String sleep(DateTime night) => '/sleep?date=${isoDay(night)}';
  static String heart(DateTime day) => '/heart?date=${isoDay(day)}';
  static String activity(DateTime day) => '/activity?date=${isoDay(day)}';

  static String score(ScoreKind kind, DateTime day) =>
      '/score/${kind.name}?date=${isoDay(day)}';

  /// The date a route carries, as a plain calendar day.
  static String isoDay(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// The day a route was opened for. Today when it carries none, and never
  /// later than today — there is nothing recorded in the future to show.
  static DateTime dayFrom(Uri uri) {
    final today = startOfDay(DateTime.now());
    final parsed = DateTime.tryParse(uri.queryParameters['date'] ?? '');
    if (parsed == null) return today;
    final day = startOfDay(parsed);
    return day.isAfter(today) ? today : day;
  }
}
