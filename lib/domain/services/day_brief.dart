import 'dart:math' as math;

import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:intl/intl.dart';

/// What each of the three pillars means, in words.
///
/// The figure is already set large above every one of these, so saying it
/// again would only repeat it. What a number cannot say by itself is whether
/// it is good for you, and that is all these answer: against the personal
/// baseline where one exists, and the goal where it does not.
///
/// Each pillar has a caption for its Today card and a sentence for the head
/// of its own page. The sentence always opens with the caption, so the page
/// reads as the card continued.
class DayBrief {
  DayBrief._();

  static final _count = NumberFormat.decimalPattern();

  /// How far a night has to stray from the usual one before it is called
  /// longer or shorter. Anything inside this is ordinary night-to-night noise.
  static const _sleepMarginMinutes = 30;

  /// A brisk walk, which is what "a 15-minute walk" means to most people.
  static const _stepsPerMinute = 100;

  /// The longest walk worth suggesting. Past an hour it stops being a nudge.
  static const _longestSuggestedWalk = 60;

  // ------------------------------------------------------------------ sleep

  static String sleepCaption(
    SleepSession? session, {
    required int goalMinutes,
    MetricBaseline? baseline,
  }) {
    if (session == null || session.asleepMinutes <= 0) {
      return 'Wear your ring overnight';
    }
    final asleep = session.asleepMinutes;
    if (baseline != null && baseline.isUsable) {
      final difference = asleep - baseline.typical;
      if (difference >= _sleepMarginMinutes) return 'Longer than your usual';
      if (difference <= -_sleepMarginMinutes) return 'Shorter than your usual';
      return 'About your usual';
    }
    final goal = _hours(goalMinutes);
    if (asleep >= goalMinutes) return 'Past your $goal goal';
    if (asleep >= goalMinutes - _sleepMarginMinutes) {
      return 'Close to your $goal goal';
    }
    return 'Short of your $goal goal';
  }

  static String sleepSentence(
    SleepSession? session, {
    required int goalMinutes,
    MetricBaseline? baseline,
  }) {
    if (session == null || session.asleepMinutes <= 0) {
      return 'No sleep recorded for this night. Wear the ring to bed and '
          'sync in the morning.';
    }
    final length = sleepCaption(
      session,
      goalMinutes: goalMinutes,
      baseline: baseline,
    );
    final rest = switch (session.wakeEpisodes) {
      0 => 'and unbroken',
      1 => 'with one wake-up',
      final count => 'with $count wake-ups',
    };
    return '$length, $rest.';
  }

  // ------------------------------------------------------------------ heart

  static String heartCaption(
    int? resting, {
    MetricBaseline? baseline,
    int nightSamples = 0,
  }) {
    if (resting == null) {
      return nightSamples > 0
          ? 'Signal too unsteady overnight'
          : 'Wear your ring overnight';
    }
    return switch (_heartBand(resting, baseline)) {
      _HeartBand.lower => 'Lower than your usual',
      _HeartBand.usual => 'Right around your usual',
      _HeartBand.higher => 'Higher than your usual',
      _HeartBand.muchHigher => 'Well above your usual',
      null => 'Measured overnight',
    };
  }

  static String heartSentence(
    int? resting, {
    MetricBaseline? baseline,
    int nightSamples = 0,
  }) {
    if (resting == null) {
      // Two different nulls. The ring left on the nightstand needs one
      // sentence; the ring worn loose enough that the sensor kept losing the
      // pulse needs another, because showing a figure built from readings that
      // disagreed with each other is how a resting heart rate reaches 150.
      return nightSamples > 0
          ? 'Your ring logged $nightSamples readings overnight, but too few '
                'met the coverage, provenance or quality requirements. Check '
                'fit, sensor settings and sync status; the cause is unknown.'
          : 'Resting heart rate comes from the ring’s overnight readings. '
                'Wear it to bed to see yours.';
    }
    return switch (_heartBand(resting, baseline)) {
      _HeartBand.lower =>
        'Lower than your usual. Read this alongside your other signals and how you feel.',
      _HeartBand.usual => 'Right around your usual.',
      _HeartBand.higher =>
        'Higher than your usual. Stress, alcohol or a '
            'late meal can all push it up.',
      _HeartBand.muchHigher =>
        'Well above your usual. Strain, short sleep '
            'or an oncoming illness can all raise it, so an easier day may '
            'help.',
      null =>
        'Measured overnight. After a few more nights it will be '
            'compared against your usual.',
    };
  }

  static _HeartBand? _heartBand(int resting, MetricBaseline? baseline) {
    if (baseline == null || !baseline.isUsable) return null;
    final z = baseline.zScore(resting.toDouble());
    if (z <= -0.75) return _HeartBand.lower;
    if (z < 0.75) return _HeartBand.usual;
    if (z < 1.75) return _HeartBand.higher;
    return _HeartBand.muchHigher;
  }

  // --------------------------------------------------------------- activity

  static String activityCaption(
    int steps, {
    required int goal,
    required bool isToday,
  }) {
    if (steps >= goal) return 'Goal met';
    if (steps <= 0) {
      return isToday ? 'No steps recorded yet' : 'No steps recorded';
    }
    final remaining = goal - steps;
    if (!isToday) return '${_count.format(remaining)} short of your goal';
    final minutes = _walkMinutes(remaining);
    if (minutes <= _longestSuggestedWalk) {
      return 'A $minutes-minute walk closes your goal';
    }
    return '${_count.format(remaining)} steps to your goal';
  }

  static String activitySentence(
    int steps, {
    required int goal,
    required bool isToday,
  }) {
    final target = '${_count.format(goal)}-step goal';
    if (steps >= goal) {
      final spare = steps - goal;
      return spare < 100
          ? 'You met your $target.'
          : 'You met your $target, with ${_count.format(spare)} to spare.';
    }
    if (steps <= 0) {
      return isToday
          ? 'No steps recorded yet today.'
          : 'No steps were recorded on this day.';
    }
    final remaining = goal - steps;
    if (!isToday) {
      return 'Finished ${_count.format(remaining)} steps short of your '
          '$target.';
    }
    final minutes = _walkMinutes(remaining);
    if (minutes <= _longestSuggestedWalk) {
      return 'About a $minutes-minute walk closes your $target.';
    }
    return '${_count.format(remaining)} steps to go on your $target.';
  }

  /// Minutes of brisk walking to cover [steps], rounded up to five: nobody
  /// plans a 13-minute walk.
  static int _walkMinutes(int steps) {
    final minutes = (steps / _stepsPerMinute).ceil();
    return math.max(5, ((minutes + 4) ~/ 5) * 5);
  }

  /// `8h`, or `7h 30m` for a goal that is not a whole number of hours.
  static String _hours(int minutes) {
    final hours = minutes ~/ 60;
    final remainder = minutes % 60;
    return remainder == 0 ? '${hours}h' : '${hours}h ${remainder}m';
  }
}

enum _HeartBand { lower, usual, higher, muchHigher }
