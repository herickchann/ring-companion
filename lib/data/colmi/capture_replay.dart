import 'dart:convert';
import 'dart:typed_data';
import 'package:ring_companion/data/colmi/colmi_constants.dart';
import 'package:ring_companion/data/colmi/colmi_frames.dart';
import 'package:ring_companion/data/colmi/parsers/history_parsers.dart';
import 'package:ring_companion/data/colmi/parsers/big_data_parsers.dart';
import 'package:ring_companion/data/colmi/parsers/live_parsers.dart';

/// Replays captured *accepted* RX frames through production parsers offline.
/// Counts establish decoder behavior, never hardware accuracy.
class CaptureReplay {
  CaptureReplay({
    this.includeSleepAndTemperature = false,
    this.includePushes = false,
  });

  final bool includeSleepAndTemperature;

  /// Lists what the ring sent unprompted, among the link and app changes that
  /// tell a silent ring from one that was out of reach.
  final bool includePushes;
  final _pushes = <Map<String, Object>>[];
  final _temperature = <Map<String, Object>>[];
  final _sleep = <Map<String, Object>>[];
  final counts = <String, int>{};
  int acceptedFrames = 0, malformedRecords = 0;
  int _offsetMinutes = 0;
  DateTime? _requestDay;
  final _heart = HeartRateLogParser();
  final _v2 = ColmiV2Reassembler();

  void addLine(String line) {
    try {
      final row = jsonDecode(line) as Map<String, dynamic>;
      final event = row['event'] as String;
      final utc = DateTime.parse(row['at'] as String).toUtc();
      final clock = utc.add(Duration(minutes: _offsetMinutes));
      final localClock = DateTime(
        clock.year,
        clock.month,
        clock.day,
        clock.hour,
        clock.minute,
        clock.second,
      );
      if (event.startsWith('SESSION ')) {
        final metadata = jsonDecode(event.substring(8)) as Map;
        _offsetMinutes = metadata['utcOffsetMinutes'] as int? ?? 0;
        return;
      }
      if (event.startsWith('STAGE START ')) {
        final day = RegExp(
          r'day=(\d{4}-\d{2}-\d{2}T\S+)',
        ).firstMatch(event)?.group(1);
        _requestDay = DateTime.tryParse(day ?? '');
        _heart.reset();
        _v2.reset();
        return;
      }
      if (event.startsWith('LINK ') || event.startsWith('APP ')) {
        _pushes.add({'time': localClock.toIso8601String(), 'event': event});
        return;
      }
      final match = RegExp(
        r'^RX (v1|v2).*raw=([0-9a-fA-F ]+)$',
      ).firstMatch(event);
      if (match == null) return;
      final bytes = Uint8List.fromList(
        match
            .group(2)!
            .trim()
            .split(RegExp(r'\s+'))
            .map((s) => int.parse(s, radix: 16))
            .toList(),
      );
      final frames = match.group(1) == 'v1'
          ? [?ColmiV1Codec.decode(bytes)]
          : _v2.add(bytes);
      if (frames.isEmpty) {
        malformedRecords++;
        return;
      }
      for (final frame in frames) {
        acceptedFrames++;
        final day = _requestDay ?? localClock;
        void count(String key, int n) => counts[key] = (counts[key] ?? 0) + n;
        if (frame.isBigData) {
          switch (frame.bigDataType) {
            case 0x27:
              final sessions = SleepParser()
                  .parse(frame.raw, now: localClock)
                  .samples;
              count('sleepSessions', sessions.length);
              if (includeSleepAndTemperature) {
                _sleep.addAll([
                  for (final session in sessions)
                    {
                      'start': session.start.toIso8601String(),
                      'end': session.end.toIso8601String(),
                      'stages': [
                        for (final stage in session.segments)
                          {
                            'start': stage.start.toIso8601String(),
                            'stage': stage.stage.name,
                            'minutes': stage.minutes,
                          },
                      ],
                    },
                ]);
              }
            case 0x2a:
              count(
                'oxygenRanges',
                SpO2HistoryParser()
                    .parse(frame.raw, now: localClock)
                    .samples
                    .length,
              );
            case 0x25:
              final samples = TemperatureParser()
                  .parse(frame.raw, now: localClock)
                  .samples;
              count('temperature', samples.length);
              if (includeSleepAndTemperature) {
                _temperature.addAll([
                  for (final sample in samples)
                    {
                      'time': sample.timestamp.toIso8601String(),
                      'celsius': sample.celsius,
                    },
                ]);
              }
          }
        } else {
          switch (frame.command) {
            case 0x15:
              count('heartRate', _heart.parse(bytes, day).samples.length);
            case 0x43:
              count(
                'activity',
                ActivityLogParser().parse(bytes).samples.length,
              );
            case 0x39:
              count(
                'ringHrv',
                HalfHourLogParser().parse(bytes, day).samples.length,
              );
            case 0x37:
              count(
                'ringStress',
                HalfHourLogParser().parse(bytes, day).samples.length,
              );
            case ColmiCommand.notification:
              count('pushes', 1);
              final steps = LivePacketParsers()
                  .deviceNotification(bytes)
                  ?.reading
                  ?.steps;
              _pushes.add({
                'time': localClock.toIso8601String(),
                'steps': ?steps,
                'raw': match.group(2)!.trim(),
              });
            case 0x03:
              count(
                'battery',
                LivePacketParsers().battery(bytes) == null ? 0 : 1,
              );
          }
        }
      }
    } on Object {
      malformedRecords++;
    }
  }

  Map<String, Object> get summary => {
    'acceptedFrames': acceptedFrames,
    'malformedRecords': malformedRecords,
    'decodedSamples': counts,
    if (includeSleepAndTemperature) ...{
      'captureUtcOffsetMinutes': _offsetMinutes,
      'temperatureSamples': _temperature,
      'sleepSessions': _sleep,
    },
    if (includePushes) 'pushTimeline': _pushes,
    'scope': 'Offline decoder replay only; not physical-device validation',
  };
}
