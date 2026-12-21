import 'dart:convert';
import 'dart:io';
import 'package:ring_companion/data/colmi/capture_replay.dart';

Future<void> main(List<String> args) async {
  final option = args.length == 2 ? args.first : null;
  final includeDetails = option == '--sleep-temperature';
  final includePushes = option == '--pushes';
  if (args.length != 1 && !includeDetails && !includePushes) {
    stderr.writeln(
      'Usage: dart run bin/replay_capture.dart [--sleep-temperature | --pushes] /path/to/capture.jsonl',
    );
    exitCode = 64;
    return;
  }
  final file = File(args.last);
  if (!await file.exists() || await file.length() > 3 * 1024 * 1024) {
    stderr.writeln('Choose an existing capture smaller than 3 MB.');
    exitCode = 65;
    return;
  }
  final replay = CaptureReplay(
    includeSleepAndTemperature: includeDetails,
    includePushes: includePushes,
  );
  await for (final line
      in file
          .openRead()
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
    if (line.trim().isNotEmpty) replay.addLine(line);
  }
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(replay.summary));
  exitCode = replay.malformedRecords > 0
      ? 2
      : replay.acceptedFrames == 0
      ? 1
      : 0;
}
