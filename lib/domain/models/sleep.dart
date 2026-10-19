import 'package:ring_companion/data/colmi/colmi_constants.dart';

enum SleepStage {
  deep,
  light,
  rem,
  awake,
  unknown;

  static SleepStage? fromProtocol(int code) => switch (code) {
    ColmiSleepStageCode.light => SleepStage.light,
    ColmiSleepStageCode.deep => SleepStage.deep,
    ColmiSleepStageCode.rem => SleepStage.rem,
    ColmiSleepStageCode.awake => SleepStage.awake,
    _ => SleepStage.unknown,
  };

  String get label => switch (this) {
    SleepStage.deep => 'Deep',
    SleepStage.light => 'Light',
    SleepStage.rem => 'REM',
    SleepStage.awake => 'Awake',
    SleepStage.unknown => 'Unknown',
  };

  /// Row order in a hypnogram, awake at the top down to deep at the bottom.
  int get depthIndex => switch (this) {
    SleepStage.awake => 0,
    SleepStage.rem => 1,
    SleepStage.light => 2,
    SleepStage.deep => 3,
    SleepStage.unknown => 0,
  };

  bool get isAsleep => this != SleepStage.awake && this != SleepStage.unknown;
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
    this.originalStart,
    this.napConfirmed = false,
  });

  final DateTime? originalStart;
  final bool napConfirmed;
  DateTime get recordStart => originalStart ?? start;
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
  int? get latencyMinutes {
    if (segments.isEmpty || segments.first.stage != SleepStage.awake) {
      return null;
    }
    var latency = 0;
    for (final segment in segments) {
      if (segment.stage == SleepStage.unknown) return null;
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

  double get knownFraction => inBedMinutes <= 0
      ? 0
      : ((asleepMinutes + awakeMinutes) / inBedMinutes).clamp(0, 1);
  bool get isUsable =>
      inBedMinutes > 0 &&
      inBedMinutes <= 1440 &&
      knownFraction >= .9 &&
      segments.every((s) => !s.start.isBefore(start) && !s.end.isAfter(end));

  SleepSession withBounds(DateTime from, DateTime to, {bool? confirmedNap}) {
    if (!to.isAfter(from) || to.difference(from) > const Duration(hours: 24)) {
      throw ArgumentError('Sleep must last between one minute and 24 hours.');
    }
    final clipped = <SleepSegment>[];
    var cursor = from;
    for (final segment in [
      ...segments,
    ]..sort((a, b) => a.start.compareTo(b.start))) {
      if (!segment.end.isAfter(from) || !segment.start.isBefore(to)) continue;
      final a = segment.start.isBefore(cursor) ? cursor : segment.start;
      final b = segment.end.isAfter(to) ? to : segment.end;
      if (a.isAfter(cursor)) {
        clipped.add(
          SleepSegment(
            start: cursor,
            stage: SleepStage.unknown,
            minutes: a.difference(cursor).inMinutes,
          ),
        );
      }
      if (b.isAfter(a)) {
        clipped.add(
          SleepSegment(
            start: a,
            stage: segment.stage,
            minutes: b.difference(a).inMinutes,
          ),
        );
        cursor = b;
      }
    }
    if (cursor.isBefore(to)) {
      clipped.add(
        SleepSegment(
          start: cursor,
          stage: SleepStage.unknown,
          minutes: to.difference(cursor).inMinutes,
        ),
      );
    }
    return SleepSession(
      start: from,
      end: to,
      segments: clipped,
      originalStart: from == start && to == end ? originalStart : recordStart,
      napConfirmed: confirmedNap ?? napConfirmed,
    );
  }

  double stageShare(SleepStage stage) {
    if (asleepMinutes <= 0) return 0;
    return minutesIn(stage) / asleepMinutes;
  }
}
