import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// A file trace of every BLE frame, for diagnosing one particular ring.
///
/// Deliberately failure-proof, because a diagnostic that can throw is worse
/// than no diagnostic at all. The first version flushed on every line, and a
/// `writeln` arriving while that flush was still in flight threw
/// `Bad state: StreamSink is bound to a stream`. That throw happened on the
/// first line of the sync engine's frame handler, so every inbound packet
/// died before it was parsed and every sync stalled on its first stage — the
/// logging broke the thing it was there to observe.
class DebugTrace {
  DebugTrace._();

  /// Off by default: this writes a line per BLE frame, and a full history
  /// sync moves thousands of them. Flip it to true to record a session when
  /// a ring is misbehaving.
  static bool enabled = false;

  static IOSink? _sink;
  static bool _flushing = false;

  /// Where the trace is written, once [init] has run.
  static String? path;

  static Future<void> init() async {
    if (!enabled) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      path = '${dir.path}/trace.log';
      _sink = File(path!).openWrite(mode: FileMode.append);
      log('==== trace start ${DateTime.now()} ====');
    } on Object {
      // No trace is a fine outcome; a crashed app is not.
      _sink = null;
      path = null;
    }
  }

  static void log(String line) {
    final sink = _sink;
    if (sink == null) return;
    try {
      sink.writeln('${DateTime.now().toIso8601String()} $line');
    } on Object {
      return;
    }
    // At most one flush in flight. A writeln landing during a pending flush
    // is precisely what used to throw.
    if (_flushing) return;
    _flushing = true;
    sink
        .flush()
        .catchError((Object _) {})
        .whenComplete(() => _flushing = false);
  }

  static Future<void> close() async {
    final sink = _sink;
    _sink = null;
    if (sink == null) return;
    try {
      await sink.flush();
      await sink.close();
    } on Object {
      // Nothing useful to do while shutting down.
    }
  }

  static String hex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
}
