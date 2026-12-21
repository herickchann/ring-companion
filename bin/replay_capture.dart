import 'dart:convert';
import 'dart:io';
import 'package:ring_companion/data/colmi/capture_replay.dart';

Future<void> main(List<String> args) async {
  final includeDetails =
      args.length == 2 && args.first == '--sleep-temperature';
  if (args.length != 1 && !includeDetails) {
    stderr.writeln(
      'Usage: dart run bin/replay_capture.dart [--sleep-temperature] /path/to/capture.jsonl',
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
  final replay = CaptureReplay(includeSleepAndTemperature: includeDetails);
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
