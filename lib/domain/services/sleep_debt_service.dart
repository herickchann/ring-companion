import 'dart:math' as math;

import 'package:ring_companion/domain/models/sleep_history.dart';

/// How much sleep is owed. The cut-offs are the app's own: high means more
/// than a typical full night, not a clinical category.
enum SleepDebtLevel {
  none('None'),
  low('Low'),
  moderate('Moderate'),
  high('High');

  const SleepDebtLevel(this.label);
  final String label;

  static const moderateFrom = 180;
  static const highAbove = 480;

  static SleepDebtLevel forMinutes(int minutes) => switch (minutes) {
    <= 0 => none,
    < moderateFrom => low,
    <= highAbove => moderate,
    _ => high,
  };
}

/// One day's effect on the balance. Null when the night was not recorded.
typedef SleepDebtDay = ({DateTime date, int? minutesAgainstGoal});

class SleepDebt {
  const SleepDebt({
    required this.minutes,
    required this.goalMinutes,
    this.days = const [],
  });

  final int minutes;
  final int goalMinutes;

  /// Oldest first.
  final List<SleepDebtDay> days;

  int get recordedDays =>
      days.where((day) => day.minutesAgainstGoal != null).length;

  /// Two nights cannot describe a fortnight.
  bool get isReady => recordedDays >= SleepDebtService.minimumDays;

  SleepDebtLevel get level => SleepDebtLevel.forMinutes(minutes);

  /// Nights to clear the balance when each one runs [extraMinutes] past the
  /// goal. Assumes extra sleep repays debt minute for minute.
  int nightsToClear(int extraMinutes) => (minutes / extraMinutes).ceil();
}

/// A running balance against the chosen sleep goal over the last 14 days.
///
/// Short nights add to it and longer ones pay it back, down to zero: sleep
/// cannot be banked. Missing nights change nothing, because an unknown night
/// is neither short nor long.
class SleepDebtService {
  const SleepDebtService();

  static const windowDays = 14;
  static const minimumDays = 5;

  SleepDebt measure(
    Iterable<SleepDay> days, {
    required DateTime endingOn,
    required int goalMinutes,
  }) {
    final slept = {for (final day in days) day.date: day.totalMinutes};
    var balance = 0;
    final ledger = <SleepDebtDay>[];
    for (var offset = windowDays - 1; offset >= 0; offset--) {
      final date = DateTime(
        endingOn.year,
        endingOn.month,
        endingOn.day - offset,
      );
      final minutes = slept[date];
      final change = minutes == null ? null : minutes - goalMinutes;
      if (change != null) balance = math.max(0, balance - change);
      ledger.add((date: date, minutesAgainstGoal: change));
    }
    return SleepDebt(minutes: balance, goalMinutes: goalMinutes, days: ledger);
  }
}
