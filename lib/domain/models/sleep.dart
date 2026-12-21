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

/// One night, with ring staging and optional manual time corrections.
class SleepSession {
  const SleepSession({
    required this.start,
    required this.end,
    required this.segments,
    this.originalStart,
    this.originalEnd,
    this.originalSegments,
    this.napConfirmed = false,
    this.utcOffset,
  });

  final DateTime? originalStart;
  final DateTime? originalEnd;
  final List<SleepSegment>? originalSegments;
  final bool napConfirmed;

  /// The UTC offset where the wearer slept, or null when only the phone's own
  /// time zone is known. A night abroad keeps its local clock times after the
  /// trip, so it stays on the right day and its bedtime stays a bedtime.
  final Duration? utcOffset;
  DateTime get recordStart => originalStart ?? start;
  DateTime get recordEnd => originalEnd ?? end;
  List<SleepSegment> get recordSegments => originalSegments ?? segments;
  final DateTime start;
  final DateTime end;
  final List<SleepSegment> segments;

  /// The calendar day a night belongs to: the morning you woke up.
  DateTime get night {
    final woke = wakeTime;
    return DateTime(woke.year, woke.month, woke.day);
  }

  /// [start] and [end] as a clock on the wall showed them.
  DateTime get bedtime => clockTime(start);
  DateTime get wakeTime => clockTime(end);

  /// What the clock read, where the wearer slept, at [moment]. For showing and
  /// comparing times of day; it is not itself a moment.
  DateTime clockTime(DateTime moment) {
    final offset = utcOffset;
    if (offset == null || offset == moment.timeZoneOffset) return moment;
    final clock = moment.toUtc().add(offset);
    return DateTime(
      clock.year,
      clock.month,
      clock.day,
      clock.hour,
      clock.minute,
      clock.second,
      clock.millisecond,
    );
  }

  /// The moment at which [clockTime] read [clock].
  DateTime momentOf(DateTime clock) {
    final offset = utcOffset;
    if (offset == null || offset == clock.timeZoneOffset) return clock;
    return DateTime.utc(
      clock.year,
      clock.month,
      clock.day,
      clock.hour,
      clock.minute,
      clock.second,
      clock.millisecond,
    ).subtract(offset).toLocal();
  }

  Duration get timeInBed => end.difference(start);

  int get inBedMinutes => timeInBed.inMinutes;

  int minutesIn(SleepStage stage) => segments
      .where((segment) => segment.stage == stage)
      .fold(0, (sum, segment) => sum + segment.minutes);

  int get stagedAsleepMinutes => segments
      .where((segment) => segment.stage.isAsleep)
      .fold(0, (sum, segment) => sum + segment.minutes);

  /// User-added time counts toward sleep without inventing a ring stage.
  /// Unknown gaps within the original recording remain excluded.
  int get manualSleepMinutes {
    var minutes = 0;
    if (start.isBefore(recordStart)) {
      final until = end.isBefore(recordStart) ? end : recordStart;
      minutes += until.difference(start).inMinutes;
    }
    if (end.isAfter(recordEnd)) {
      final from = start.isAfter(recordEnd) ? start : recordEnd;
      minutes += end.difference(from).inMinutes;
    }
    return minutes;
  }

  int get asleepMinutes => stagedAsleepMinutes + manualSleepMinutes;

  /// When sleep happened: the staged spans plus any time added by hand.
  Iterable<({DateTime start, DateTime end})> get _asleepSpans => [
    for (final segment in segments)
      if (segment.stage.isAsleep) (start: segment.start, end: segment.end),
    if (start.isBefore(recordStart))
      (start: start, end: end.isBefore(recordStart) ? end : recordStart),
    if (end.isAfter(recordEnd))
      (start: start.isAfter(recordEnd) ? start : recordEnd, end: end),
  ];

  /// Minutes asleep across [sessions], so overlapping naps never add twice.
  static int unionMinutes(Iterable<SleepSession> sessions) {
    final spans = sessions.expand((s) => s._asleepSpans).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    DateTime? start, end;
    var total = 0;
    for (final span in spans) {
      if (end == null || span.start.isAfter(end)) {
        if (end != null) total += end.difference(start!).inMinutes;
        start = span.start;
        end = span.end;
      } else if (span.end.isAfter(end)) {
        end = span.end;
      }
    }
    if (end != null) total += end.difference(start!).inMinutes;
    return total;
  }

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
      } else if (seenSleep &&
          segment.stage == SleepStage.awake &&
          segment.minutes > 0) {
        episodes++;
      }
    }
    return episodes;
  }

  double get knownFraction => inBedMinutes <= 0
      ? 0
      : ((stagedAsleepMinutes + awakeMinutes) / inBedMinutes).clamp(0, 1);

  /// Stage-based conclusions still require 90% ring-classified coverage.
  bool get hasUsableStages => knownFraction >= .9;

  /// Explicitly corrected sleep can support duration without invented stages.
  double get durationKnownFraction => inBedMinutes <= 0
      ? 0
      : ((stagedAsleepMinutes + awakeMinutes + manualSleepMinutes) /
                inBedMinutes)
            .clamp(0, 1);

  bool isAsleepAt(DateTime time) {
    if (time.isBefore(start) || !time.isBefore(end)) return false;
    if (time.isBefore(recordStart) || !time.isBefore(recordEnd)) return true;
    return segments.any(
      (s) =>
          s.stage.isAsleep && !time.isBefore(s.start) && time.isBefore(s.end),
    );
  }

  bool get isUsable =>
      inBedMinutes > 0 &&
      inBedMinutes <= 1440 &&
      durationKnownFraction >= .9 &&
      segments.every((s) => !s.start.isBefore(start) && !s.end.isAfter(end));

  SleepSession withBounds(DateTime from, DateTime to, {bool? confirmedNap}) {
    if (to.difference(from) < const Duration(minutes: 1) ||
        to.difference(from) > const Duration(hours: 24)) {
      throw ArgumentError('Sleep must last between one minute and 24 hours.');
    }
    final clipped = <SleepSegment>[];
    var cursor = from;
    for (final segment in [
      ...recordSegments,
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
    final corrected = from != recordStart || to != recordEnd;
    return SleepSession(
      start: from,
      end: to,
      segments: clipped,
      originalStart: corrected ? recordStart : null,
      originalEnd: corrected ? recordEnd : null,
      originalSegments: corrected ? recordSegments : null,
      napConfirmed: confirmedNap ?? napConfirmed,
      utcOffset: utcOffset,
    );
  }

  double stageShare(SleepStage stage) {
    if (stagedAsleepMinutes <= 0) return 0;
    return minutesIn(stage) / stagedAsleepMinutes;
  }
}
