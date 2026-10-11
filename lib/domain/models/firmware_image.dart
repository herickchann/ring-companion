import 'dart:typed_data';

/// What a chosen firmware file looks like against the ring it would be
/// written to.
///
/// The upload protocol carries no model identifier — the ring checks a length,
/// a CRC and a checksum, all computed from whatever file it is handed, so it
/// will happily accept and install an image built for different hardware and
/// be bricked by it. Nothing downstream can catch that, which makes the
/// filename the only check there is.
enum FirmwareVerdict {
  /// The file leads with the same model token as the ring's hardware
  /// revision.
  matches,

  /// A different model. Installing this is how a ring is lost.
  wrongModel,

  /// The ring never reported a hardware revision, so there is nothing to
  /// check the file against.
  unknownRing,

  /// The file does not name a model at all.
  unnamed,

  /// Far too small or too large to be firmware for a ring.
  implausibleSize,

  empty;

  /// Whether this is reason enough to refuse the file outright.
  ///
  /// [unknownRing] and [unnamed] are not: they are missing evidence rather
  /// than evidence of a mismatch, and the person holding the ring may well
  /// know more than the app does. They are confirmed instead.
  bool get isRefusal =>
      this == wrongModel || this == implausibleSize || this == empty;
}

/// A firmware file the user picked, and what can be said about it.
class FirmwareImage {
  const FirmwareImage({required this.name, required this.bytes});

  /// The file's own name, which is the only place its model is recorded.
  final String name;
  final Uint8List bytes;

  /// The smallest and largest a ring image has plausibly been. The published
  /// ones for this family run from about 33 KB to 280 KB, against a part with
  /// 512 KB of flash; anything outside these bounds is a file that was picked
  /// by mistake.
  static const minBytes = 8 * 1024;
  static const maxBytes = 1024 * 1024;

  int get length => bytes.length;

  /// The model token a ring or a firmware file leads with — `RT09` out of
  /// both `RT09_V3.1` and `RT09_3.10.22_260420.bin`.
  ///
  /// Vendor firmware is published under a directory named for the hardware
  /// revision and a file named for the model and build, so the two agree on
  /// this first field by construction.
  static String? modelToken(String? value) {
    if (value == null) return null;
    final head = value.trim().split(RegExp('[_ .-]')).first.toUpperCase();
    return head.isEmpty ? null : head;
  }

  String? get model => modelToken(name);

  FirmwareVerdict verdictFor(String? hardwareRevision) {
    if (bytes.isEmpty) return FirmwareVerdict.empty;
    if (length < minBytes || length > maxBytes) {
      return FirmwareVerdict.implausibleSize;
    }
    final ring = modelToken(hardwareRevision);
    if (ring == null) return FirmwareVerdict.unknownRing;
    final file = model;
    if (file == null) return FirmwareVerdict.unnamed;
    return file == ring
        ? FirmwareVerdict.matches
        : FirmwareVerdict.wrongModel;
  }
}
