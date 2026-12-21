import 'dart:typed_data';

import 'package:ring_companion/data/colmi/colmi_constants.dart';
import 'package:ring_companion/data/colmi/parsers/parse_result.dart';
import 'package:ring_companion/data/colmi/ring_clock.dart';
import 'package:ring_companion/domain/models/ring_alarm.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/sleep.dart';

DateTime _midnightDaysAgo(int daysAgo, DateTime now) {
  return DateTime(now.year, now.month, now.day - daysAgo);
}

/// Decodes `BIG_DATA_TYPE_SLEEP` (`0xBC` / `0x27`).
///
/// One response carries several nights. Per night:
/// `[daysAgo][dayBytes][start:u16][end:u16]` then `(stage, minutes)` pairs.
/// Start and end are minutes after midnight; when start > end the session
/// began before midnight, so it belongs to the previous evening.
class SleepParser {
  StreamParseResult<SleepSession> parse(
    Uint8List frame, {
    DateTime? now,
    RingClock ringClock = const RingClock(),
  }) {
    if (frame.length < ColmiLimits.v2HeaderLength) {
      return const StreamParseResult.noData();
    }
    final clock = now ?? DateTime.now();
    final declaredLength = frame[2] | (frame[3] << 8);
    if (declaredLength < 2 || frame.length <= 7) {
      return const StreamParseResult.noData();
    }

    final dayCount = frame[6];
    var index = 7;
    final sessions = <SleepSession>[];

    for (var day = 0; day < dayCount; day++) {
      if (index + 6 > frame.length) break;

      final daysAgo = frame[index++];
      final dayBytes = frame[index++];
      final startMinutes = frame[index] | (frame[index + 1] << 8);
      index += 2;
      final endMinutes = frame[index] | (frame[index + 1] << 8);
      index += 2;

      final midnight = _midnightDaysAgo(daysAgo, clock);
      // A start later than the end means the night began before midnight.
      final startOffset = startMinutes > endMinutes
          ? startMinutes - ColmiLimits.minutesPerDay
          : startMinutes;
      final start = ringClock.resolve(midnight, startOffset, now: clock);
      final end = start.add(Duration(minutes: endMinutes - startOffset));

      final segments = <SleepSegment>[];
      var cursor = start;
      // The first 4 payload bytes were the start/end pair; the rest are pairs.
      for (var offset = 4; offset < dayBytes; offset += 2) {
        if (index + 1 >= frame.length) break;
        final stage = SleepStage.fromProtocol(frame[index]);
        final minutes = frame[index + 1];
        index += 2;
        // Zero-length stages are padding, not real segments.
        if (minutes <= 0) continue;
        segments.add(
          SleepSegment(
            start: cursor,
            stage: stage ?? SleepStage.unknown,
            minutes: minutes,
          ),
        );
        cursor = cursor.add(Duration(minutes: minutes));
      }

      if (segments.isNotEmpty) {
        sessions.add(
          SleepSession(
            start: start,
            end: end,
            segments: segments,
          ).withBounds(start, end),
        );
      }
    }

    return sessions.isEmpty
        ? const StreamParseResult.noData()
        : StreamParseResult.complete(sessions);
  }
}

/// Decodes `BIG_DATA_TYPE_SPO2` (`0xBC` / `0x2A`).
///
/// Per day: a `daysAgo` byte followed by 24 hourly `(min, max)` pairs. Both
/// bounds are kept — the spread is the interesting part overnight.
class SpO2HistoryParser {
  StreamParseResult<SpO2Sample> parse(
    Uint8List frame, {
    DateTime? now,
    RingClock ringClock = const RingClock(),
  }) {
    if (frame.length < ColmiLimits.v2HeaderLength) {
      return const StreamParseResult.noData();
    }
    final clock = now ?? DateTime.now();
    final length = frame[2] | (frame[3] << 8);
    if (length <= 0) return const StreamParseResult.noData();

    var index = ColmiLimits.v2HeaderLength;
    final samples = <SpO2Sample>[];
    var daysAgo = -1;

    while (daysAgo != 0 && index - ColmiLimits.v2HeaderLength < length) {
      if (index >= frame.length) break;
      daysAgo = frame[index++];
      final midnight = _midnightDaysAgo(daysAgo, clock);

      for (var hour = 0; hour <= 23; hour++) {
        if (index + 1 >= frame.length) break;
        final min = frame[index++];
        final max = frame[index++];
        // A saturation is a percentage. Anything above 100 is a misread byte,
        // not a reading, and must not reach the record as one.
        if (min > 0 && max > 0 && min <= 100 && max <= 100 && min <= max) {
          samples.add(
            SpO2Sample(
              timestamp: ringClock.resolve(midnight, hour * 60, now: clock),
              min: min,
              max: max,
            ),
          );
        }
        if (index - ColmiLimits.v2HeaderLength >= length) break;
      }
    }

    return samples.isEmpty
        ? const StreamParseResult.noData()
        : StreamParseResult.complete(samples);
  }
}

/// Decodes `BIG_DATA_TYPE_TEMPERATURE` (`0xBC` / `0x25`).
///
/// One byte per half-hour, decoded as `(raw / 10) + 20` °C. There is an
/// undocumented byte after `daysAgo` — observed constant `0x1E` — that must be
/// skipped. Short frames are not parseable; bail rather than guess.
class TemperatureParser {
  static const _minimumFrameLength = 50;

  StreamParseResult<TemperatureSample> parse(
    Uint8List frame, {
    DateTime? now,
    RingClock ringClock = const RingClock(),
  }) {
    if (frame.length < ColmiLimits.v2HeaderLength) {
      return const StreamParseResult.noData();
    }
    final clock = now ?? DateTime.now();
    final length = frame[2] | (frame[3] << 8);
    if (length < _minimumFrameLength) {
      return const StreamParseResult.noData();
    }

    var index = ColmiLimits.v2HeaderLength;
    final samples = <TemperatureSample>[];
    var daysAgo = -1;

    while (daysAgo != 0 && index - ColmiLimits.v2HeaderLength < length) {
      if (index + 1 >= frame.length) break;
      daysAgo = frame[index++];
      index++; // undocumented, always observed as 0x1E
      final midnight = _midnightDaysAgo(daysAgo, clock);

      for (var hour = 0; hour <= 23; hour++) {
        if (index + 1 >= frame.length) break;
        final onHour = frame[index++] & 0xff;
        final halfPast = frame[index++] & 0xff;

        if (onHour > 0) {
          samples.add(
            TemperatureSample(
              timestamp: ringClock.resolve(midnight, hour * 60, now: clock),
              celsius: (onHour / 10) + 20,
            ),
          );
        }
        if (halfPast > 0) {
          samples.add(
            TemperatureSample(
              timestamp: ringClock.resolve(
                midnight,
                hour * 60 + 30,
                now: clock,
              ),
              celsius: (halfPast / 10) + 20,
            ),
          );
        }
        if (index - ColmiLimits.v2HeaderLength >= length) break;
      }
    }

    return samples.isEmpty
        ? const StreamParseResult.noData()
        : StreamParseResult.complete(samples);
  }
}

/// Decodes `BIG_DATA_TYPE_ALARM` (`0xBC` / `0x2C`).
class AlarmParser {
  StreamParseResult<RingAlarm> parse(Uint8List frame) {
    if (frame.length < ColmiLimits.v2HeaderLength + 2) {
      return const StreamParseResult.noData();
    }
    final length = frame[2] | (frame[3] << 8);
    var index = ColmiLimits.v2HeaderLength;
    if (length < 2 || index >= frame.length) {
      return const StreamParseResult.noData();
    }

    // Byte 0 echoes the operation; byte 1 is the alarm count.
    index++;
    final count = frame[index++];
    final alarms = <RingAlarm>[];

    for (var i = 0; i < count; i++) {
      if (index + 2 >= frame.length) break;
      final mask = frame[index++];
      final hour = frame[index++];
      final minute = frame[index++];
      if (hour > 23 || minute > 59) continue;
      alarms.add(
        RingAlarm(
          hour: hour,
          minute: minute,
          enabled: (mask & ColmiAlarmOp.flagEnabled) != 0,
          weekdayMask: mask & 0x7f,
        ),
      );
    }

    return StreamParseResult.complete(alarms);
  }
}
