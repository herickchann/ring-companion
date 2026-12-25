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
  static const guidance = '/guidance';
  static const vitals = '/vitals';
  static const ring = '/ring';
  static const settings = '/settings';
  static const profile = '/settings/profile';
  static const appearance = '/settings/appearance';
  static const reminders = '/settings/reminders';
  static const healthStore = '/settings/health';
  static const data = '/settings/data';
  static const spotCheck = '/spot-check';
  static const firmware = '/firmware';
  static const battery = '/battery';
  static const pairing = '/pairing';
  static const workout = '/workout';
  static const training = '/training';
  static const schedule = '/schedule';
  static const sleepDebt = '/sleep-debt';
  static const habits = '/habits';
  static const experiments = '/experiments';
  static const diagnostics = '/diagnostics';
  static const gestures = '/gestures';

  static String habitTab(String tab) =>
      Uri(path: habits, queryParameters: {'tab': tab}).toString();

  /// The last week of overnight signals. Not a day page: it reads seven
  /// nights at once, so it carries no date.
  static const body = '/body';

  static String sleep(DateTime night) => '/sleep?date=${isoDay(night)}';
  static String heart(DateTime day, {String? signal}) => Uri(
    path: '/heart',
    queryParameters: {'date': isoDay(day), 'signal': ?signal},
  ).toString();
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
