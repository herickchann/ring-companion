import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Opt-in, bounded JSONL capture. Logging must never interfere with BLE.
class DebugTrace {
  DebugTrace._();

  static bool enabled = false;
  static String? path;
  static File? _file;
  static Future<void> _pending = Future.value();
  static Timer? _expiry;
  static int _bytes = 0;
  static int _limit = 1024 * 1024;
  static final changed = StreamController<void>.broadcast();

  static Future<void> init() async {
    // Discover the last local capture without enabling recording.
    try {
      final root = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/diagnostics',
      );
      if (!await root.exists()) return;
      final files =
          root
              .listSync()
              .whereType<File>()
              .where((f) => f.path.endsWith('.jsonl'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      if (files.isNotEmpty) path = files.last.path;
    } on Object {
      /* Optional diagnostics never block startup. */
    }
  }

  static Future<void> start({
    Map<String, Object?> metadata = const {},
    Directory? directory,
    int byteLimit = 1024 * 1024,
    Duration duration = const Duration(minutes: 15),
  }) async {
    await close();
    final root =
        directory ??
        Directory(
          '${(await getApplicationDocumentsDirectory()).path}/diagnostics',
        );
    await root.create(recursive: true);
    final captures =
        root
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.jsonl'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    while (captures.length >= 3) {
      await captures.removeAt(0).delete();
    }
    _file = File(
      '${root.path}/capture-${DateTime.now().microsecondsSinceEpoch}.jsonl',
    );
    await _file!.writeAsString('');
    path = _file!.path;
    _bytes = 0;
    _limit = byteLimit;
    enabled = true;
    // Do not accept device IDs, names, serial numbers or arbitrary profile data.
    final safe = {
      for (final key in [
        'hardware',
        'firmware',
        'os',
        'hrInterval',
        'temperatureEnabled',
        'hrvEnabled',
        'spO2Enabled',
        'stressEnabled',
        'utcOffsetMinutes',
      ])
        if (metadata.containsKey(key)) key: metadata[key],
    };
    log('SESSION ${jsonEncode(safe)}');
    _expiry = Timer(duration, () => unawaited(close()));
    changed.add(null);
  }

  static String redact(String line) {
    // Profile and phone-name payloads are not needed to replay measurements.
    if (RegExp(r'TX v1 (04|0a) ', caseSensitive: false).hasMatch(line)) {
      return 'TX v1 [personal payload omitted]';
    }
    return line.replaceAll(
      RegExp(r'\b(?:[0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}\b'),
      '[device]',
    );
  }

  static void log(String line) {
    final file = _file;
    if (!enabled || file == null) return;
    final record =
        '${jsonEncode({'at': DateTime.now().toUtc().toIso8601String(), 'event': redact(line)})}\n';
    final size = utf8.encode(record).length;
    if (_bytes + size > _limit) {
      enabled = false;
      _expiry?.cancel();
      changed.add(null);
      return;
    }
    _bytes += size;
    _pending = _pending
        .then((_) => file.writeAsString(record, mode: FileMode.append))
        .then<void>((_) {})
        .catchError((Object _) {
          enabled = false;
          changed.add(null);
        });
  }

  static Future<void> close() async {
    enabled = false;
    _expiry?.cancel();
    _file = null;
    await _pending;
    changed.add(null);
  }

  static Future<void> deleteCapture() async {
    await close();
    final old = path;
    path = null;
    if (old != null && await File(old).exists()) await File(old).delete();
  }

  static String hex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
}
