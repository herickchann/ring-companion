/// Outcome of feeding one frame to a stream parser.
///
/// [isComplete] is what drives the sync state machine forward — the ring will
/// not service a second history request while one is in flight, so each stage
/// waits for its own terminator rather than a timer.
class StreamParseResult<T> {
  const StreamParseResult({
    this.samples = const [],
    this.isComplete = false,
    this.isEmpty = false,
  });

  const StreamParseResult.progress(this.samples)
      : isComplete = false,
        isEmpty = false;

  const StreamParseResult.complete(this.samples)
      : isComplete = true,
        isEmpty = false;

  /// The ring answered "I have nothing" — success, not failure.
  const StreamParseResult.noData()
      : samples = const [],
        isComplete = true,
        isEmpty = true;

  final List<T> samples;
  final bool isComplete;
  final bool isEmpty;
}

/// Decodes a byte whose *hex representation* is the decimal value, e.g. 0x24
/// means 24. The ring uses this for dates and clock fields.
int bcdToDecimal(int byte) => (((byte >> 4) & 0x0f) * 10) + (byte & 0x0f);
