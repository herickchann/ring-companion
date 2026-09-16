import 'package:colmi_portal/data/colmi/colmi_constants.dart';

enum SleepStage {
  deep,
  light,
  rem,
  awake;

  static SleepStage? fromProtocol(int code) => switch (code) {
        ColmiSleepStageCode.light => SleepStage.light,
        ColmiSleepStageCode.deep => SleepStage.deep,
        ColmiSleepStageCode.rem => SleepStage.rem,
        ColmiSleepStageCode.awake => SleepStage.awake,
        _ => null,
      };

  String get label => switch (this) {
        SleepStage.deep => 'Deep',
        SleepStage.light => 'Light',
        SleepStage.rem => 'REM',
        SleepStage.awake => 'Awake',
      };

  /// Row order in a hypnogram, awake at the top down to deep at the bottom.
  int get depthIndex => switch (this) {
        SleepStage.awake => 0,
        SleepStage.rem => 1,
        SleepStage.light => 2,
        SleepStage.deep => 3,
      };

  bool get isAsleep => this != SleepStage.awake;
}

class SleepSegment {
  const SleepSegment({
    required this.start,
    required this.stage,
    required this.minutes,
  });

  final DateTime start;
  final SleepStage stage;
  final int minutes;

  DateTime get end => start.add(Duration(minutes: minutes));
}

/// One night, as reported by the ring's own staging.
class SleepSession {
  const SleepSession({
    required this.start,
    required this.end,
    required this.segments,
  });

  final DateTime start;
  final DateTime end;
  final List<SleepSegment> segments;

  /// The calendar day a night belongs to: the morning you woke up.
  DateTime get night => DateTime(end.year, end.month, end.day);

  Duration get timeInBed => end.difference(start);

  int get inBedMinutes => timeInBed.inMinutes;

  int minutesIn(SleepStage stage) => segments
      .where((segment) => segment.stage == stage)
      .fold(0, (sum, segment) => sum + segment.minutes);

  int get asleepMinutes => segments
      .where((segment) => segment.stage.isAsleep)
      .fold(0, (sum, segment) => sum + segment.minutes);

  int get awakeMinutes => minutesIn(SleepStage.awake);

  /// Share of time in bed actually spent asleep.
  double get efficiency {
    if (inBedMinutes <= 0) return 0;
    return (asleepMinutes / inBedMinutes).clamp(0.0, 1.0);
  }

  /// Minutes awake before the first sleep stage of the night.
  int get latencyMinutes {
    var latency = 0;
    for (final segment in segments) {
      if (segment.stage.isAsleep) break;
      latency += segment.minutes;
    }
    return latency;
  }

  /// Distinct wake episodes after sleep onset — the restfulness signal.
  int get wakeEpisodes {
    var episodes = 0;
    var seenSleep = false;
    for (final segment in segments) {
      if (segment.stage.isAsleep) {
        seenSleep = true;
      } else if (seenSleep && segment.minutes > 0) {
        episodes++;
      }
    }
    return episodes;
  }

  double stageShare(SleepStage stage) {
    if (asleepMinutes <= 0) return 0;
    return minutesIn(stage) / asleepMinutes;
  }
}
