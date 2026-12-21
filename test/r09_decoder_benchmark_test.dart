import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/data/colmi/capture_replay.dart';
import 'package:ring_companion/data/colmi/colmi_frames.dart';
import 'package:ring_companion/data/colmi/parsers/big_data_parsers.dart';
import 'package:ring_companion/domain/models/sleep.dart';

Uint8List frame(int type, List<int> payload) =>
    Uint8List.fromList([0xbc, type, payload.length, 0, 0, 0, ...payload]);

void main() {
  // Synthetic records, independently transcribed from the packet layout in
  // Gadgetbridge's YawellRingPacketHandler (commit 929352727e6e).
  final sync = DateTime(2026, 2, 14, 12);

  test(
    'Temperature matches Gadgetbridge values, slots and missing sentinel',
    () {
      final payload = [
        1,
        0x1e,
        123,
        0,
        131,
        ...List.filled(45, 0),
        0,
        0x1e,
        0,
        135,
        ...List.filled(46, 0),
      ];
      final samples = TemperatureParser()
          .parse(frame(0x25, payload), now: sync)
          .samples;
      expect(samples.map((sample) => sample.timestamp), [
        DateTime(2026, 2, 13),
        DateTime(2026, 2, 13, 1),
        DateTime(2026, 2, 14, 0, 30),
      ]);
      expect(samples.map((sample) => sample.celsius), [32.3, 33.1, 33.5]);
    },
  );

  test('Sleep matches Gadgetbridge across midnight and for a daytime nap', () {
    final payload = [
      2,
      // Day 1. 23:00 the previous evening to 02:00.
      1, 14, 0x64, 0x05, 120, 0, 2, 60, 3, 60, 4, 50, 5, 10, 2, 0,
      // Day 0. 13:00 to 13:30.
      0, 6, 0x0c, 3, 0x2a, 3, 2, 30,
    ];
    final sessions = SleepParser()
        .parse(frame(0x27, payload), now: sync)
        .samples;
    expect(sessions, hasLength(2));
    expect(sessions.first.start, DateTime(2026, 2, 12, 23));
    expect(sessions.first.end, DateTime(2026, 2, 13, 2));
    expect(
      sessions.first.segments.map((stage) => (stage.stage, stage.minutes)),
      [
        (SleepStage.light, 60),
        (SleepStage.deep, 60),
        (SleepStage.rem, 50),
        (SleepStage.awake, 10),
      ],
    );
    expect(sessions.last.start, DateTime(2026, 2, 14, 13));
    expect(sessions.last.end, DateTime(2026, 2, 14, 13, 30));
  });

  test(
    'RingBuddy clips stages past wake time; Gadgetbridge stores the full stage',
    () {
      final payload = [1, 0, 8, 0, 0, 60, 0, 2, 30, 3, 45];
      final session = SleepParser()
          .parse(frame(0x27, payload), now: sync)
          .samples
          .single;
      expect(session.segments.map((stage) => stage.minutes), [30, 30]);
      expect(session.segments.last.end, session.end);
    },
  );
  test(
    'Capture replay exposes comparable samples when detailed output is on',
    () {
      final packet = frame(0x25, [0, 0x1e, 127, ...List.filled(47, 0)]);
      final crc = ColmiV2Codec.crc16Modbus(Uint8List.sublistView(packet, 6));
      packet[4] = crc & 0xff;
      packet[5] = crc >> 8;
      final replay = CaptureReplay(includeSleepAndTemperature: true);
      replay.addLine(
        jsonEncode({
          'at': '2026-02-14T12:00:00Z',
          'event':
              'RX v2 type=0x25 raw=${packet.map((b) => b.toRadixString(16)).join(' ')}',
        }),
      );
      expect(replay.malformedRecords, 0);
      expect(replay.summary['temperatureSamples'], [
        {'time': '2026-02-14T00:00:00.000', 'celsius': 32.7},
      ]);
    },
  );

  test('RingBuddy leaves the gap before wake unknown', () {
    final payload = [1, 0, 6, 0, 0, 60, 0, 3, 35];
    final session = SleepParser()
        .parse(frame(0x27, payload), now: sync)
        .samples
        .single;
    // Gadgetbridge's timeline would extend the last stage to all 60 minutes.
    expect(session.minutesIn(SleepStage.deep), 35);
    expect(session.minutesIn(SleepStage.unknown), 25);
  });
}
