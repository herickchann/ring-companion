import 'dart:async';

import 'package:colmi_portal/data/colmi/colmi_ble_client.dart';
import 'package:colmi_portal/data/colmi/colmi_constants.dart';
import 'package:colmi_portal/data/colmi/colmi_frames.dart';
import 'package:flutter/foundation.dart';

/// Where an upload has got to.
enum OtaPhase {
  idle,

  /// Asking the ring to open an upload, and waiting to hear that it did.
  opening,

  /// Telling it how large the image is and what it should checksum to.
  declaring,

  /// Sending blocks.
  sending,

  /// Every block is in; the ring is verifying what it received.
  verifying,

  /// Told to install and restart. The link goes down here, by design.
  restarting,

  done,
  failed,
}

class OtaProgress {
  const OtaProgress({
    required this.phase,
    this.sentBlocks = 0,
    this.totalBlocks = 0,
    this.error,
  });

  const OtaProgress.idle()
      : phase = OtaPhase.idle,
        sentBlocks = 0,
        totalBlocks = 0,
        error = null;

  final OtaPhase phase;
  final int sentBlocks;
  final int totalBlocks;
  final String? error;

  bool get isRunning =>
      phase != OtaPhase.idle &&
      phase != OtaPhase.done &&
      phase != OtaPhase.failed;

  /// Only the block transfer has a length worth measuring; everything else is
  /// a handshake that either answers or times out.
  double get fraction =>
      totalBlocks == 0 ? 0 : (sentBlocks / totalBlocks).clamp(0.0, 1.0);

  String get label => switch (phase) {
        OtaPhase.idle => 'Ready',
        OtaPhase.opening => 'Opening the ring for an update…',
        OtaPhase.declaring => 'Offering the firmware…',
        OtaPhase.sending => 'Writing firmware · $sentBlocks of $totalBlocks',
        OtaPhase.verifying => 'Checking what the ring received…',
        OtaPhase.restarting => 'Installing and restarting…',
        OtaPhase.done => 'Installed. The ring is restarting.',
        OtaPhase.failed => error ?? 'The update failed.',
      };
}

/// Writes a firmware image to the ring over the big-data service.
///
/// The upload is the same `0xBC` framing the history transfers use — length,
/// CRC-16/Modbus, payload — with the type byte carrying a [ColmiOtaStep]
/// instead of a data stream. Each step is acknowledged by an empty frame of
/// the same type before the next one goes out, so this reads as a sequence of
/// awaits rather than a state machine.
///
/// Nothing here can tell whether an image belongs to this ring: the protocol
/// verifies only the length and checksums it was given. That judgement is
/// made before [flash] is called, and it is the difference between an update
/// and a brick.
class ColmiOtaEngine {
  ColmiOtaEngine({
    required ColmiBleClient client,
    this.ackTimeout = const Duration(seconds: 20),
    // ignore: prefer_initializing_formals
  }) : _client = client;

  final ColmiBleClient _client;

  /// How long a step may go unanswered. Generous: the ring erases flash
  /// between the declaration and the first block, and verifies the whole
  /// image before acknowledging the last step.
  final Duration ackTimeout;

  final _progress = StreamController<OtaProgress>.broadcast();
  OtaProgress _current = const OtaProgress.idle();

  Stream<OtaProgress> get progress => _progress.stream;
  OtaProgress get current => _current;
  bool get isRunning => _current.isRunning;

  void _emit(OtaProgress next) {
    _current = next;
    if (!_progress.isClosed) _progress.add(next);
  }

  /// Asks the ring whether it speaks the upload protocol, without offering it
  /// anything to install.
  ///
  /// Only the first step is sent, and no image is ever declared, so there is
  /// nothing for the ring to write. It leaves the ring with an upload open
  /// that will never be used; that state is discarded when the link drops,
  /// which is what the caller does afterwards.
  Future<bool> probe() async {
    if (isRunning) {
      throw const RingException('A firmware update is already running.');
    }
    if (!_client.supportsBigData) return false;
    try {
      await _exchange(ColmiOtaStep.begin, const []);
      return true;
    } on RingException catch (error) {
      debugPrint('Firmware probe refused: $error');
      return false;
    }
  }

  /// Writes [image] to the ring and restarts it.
  ///
  /// Returns once the ring has been told to install. The link drops moments
  /// later and the ring comes back on the new firmware; a ring that does not
  /// come back has not been left mid-write by this — the image is verified by
  /// the ring before [ColmiOtaStep.complete] is acknowledged.
  Future<void> flash(Uint8List image) async {
    if (isRunning) {
      throw const RingException('A firmware update is already running.');
    }
    if (image.isEmpty) {
      throw const RingException('That firmware file is empty.');
    }
    if (!_client.supportsBigData) {
      throw const RingException(
        'This ring does not expose the service firmware is written over.',
      );
    }

    final blocks =
        (image.length + ColmiLimits.otaBlockBytes - 1) ~/
            ColmiLimits.otaBlockBytes;

    try {
      _emit(OtaProgress(phase: OtaPhase.opening, totalBlocks: blocks));
      await _exchange(ColmiOtaStep.begin, const []);

      _emit(OtaProgress(phase: OtaPhase.declaring, totalBlocks: blocks));
      await _exchange(ColmiOtaStep.declare, declaration(image));

      for (var index = 0; index < blocks; index++) {
        _emit(
          OtaProgress(
            phase: OtaPhase.sending,
            sentBlocks: index,
            totalBlocks: blocks,
          ),
        );
        await _exchange(
          ColmiOtaStep.block,
          _block(image, index),
          fragmented: true,
        );
      }

      _emit(
        OtaProgress(
          phase: OtaPhase.verifying,
          sentBlocks: blocks,
          totalBlocks: blocks,
        ),
      );
      await _exchange(ColmiOtaStep.complete, const []);

      // The restart is not acknowledged: the ring reboots into the new image
      // and the link goes with it, so waiting for an answer would always time
      // out on a successful update.
      _emit(
        OtaProgress(
          phase: OtaPhase.restarting,
          sentBlocks: blocks,
          totalBlocks: blocks,
        ),
      );
      await _client.sendV2(ColmiV2Codec.build(ColmiOtaStep.reboot, const []));

      _emit(
        OtaProgress(
          phase: OtaPhase.done,
          sentBlocks: blocks,
          totalBlocks: blocks,
        ),
      );
    } on Exception catch (error) {
      final message =
          error is RingException ? error.message : 'The update failed.';
      _emit(
        OtaProgress(
          phase: OtaPhase.failed,
          sentBlocks: _current.sentBlocks,
          totalBlocks: blocks,
          error: message,
        ),
      );
      rethrow;
    }
  }

  /// Returns this engine to a state where another attempt can be made.
  void reset() => _emit(const OtaProgress.idle());

  /// Sends one step and waits for the ring to acknowledge it.
  ///
  /// The listener is attached before the write, because a short step can be
  /// answered before a future created afterwards would have subscribed.
  Future<void> _exchange(
    int step,
    List<int> payload, {
    bool fragmented = false,
  }) async {
    final acknowledged = Completer<void>();
    final subscription = _client.frames.listen((frame) {
      if (frame.isBigData &&
          frame.bigDataType == step &&
          !acknowledged.isCompleted) {
        acknowledged.complete();
      }
    });

    try {
      final frame = ColmiV2Codec.build(step, payload);
      if (fragmented) {
        await _client.sendV2Fragmented(frame);
      } else {
        await _client.sendV2(frame);
      }
      await acknowledged.future.timeout(ackTimeout);
    } on TimeoutException {
      throw RingException(_silence(step));
    } finally {
      await subscription.cancel();
    }
  }

  String _silence(int step) => switch (step) {
        ColmiOtaStep.begin =>
          'The ring did not answer. It may not accept firmware from this app.',
        ColmiOtaStep.declare =>
          'The ring refused the firmware file. Nothing was written to it.',
        ColmiOtaStep.block =>
          'The ring stopped accepting firmware part-way through. Keep it '
              'still and close to this device, then try again.',
        ColmiOtaStep.complete =>
          "The ring did not accept what it received, so it hasn't installed "
              'it. Try again.',
        _ => 'The ring stopped answering.',
      };

  /// Block [index], numbered from one in the payload the ring expects.
  static Uint8List _block(Uint8List image, int index) {
    final start = index * ColmiLimits.otaBlockBytes;
    final end = start + ColmiLimits.otaBlockBytes < image.length
        ? start + ColmiLimits.otaBlockBytes
        : image.length;
    final payload = Uint8List(2 + (end - start));
    final number = index + 1;
    payload[0] = number & 0xff;
    payload[1] = (number >> 8) & 0xff;
    payload.setRange(2, payload.length, Uint8List.sublistView(image, start, end));
    return payload;
  }

  /// What the ring is told to expect: a mode byte, the length, and the two
  /// independent sums it will check the received image against.
  @visibleForTesting
  static Uint8List declaration(Uint8List image) {
    final payload = Uint8List(9);
    final view = ByteData.sublistView(payload);
    payload[0] = 0x01;
    view.setUint32(1, image.length, Endian.little);
    view.setUint16(5, ColmiV2Codec.crc16Modbus(image), Endian.little);
    view.setUint16(7, sum16(image), Endian.little);
    return payload;
  }

  /// Plain 16-bit sum of every byte — a second opinion on the CRC, and the
  /// ring wants both.
  @visibleForTesting
  static int sum16(Uint8List image) {
    var total = 0;
    for (final byte in image) {
      total += byte;
    }
    return total & 0xffff;
  }

  Future<void> dispose() => _progress.close();
}
