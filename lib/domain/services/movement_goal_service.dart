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
        'Rest mode is on, so there’s no goal today.',
      );
    }
    if (overrideSteps != null) {
      return MovementGoal(
        overrideSteps.clamp(1000, 100000),
        'You set this goal for today.',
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
        'Your usual goal. There’s no readiness score to adjust it with today.',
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
          ? 'A bit lower today, since your recovery looks down.'
          : factor > 1
          ? 'You’ve recovered well, so there’s a little extra today.'
          : 'Your usual goal looks right for today.',
    );
  }
}
