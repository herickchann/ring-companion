import 'dart:typed_data';

import 'package:colmi_portal/data/colmi/colmi_constants.dart';

/// Which GATT service a frame travels on.
enum ColmiTransport { v1, v2 }

/// A decoded inbound frame, normalised across both transports.
///
/// For [ColmiTransport.v1] the [command] is byte 0 and [payload] is bytes
/// 1..14. For [ColmiTransport.v2] the [command] is always
/// [ColmiCommand.bigDataV2], [bigDataType] identifies the stream, and
/// [payload] is the reassembled body with the 6-byte header stripped.
class ColmiFrame {
  const ColmiFrame({
    required this.transport,
    required this.command,
    required this.payload,
    required this.raw,
    this.bigDataType,
  });

  final ColmiTransport transport;
  final int command;
  final int? bigDataType;

  /// Body only — header and checksum removed.
  final Uint8List payload;

  /// The complete frame as received, for parsers that index absolute offsets.
  final Uint8List raw;

  bool get isBigData => transport == ColmiTransport.v2;

  @override
  String toString() {
    final type = bigDataType == null
        ? ''
        : '/0x${bigDataType!.toRadixString(16).padLeft(2, '0')}';
    return 'ColmiFrame(${transport.name} 0x'
        '${command.toRadixString(16).padLeft(2, '0')}$type, '
        '${payload.length}B)';
  }
}

/// Fixed-length 16-byte protocol used by the V1 service.
class ColmiV1Codec {
  ColmiV1Codec._();

  /// Builds a 16-byte packet: command, up to 14 payload bytes, then a
  /// sum-of-bytes-0..14 checksum masked to one byte.
  static Uint8List build(int command, [List<int>? subData]) {
    if (command < 0 || command > 0xff) {
      throw ArgumentError.value(command, 'command', 'must fit in one byte');
    }
    final packet = Uint8List(ColmiLimits.v1PacketLength);
    packet[0] = command;
    if (subData != null) {
      if (subData.length > 14) {
        throw ArgumentError.value(
          subData.length,
          'subData',
          'must be 14 bytes or fewer',
        );
      }
      packet.setRange(1, 1 + subData.length, subData);
    }
    packet[15] = checksum(packet);
    return packet;
  }

  /// Sum of bytes 0..14, masked to a byte.
  static int checksum(Uint8List packet) {
    var sum = 0;
    for (var i = 0; i < 15; i++) {
      sum += packet[i];
    }
    return sum & 0xff;
  }

  static bool isValid(Uint8List packet) {
    if (packet.length != ColmiLimits.v1PacketLength) return false;
    return checksum(packet) == packet[15];
  }

  static ColmiFrame? decode(Uint8List packet) {
    if (!isValid(packet)) return null;
    final rawCommand = packet[0];
    // Error responses set bit 7 on the command byte. Masking them into the
    // base command and reading byte 1 as data produces nonsense values (e.g.
    // 238 BPM). 0xA1 is the one command that legitimately uses the high bit.
    if (rawCommand >= 0x80 && rawCommand != ColmiCommand.rawSensor) {
      return null;
    }
    // 0xA1 is raw accelerometer; every other command uses only the low 7 bits.
    final command = rawCommand == ColmiCommand.rawSensor
        ? rawCommand
        : rawCommand & 0x7f;
    if (command == 0) return null;
    return ColmiFrame(
      transport: ColmiTransport.v1,
      command: command,
      payload: Uint8List.sublistView(packet, 1, 15),
      raw: packet,
    );
  }
}

/// Variable-length "big data" protocol used by the V2 service.
///
/// Frame layout, little-endian throughout:
/// ```
/// [0]     0xBC
/// [1]     type
/// [2..3]  payload length, u16
/// [4..5]  CRC-16/Modbus over the payload, u16
/// [6..]   payload
/// ```
class ColmiV2Codec {
  ColmiV2Codec._();

  /// CRC-16/Modbus: init 0xFFFF, polynomial 0xA001 (reflected 0x8005).
  static int crc16Modbus(List<int> data) {
    var crc = 0xffff;
    for (final byte in data) {
      crc ^= byte & 0xff;
      for (var i = 0; i < 8; i++) {
        if ((crc & 1) != 0) {
          crc = (crc >> 1) ^ 0xa001;
        } else {
          crc >>= 1;
        }
      }
    }
    return crc & 0xffff;
  }

  static Uint8List build(int type, List<int> payload) {
    final frame = Uint8List(ColmiLimits.v2HeaderLength + payload.length);
    final view = ByteData.sublistView(frame);
    frame[0] = ColmiCommand.bigDataV2;
    frame[1] = type;
    view.setUint16(2, payload.length, Endian.little);
    view.setUint16(4, crc16Modbus(payload), Endian.little);
    frame.setRange(ColmiLimits.v2HeaderLength, frame.length, payload);
    return frame;
  }

  /// Builds the standard "give me everything you have" history request.
  ///
  /// The trailing `0x00 0xFF 0x00 0xFF` is an unbounded day range; the ring
  /// answers with as many days as it still holds.
  static Uint8List historyRequest(int type) {
    return Uint8List.fromList([
      ColmiCommand.bigDataV2,
      type,
      0x01,
      0x00,
      0xff,
      0x00,
      0xff,
    ]);
  }

  /// The temperature stream uses a different, fixed range selector.
  static Uint8List temperatureRequest() {
    return Uint8List.fromList([
      ColmiCommand.bigDataV2,
      ColmiBigDataType.temperature,
      0x01,
      0x00,
      0x3e,
      0x81,
      0x02,
    ]);
  }
}

/// Reassembles fragmented V2 notifications into whole frames.
///
/// The ring splits a big-data response across MTU-sized notifications with no
/// per-fragment header, so the only way to know where a frame ends is the
/// length field in the first fragment. Anything that arrives before a valid
/// header is discarded rather than guessed at.
class ColmiV2Reassembler {
  final List<int> _buffer = [];
  int _expected = -1;
  int _type = -1;

  void reset() {
    _buffer.clear();
    _expected = -1;
    _type = -1;
  }

  /// Feeds one notification, returning every frame the buffer can now
  /// complete.
  ///
  /// Usually that is none or one, but a single notification can carry the tail
  /// of one frame and the whole of the next — most often two short "no data"
  /// answers coalesced by the stack. Returning a list rather than a single
  /// frame is what keeps the second one from being silently dropped.
  List<ColmiFrame> add(List<int> chunk) {
    if (chunk.isEmpty) return const [];

    final frames = <ColmiFrame>[];
    var pending = chunk;

    while (pending.isNotEmpty) {
      if (_buffer.isEmpty) {
        // Expect a header. Drop anything that isn't one.
        if (pending.length < ColmiLimits.v2HeaderLength ||
            pending[0] != ColmiCommand.bigDataV2) {
          break;
        }
        _type = pending[1];
        _expected = pending[2] | (pending[3] << 8);
      }

      _buffer.addAll(pending);
      pending = const [];

      final total = ColmiLimits.v2HeaderLength + _expected;
      if (_expected < 0 || _buffer.length < total) break;

      final raw = Uint8List.fromList(_buffer.sublist(0, total));
      final payload = Uint8List.sublistView(raw, ColmiLimits.v2HeaderLength);
      final declaredCrc = raw[4] | (raw[5] << 8);
      final type = _type;

      // Anything past this frame belongs to the next one.
      final leftover = _buffer.sublist(total);
      reset();

      // An empty payload is a legitimate "no data" answer and carries no CRC.
      if (payload.isEmpty ||
          ColmiV2Codec.crc16Modbus(payload) == declaredCrc) {
        frames.add(
          ColmiFrame(
            transport: ColmiTransport.v2,
            command: ColmiCommand.bigDataV2,
            bigDataType: type,
            payload: payload,
            raw: raw,
          ),
        );
      }

      pending = leftover;
    }

    return frames;
  }
}
