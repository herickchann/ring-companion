import 'dart:typed_data';

import 'package:colmi_portal/data/colmi/colmi_constants.dart';
import 'package:colmi_portal/data/colmi/parsers/parse_result.dart';
import 'package:colmi_portal/domain/models/samples.dart';

/// Decodes the 15-minute activity log (`0x43`).
///
/// One packet per populated bucket. The date is transmitted as literal BCD —
/// `0x24 0x08 0x18` means 2024-08-18 — and byte 4 is the quarter-of-day index,
/// so 15-minute resolution is preserved rather than collapsed to the hour.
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

/// Decodes the 5-minute heart-rate log (`0x15`) for one day.
///
/// Packet 0 announces the total packet count. Packet 1 carries a 4-byte
/// sync-from timestamp then 9 values; packets 2..n carry 13 values each. A
/// zero means "no reading in this slot", not a heart rate of zero.
class HeartRateLogParser {
  int _totalPackets = 0;

  void reset() => _totalPackets = 0;

  StreamParseResult<HeartRateSample> parse(Uint8List packet, DateTime day) {
    final packetNumber = packet[1] & 0xff;

    if (packetNumber == ColmiLimits.emptyLogMarker) {
      reset();
      return const StreamParseResult.noData();
    }
    if (packetNumber == 0) {
      _totalPackets = packet[2] & 0xff;
      return const StreamParseResult.progress([]);
    }

    // Packet 1 spends bytes 2..5 on a timestamp; later packets start at 2.
    final startIndex = packetNumber == 1 ? 6 : 2;
    var minutesBefore = 0;
    if (packetNumber > 1) {
      minutesBefore = 9 * ColmiLimits.heartRateIntervalMinutes;
      minutesBefore += (packetNumber - 2) *
          ColmiLimits.laterLogPacketValues *
          ColmiLimits.heartRateIntervalMinutes;
    }

    final midnight = DateTime(day.year, day.month, day.day);
    final samples = <HeartRateSample>[];
    for (var i = startIndex; i < packet.length - 1; i++) {
      final bpm = packet[i] & 0xff;
      if (bpm == 0) continue;
      final minuteOfDay = minutesBefore +
          (i - startIndex) * ColmiLimits.heartRateIntervalMinutes;
      if (minuteOfDay >= 1440) break;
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
      minutesBefore = ColmiLimits.firstLogPacketValues *
          ColmiLimits.halfHourIntervalMinutes;
      minutesBefore += (packetNumber - 2) *
          ColmiLimits.laterLogPacketValues *
          ColmiLimits.halfHourIntervalMinutes;
    }

    final midnight = DateTime(day.year, day.month, day.day);
    final samples = <({DateTime timestamp, int value})>[];
    for (var i = startIndex; i < packet.length - 1; i++) {
      final value = packet[i] & 0xff;
      if (value == 0) continue;
      final minuteOfDay = minutesBefore +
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
