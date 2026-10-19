import 'dart:typed_data';

import 'package:ring_companion/data/colmi/colmi_constants.dart';
import 'package:ring_companion/data/colmi/parsers/parse_result.dart';
import 'package:ring_companion/domain/models/samples.dart';

/// Decodes the activity log (`0x43`).
///
/// One packet per populated bucket. The date is transmitted as literal BCD —
/// `0x24 0x08 0x18` means 2024-08-18 — and byte 4 is the quarter-of-day index.
///
/// The index counts quarter-hours but the buckets are hours: every index seen
/// is a multiple of four, one packet per hour, with the header's packet count
/// matching the packets that arrive. So nothing is collapsed on the way in —
/// each row is a full hour's steps, timestamped at the top of the hour.
class ActivityLogParser {
  StreamParseResult<ActivityInterval> parse(Uint8List packet) {
    final marker = packet[1] & 0xff;
    if (marker == 0xff) return const StreamParseResult.noData();
    // 0xF0 is a content-free preamble packet.
    if (marker == 0xf0) return const StreamParseResult.progress([]);

    final year = 2000 + bcdToDecimal(packet[1]);
    final month = bcdToDecimal(packet[2]);
    final day = bcdToDecimal(packet[3]);
    final quarterIndex = packet[4];

    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return const StreamParseResult.progress([]);
    }

    final timestamp = DateTime(
      year,
      month,
      day,
      quarterIndex ~/ 4,
      (quarterIndex % 4) * ColmiLimits.activityIntervalMinutes,
    );

    final calories = packet[7] | (packet[8] << 8);
    final steps = packet[9] | (packet[10] << 8);
    final distance = packet[11] | (packet[12] << 8);

    final currentPacket = packet[5];
    final totalPackets = packet[6];
    final isLast = totalPackets > 0 && currentPacket >= totalPackets - 1;

    final interval = ActivityInterval(
      timestamp: timestamp,
      steps: steps,
      calories: calories,
      distanceMeters: distance,
    );

    return isLast
        ? StreamParseResult.complete([interval])
        : StreamParseResult.progress([interval]);
  }
}

/// Decodes the periodic heart-rate log (`0x15`) for one day.
///
/// Packet 0 announces the total packet count and the interval the log was
/// recorded at. Packet 1 carries a 4-byte sync-from timestamp then 9 values;
/// packets 2..n carry 13 values each. A zero means "no reading in this slot",
/// not a heart rate of zero.
///
/// Sample times are anchored to midnight of the requested day and stepped by
/// the interval. The timestamp in packet 1 is the ring's sync marker rather
/// than the time of the first value, and both reference clients ignore it for
/// placement too.
class HeartRateLogParser {
  /// Values carried by packet 1, after its four timestamp bytes.
  static const _firstPacketValues = 9;

  int _totalPackets = 0;
  int _intervalMinutes = ColmiLimits.heartRateIntervalMinutes;

  void reset() {
    _totalPackets = 0;
    _intervalMinutes = ColmiLimits.heartRateIntervalMinutes;
  }

  StreamParseResult<HeartRateSample> parse(Uint8List packet, DateTime day) {
    final packetNumber = packet[1] & 0xff;

    if (packetNumber == ColmiLimits.emptyLogMarker) {
      reset();
      return const StreamParseResult.noData();
    }
    if (packetNumber == 0) {
      _totalPackets = packet[2] & 0xff;
      _intervalMinutes = _resolveInterval(packet[3] & 0xff, _totalPackets);
      return const StreamParseResult.progress([]);
    }

    // Packet 1 spends bytes 2..5 on a timestamp; later packets start at 2.
    final startIndex = packetNumber == 1 ? 6 : 2;
    var minutesBefore = 0;
    if (packetNumber > 1) {
      minutesBefore = _firstPacketValues * _intervalMinutes;
      minutesBefore +=
          (packetNumber - 2) *
          ColmiLimits.laterLogPacketValues *
          _intervalMinutes;
    }

    final midnight = DateTime(day.year, day.month, day.day);
    final samples = <HeartRateSample>[];
    for (var i = startIndex; i < packet.length - 1; i++) {
      final bpm = packet[i] & 0xff;
      if (bpm == 0) continue;
      // A byte outside the sensor's range is not a slow or a racing heart, it
      // is a slot the ring could not measure: 0xFF padding, or a reading taken
      // while the optics had no skin contact. Dropped rather than stored —
      // these are the values that turn a night's resting heart rate into a
      // number the wearer does not recognise.
      if (bpm < ColmiLimits.minPlausibleBpm ||
          bpm > ColmiLimits.maxPlausibleBpm) {
        continue;
      }
      final minuteOfDay = minutesBefore + (i - startIndex) * _intervalMinutes;
      if (minuteOfDay >= ColmiLimits.minutesPerDay) break;
      samples.add(
        HeartRateSample(
          timestamp: midnight.add(Duration(minutes: minuteOfDay)),
          bpm: bpm,
        ),
      );
    }

    final isLast = _totalPackets > 0 && packetNumber >= _totalPackets - 1;
    if (isLast) reset();
    return isLast
        ? StreamParseResult.complete(samples)
        : StreamParseResult.progress(samples);
  }

  /// The interval the log was recorded at, in minutes.
  ///
  /// The app lets the wearer log every 5, 10, 15, 30 or 60 minutes, and this
  /// used to assume 5 regardless. At any other setting every sample landed at
  /// a fraction of its real time of day, so a whole day of readings piled up
  /// in the small hours — inside the window resting heart rate is read from,
  /// which then answered with the wearer's afternoon.
  ///
  /// The header byte is trusted only when it names a real interval *and* the
  /// announced packet count could actually carry a day of it. Neither
  /// reference client reads this byte at all, so a firmware that puts
  /// something else there falls back to the old assumption rather than having
  /// samples scattered on the strength of a guess.
  static int _resolveInterval(int rangeByte, int totalPackets) {
    if (!ColmiLimits.logIntervalMinutes.contains(rangeByte)) {
      return ColmiLimits.heartRateIntervalMinutes;
    }

    // Slots the announced packets can hold: 9 in packet 1, 13 in each later
    // one. Packet 0 is the header and carries no values.
    final capacity = totalPackets > 1
        ? _firstPacketValues +
              (totalPackets - 2) * ColmiLimits.laterLogPacketValues
        : 0;
    if (capacity <= 0) return rangeByte;

    // A day at this interval has to fit, and has to need more than one fewer
    // packet would have held — otherwise the ring sized the response for a
    // different interval than the one it named.
    final needed = ColmiLimits.minutesPerDay ~/ rangeByte;
    final fits =
        needed <= capacity &&
        needed > capacity - ColmiLimits.laterLogPacketValues;
    return fits ? rangeByte : ColmiLimits.heartRateIntervalMinutes;
  }
}

/// Shared decoder for the stress (`0x37`) and HRV (`0x39`) logs, which use an
/// identical layout: 30-minute values, 12 in packet 1 and 13 in packets 2..4.
class HalfHourLogParser {
  StreamParseResult<({DateTime timestamp, int value})> parse(
    Uint8List packet,
    DateTime day,
  ) {
    final packetNumber = packet[1] & 0xff;

    if (packetNumber == ColmiLimits.emptyLogMarker) {
      return const StreamParseResult.noData();
    }
    if (packetNumber == 0) {
      return const StreamParseResult.progress([]);
    }

    final startIndex = packetNumber == 1 ? 3 : 2;
    var minutesBefore = 0;
    if (packetNumber > 1) {
      minutesBefore =
          ColmiLimits.firstLogPacketValues *
          ColmiLimits.halfHourIntervalMinutes;
      minutesBefore +=
          (packetNumber - 2) *
          ColmiLimits.laterLogPacketValues *
          ColmiLimits.halfHourIntervalMinutes;
    }

    final midnight = DateTime(day.year, day.month, day.day);
    final samples = <({DateTime timestamp, int value})>[];
    for (var i = startIndex; i < packet.length - 1; i++) {
      final value = packet[i] & 0xff;
      if (value == 0) continue;
      final minuteOfDay =
          minutesBefore +
          (i - startIndex) * ColmiLimits.halfHourIntervalMinutes;
      if (minuteOfDay >= 1440) break;
      samples.add((
        timestamp: midnight.add(Duration(minutes: minuteOfDay)),
        value: value,
      ));
    }

    // Both logs terminate at packet 4.
    final isLast = packetNumber >= 4;
    return isLast
        ? StreamParseResult.complete(samples)
        : StreamParseResult.progress(samples);
  }
}
