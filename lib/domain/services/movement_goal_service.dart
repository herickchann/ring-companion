import 'package:ring_companion/domain/models/scores.dart';

class MovementGoal {
  const MovementGoal(this.steps, this.reason);
  final int? steps;
  final String reason;
}

class MovementGoalService {
  const MovementGoalService();
  MovementGoal suggest({
    required int chosenGoal,
    required DateTime now,
    DailyScore? readiness,
    bool restMode = false,
    int? overrideSteps,
  }) {
    if (restMode) {
      return const MovementGoal(
        null,
        'Rest mode is on. Tracking continues without a movement target.',
      );
    }
    if (overrideSteps != null) {
      return MovementGoal(
        overrideSteps.clamp(1000, 100000),
        'Your chosen override. You can return to automatic suggestions at any time.',
      );
    }
    final current =
        readiness != null &&
        readiness.isReady &&
        readiness.algorithm != 'legacy-v1' &&
        readiness.date.year == now.year &&
        readiness.date.month == now.month &&
        readiness.date.day == now.day;
    if (!current) {
      return MovementGoal(
        chosenGoal,
        'Your chosen goal; current readiness is unavailable.',
      );
    }
    final factor = readiness.value < 70
        ? .8
        : readiness.value >= 85
        ? 1.1
        : 1.0;
    return MovementGoal(
      ((chosenGoal * factor / 100).round() * 100).clamp(1000, 100000),
      factor < 1
          ? 'A gentler suggestion based on today’s available recovery signals.'
          : factor > 1
          ? 'A small increase based on today’s available recovery signals. Keep it comfortable.'
          : 'Your usual goal fits today’s available signals.',
    );
  }
}
