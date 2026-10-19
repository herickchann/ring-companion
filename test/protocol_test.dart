import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/data/colmi/colmi_commands.dart';
import 'package:ring_companion/data/colmi/colmi_frames.dart';
import 'package:ring_companion/data/colmi/parsers/live_parsers.dart';
import 'package:ring_companion/data/colmi/parsers/big_data_parsers.dart';

void main() {
  const parser = LivePacketParsers();
  test('Truncated V2 headers do not throw in any history parser', () {
    for (var length = 0; length < 6; length++) {
      final frame = Uint8List(length);
      expect(() => SleepParser().parse(frame), returnsNormally);
      expect(() => SpO2HistoryParser().parse(frame), returnsNormally);
      expect(() => TemperatureParser().parse(frame), returnsNormally);
      expect(() => AlarmParser().parse(frame), returnsNormally);
    }
  });
  test('Battery command matches documented 16-byte frame', () {
    expect(ColmiCommands.battery(), [3, ...List.filled(14, 0), 3]);
  });
  test('BCD clock preserves month, minutes, and seconds above nine', () {
    final frame = ColmiCommands.setDateTime(DateTime(2026, 10, 13, 23, 47, 59));
    expect(frame.sublist(0, 8), [1, 0x26, 0x10, 0x13, 0x23, 0x47, 0x59, 1]);
    expect(ColmiV1Codec.isValid(frame), isTrue);
  });
  test('Battery reports zero and 100 without guessing or clamping errors', () {
    for (final level in [0, 3, 20, 57, 100]) {
      final reading = parser.battery(ColmiV1Codec.build(3, [level, 0]));
      expect(reading?.battery, level);
      expect(reading?.charging, isFalse);
    }
    expect(parser.battery(ColmiV1Codec.build(3, [255, 0])), isNull);
    expect(parser.battery(ColmiV1Codec.build(3, [72, 1]))?.charging, isTrue);
  });
  test('Unsolicited battery uses payload, not notification subtype', () {
    final frame = ColmiV1Codec.build(0x73, [0x0c, 48, 1]);
    final reading = parser.deviceNotification(frame)?.reading;
    expect(reading?.battery, 48);
    expect(reading?.charging, isTrue);
  });
  test('Truncated packets are ignored', () {
    expect(parser.battery(Uint8List(2)), isNull);
    expect(parser.batteryNotification(Uint8List(3)), isNull);
    expect(parser.manualMeasurement(Uint8List(6)), isNull);
    expect(parser.liveActivity(Uint8List(10)), isNull);
    expect(parser.accelerometer(Uint8List(7)), isNull);
  });
  test(
    'Bad checksum and firmware error response cannot become health values',
    () {
      final valid = ColmiV1Codec.build(3, [84, 0]);
      valid[1] = 99;
      expect(ColmiV1Codec.decode(valid), isNull);
      expect(ColmiV1Codec.decode(ColmiV1Codec.build(0x83, [100])), isNull);
      expect(ColmiV1Codec.decode(Uint8List(0)), isNull);
    },
  );
  test(
    'Known RT09 alternate live HR position is accepted only for empty primary slot',
    () {
      expect(
        parser
            .manualMeasurement(ColmiV1Codec.build(0x69, [1, 0, 0, 0, 0, 95, 3]))
            ?.heartRate,
        95,
      );
      expect(
        parser.manualMeasurement(
          ColmiV1Codec.build(0x69, [1, 0, 240, 0, 0, 95, 3]),
        ),
        isNull,
      );
      expect(
        parser.manualMeasurement(ColmiV1Codec.build(0x69, [1, 1, 74])),
        isNull,
      );
    },
  );
  test('Modbus CRC uses standard check vector', () {
    expect(ColmiV2Codec.crc16Modbus('123456789'.codeUnits), 0x4b37);
  });
  test('Big-data frame survives every possible fragmentation boundary', () {
    final frame = ColmiV2Codec.build(0x27, List.generate(127, (i) => i));
    for (var split = 1; split < frame.length; split++) {
      final assembler = ColmiV2Reassembler();
      expect(assembler.add(frame.sublist(0, split)), isEmpty);
      final result = assembler.add(frame.sublist(split));
      expect(result.single.payload, List.generate(127, (i) => i));
    }
  });
  test('Coalesced frames and corrupted CRC recover for next frame', () {
    final first = ColmiV2Codec.build(0x27, [1, 2, 3]);
    final second = ColmiV2Codec.build(0x2a, [4, 5]);
    final assembler = ColmiV2Reassembler();
    expect(assembler.add([...first, ...second]).length, 2);
    first[6] ^= 1;
    expect(assembler.add([...first, ...second]).single.bigDataType, 0x2a);
  });
  test('A new connection discards a previous incomplete transfer', () {
    final assembler = ColmiV2Reassembler();
    final packet = ColmiV2Codec.build(0x27, [1, 2]);
    assembler.add(packet.sublist(0, 7));
    assembler.reset();
    expect(assembler.add(packet).single.payload, [1, 2]);
  });
}
