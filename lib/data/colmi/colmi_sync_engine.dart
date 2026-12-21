import 'dart:async';
import 'dart:math' as math;

import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:ring_companion/data/colmi/colmi_commands.dart';
import 'package:ring_companion/data/colmi/colmi_constants.dart';
import 'package:ring_companion/data/colmi/colmi_frames.dart';
import 'package:ring_companion/data/colmi/parsers/big_data_parsers.dart';
import 'package:ring_companion/data/colmi/parsers/history_parsers.dart';
import 'package:ring_companion/data/colmi/parsers/parse_result.dart';
import 'package:ring_companion/data/colmi/ring_clock.dart';
import 'package:ring_companion/domain/models/ring_alarm.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:flutter/foundation.dart';
import 'package:ring_companion/data/colmi/debug_trace.dart';

/// The seven history transfers, in the order the ring will service them.
enum SyncStage {
  activity,
  heartRate,
  stress,
  spO2,
  sleep,
  hrv,
  temperature;

  String get label => switch (this) {
    SyncStage.activity => 'Reading activity',
    SyncStage.heartRate => 'Reading heart rate',
    SyncStage.stress => 'Reading stress',
    SyncStage.spO2 => 'Reading blood oxygen',
    SyncStage.sleep => 'Reading sleep',
    SyncStage.hrv => 'Reading HRV',
    SyncStage.temperature => 'Reading temperature',
  };

  MetricStream get stream => switch (this) {
    SyncStage.activity => MetricStream.activity,
    SyncStage.heartRate => MetricStream.heartRate,
    SyncStage.stress => MetricStream.stress,
    SyncStage.spO2 => MetricStream.spO2,
    SyncStage.sleep => MetricStream.sleep,
    SyncStage.hrv => MetricStream.hrv,
    SyncStage.temperature => MetricStream.temperature,
  };
}

enum SyncStageStatus {
  pending,
  running,
  done,
  empty,
  skipped,
  failed,

  /// This ring has no such stream, so its absence is not a failed sync.
  unsupported,
}

class SyncProgress {
  const SyncProgress({
    required this.statuses,
    this.currentStage,
    this.isRunning = false,
    this.finishedAt,
    this.error,
  });

  const SyncProgress.idle()
    : statuses = const {},
      currentStage = null,
      isRunning = false,
      finishedAt = null,
      error = null;

  final Map<SyncStage, SyncStageStatus> statuses;
  final SyncStage? currentStage;
  final bool isRunning;
  final DateTime? finishedAt;
  final String? error;

  int get completedCount => statuses.values
      .where(
        (status) =>
            status == SyncStageStatus.done ||
            status == SyncStageStatus.empty ||
            status == SyncStageStatus.skipped ||
            status == SyncStageStatus.unsupported,
      )
      .length;

  double get fraction => completedCount / SyncStage.values.length;

  SyncStageStatus statusOf(SyncStage stage) =>
      statuses[stage] ?? SyncStageStatus.pending;
}

/// Where parsed samples go. Implemented by the repository over Drift, so the
/// engine stays free of storage concerns and is straightforward to exercise.
abstract class SyncSink {
  Future<void> saveHeartRate(List<HeartRateSample> samples);
  Future<void> saveSpO2(List<SpO2Sample> samples);
  Future<void> saveHrv(List<HrvSample> samples);
  Future<void> saveStress(List<StressSample> samples);
  Future<void> saveTemperature(List<TemperatureSample> samples);
  Future<void> saveActivity(List<ActivityInterval> intervals);
  Future<void> saveSleep(List<SleepSession> sessions);
  Future<void> saveAlarms(List<RingAlarm> alarms);
  Future<void> markStreamSynced(MetricStream stream, DateTime at);
  Future<void> recordCoverage(
    MetricStream stream,
    DateTime day,
    String outcome,
  ) async {}
}

/// Drives one full history sync as an ordered conversation.
///
/// The ring will not service concurrent history requests, so each stage waits
/// for its own terminator packet before the next request goes out. A stage
/// that goes quiet is abandoned after [stageTimeout] and marked skipped —
/// one silent sensor must never hang the whole sync.
class ColmiSyncEngine {
  // ignore: prefer_initializing_formals
  ColmiSyncEngine({
    required ColmiBleClient client,
    required SyncSink sink,
    this.hasSensor,
    this.stageTimeout = const Duration(seconds: 8),
  }) : _client = client,
       // ignore: prefer_initializing_formals
       _sink = sink {
    _frameSubscription = client.frames.listen(_handleFrame);
  }

  final ColmiBleClient _client;
  final SyncSink _sink;

  /// Whether the ring has shown it carries the sensor behind a stage. Only
  /// consulted for stages that went unanswered; every stage is still tried.
  final bool Function(SyncStage stage)? hasSensor;
  final Duration stageTimeout;

  /// The time zones the ring's log was written in.
  RingClock ringClock = const RingClock();

  /// Consecutive silent days after which a backfill stops asking.
  static const _timeoutsBeforeGivingUp = 2;

  final _progress = StreamController<SyncProgress>.broadcast();
  late final StreamSubscription<ColmiFrame> _frameSubscription;

  final _activityParser = ActivityLogParser();
  final _heartRateParser = HeartRateLogParser();
  final _halfHourParser = HalfHourLogParser();
  final _sleepParser = SleepParser();
  final _spO2Parser = SpO2HistoryParser();
  final _temperatureParser = TemperatureParser();
  final _alarmParser = AlarmParser();

  final Map<SyncStage, SyncStageStatus> _statuses = {};
  Completer<SyncStageStatus>? _stageCompleter;
  SyncStage? _currentStage;
  DateTime _currentDay = DateTime.now();
  bool _isRunning = false;
  bool _cancelled = false;
  Future<void> _pendingSaves = Future<void>.value();

  void cancel() {
    _cancelled = true;
    _finishStage(SyncStageStatus.failed);
  }

  Stream<SyncProgress> get progress => _progress.stream;
  bool get isRunning => _isRunning;

  void _emit({DateTime? finishedAt, String? error}) {
    if (_progress.isClosed) return;
    _progress.add(
      SyncProgress(
        statuses: Map.unmodifiable(_statuses),
        currentStage: _currentStage,
        isRunning: _isRunning,
        finishedAt: finishedAt,
        error: error,
      ),
    );
  }

  /// Runs the full chain. [backfillDays] of 0 fetches today only.
  Future<void> run({int backfillDays = 7}) async {
    if (_isRunning) return;
    _isRunning = true;
    _cancelled = false;
    _statuses
      ..clear()
      ..addEntries(
        SyncStage.values.map((s) => MapEntry(s, SyncStageStatus.pending)),
      );
    _emit();

    DateTime? finishedAt;
    String? error;
    try {
      // Day-by-day streams first.
      await _runDayLoop(SyncStage.activity, backfillDays, (day, daysAgo) {
        return _client.sendV1(ColmiCommands.syncActivity(daysAgo));
      });
      await _runDayLoop(SyncStage.heartRate, backfillDays, (day, daysAgo) {
        _heartRateParser.reset();
        return _client.sendV1(ColmiCommands.syncHeartRate(day));
      });

      await _runStage(
        SyncStage.stress,
        () => _client.sendV1(ColmiCommands.syncStress()),
      );

      // Big-data streams return several days in one response.
      DebugTrace.log('supportsBigData=${_client.supportsBigData}');
      if (_client.supportsBigData) {
        await _runStage(
          SyncStage.spO2,
          () => _client.sendV2(ColmiCommands.syncSpO2()),
        );
        await _runStage(
          SyncStage.sleep,
          () => _client.sendV2(ColmiCommands.syncSleep()),
        );
      } else {
        _statuses[SyncStage.spO2] = SyncStageStatus.unsupported;
        _statuses[SyncStage.sleep] = SyncStageStatus.unsupported;
      }

      await _runDayLoop(
        SyncStage.hrv,
        math.min(backfillDays, ColmiLimits.hrvHistoryDaysAgo),
        (day, daysAgo) => _client.sendV1(ColmiCommands.syncHrv(daysAgo)),
      );

      if (_client.supportsBigData) {
        await _runStage(
          SyncStage.temperature,
          () => _client.sendV2(ColmiCommands.syncTemperature()),
        );
      } else {
        _statuses[SyncStage.temperature] = SyncStageStatus.unsupported;
      }

      await _pendingSaves;
      _statuses.updateAll(
        (stage, status) =>
            status == SyncStageStatus.skipped &&
                !(hasSensor?.call(stage) ?? true)
            ? SyncStageStatus.unsupported
            : status,
      );
      if (_statuses.values.any(
        (s) => s == SyncStageStatus.failed || s == SyncStageStatus.skipped,
      )) {
        error =
            'Some readings could not be synced. Saved data is safe; reconnect and try again.';
      }
      finishedAt = DateTime.now();
    } on Exception catch (exception) {
      error = _describe(exception);
    } finally {
      // In a `finally` rather than at the end of each path: an Error — as
      // opposed to an Exception — used to leave this stuck at `true`, and a
      // sync engine that believes it is still running never runs again and
      // suppresses everything else that defers to it, including the battery
      // poll. The ring would then appear frozen at whatever it last said.
      _isRunning = false;
      _currentStage = null;
      // Emitted only once the flags are clear. Listeners recognise a finished
      // sync as `!isRunning && finishedAt != null`, so a final event sent
      // while still flagged as running is one nothing can act on: scores
      // were never recomputed, workouts never saved, and every screen sat on
      // its pre-sync data behind a sync indicator that never went away.
      _emit(finishedAt: finishedAt, error: error);
    }
  }

  String _describe(Object error) {
    if (error is RingException) return error.message;
    if (error is TimeoutException) {
      return "Your ring stopped responding partway through. We saved what "
          'arrived — try syncing again.';
    }
    return 'Sync failed: $error';
  }

  Future<void> _runDayLoop(
    SyncStage stage,
    int backfillDays,
    Future<void> Function(DateTime day, int daysAgo) request,
  ) async {
    final now = DateTime.now();
    var worstStatus = SyncStageStatus.empty;
    var timeoutsInARow = 0;

    for (var daysAgo = 0; daysAgo <= backfillDays; daysAgo++) {
      final day = DateTime(now.year, now.month, now.day - daysAgo);
      final status = await _runStage(
        stage,
        () => request(day, daysAgo),
        day: day,
        emitCompletion: false,
      );
      if (status == SyncStageStatus.done) {
        worstStatus = SyncStageStatus.done;
      }
      // The request could not even be sent: the link is gone, and every
      // older day would fail the same way.
      if (status == SyncStageStatus.failed) {
        worstStatus = SyncStageStatus.failed;
        break;
      }

      // A day the ring no longer holds is answered with "no data", which
      // reads as empty and carries on. A timeout is something else — a lost
      // terminator packet, or a ring that has stopped answering. Treating
      // the first one as the end of the record used to drop every older day
      // over a single lost packet; two in a row is the ring gone quiet, and
      // only that ends the backfill.
      if (status == SyncStageStatus.skipped) {
        worstStatus = SyncStageStatus.skipped;
        timeoutsInARow++;
        if (timeoutsInARow >= _timeoutsBeforeGivingUp) break;
      } else {
        timeoutsInARow = 0;
      }
    }

    _statuses[stage] = worstStatus;
    if (worstStatus == SyncStageStatus.done) {
      await _sink.markStreamSynced(stage.stream, DateTime.now());
    }
    _emit();
  }

  Future<SyncStageStatus> _runStage(
    SyncStage stage,
    Future<void> Function() request, {
    DateTime? day,
    bool emitCompletion = true,
  }) async {
    if (_cancelled) {
      _statuses[stage] = SyncStageStatus.failed;
      return SyncStageStatus.failed;
    }
    _currentStage = stage;
    _currentDay = day ?? DateTime.now();
    DebugTrace.log('STAGE START ${stage.name} day=${day?.toIso8601String()}');
    _statuses[stage] = SyncStageStatus.running;
    _emit();

    final completer = Completer<SyncStageStatus>();
    _stageCompleter = completer;

    try {
      await request();
    } on Exception catch (error) {
      debugPrint('Sync stage ${stage.name} could not be requested: $error');
      DebugTrace.log('STAGE REQUEST FAILED ${stage.name}: $error');
      _stageCompleter = null;
      _statuses[stage] = SyncStageStatus.failed;
      _emit();
      return SyncStageStatus.failed;
    }

    var status = await completer.future.timeout(
      stageTimeout,
      onTimeout: () => SyncStageStatus.skipped,
    );
    await _pendingSaves;
    if (_statuses[stage] == SyncStageStatus.failed) {
      status = SyncStageStatus.failed;
    }
    _stageCompleter = null;
    DebugTrace.log('STAGE END ${stage.name} -> ${status.name}');
    await _sink.recordCoverage(stage.stream, _currentDay, status.name);

    if (emitCompletion) {
      _statuses[stage] = status;
      if (status == SyncStageStatus.done) {
        await _sink.markStreamSynced(stage.stream, DateTime.now());
      }
      _emit();
    }
    return status;
  }

  void _finishStage(SyncStageStatus status) {
    final completer = _stageCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete(status);
    }
  }

  void _handleFrame(ColmiFrame frame) {
    // One bad packet — or one failure in the tracing meant to observe it —
    // must never take the sync down with it. The subscription survives a
    // throw, but the frame that threw is lost, and a stage that loses every
    // frame simply times out with no indication why.
    try {
      _dispatchFrame(frame);
    } on Object catch (error, stackTrace) {
      debugPrint('Frame handling failed for $frame: $error\n$stackTrace');
    }
  }

  void _dispatchFrame(ColmiFrame frame) {
    DebugTrace.log(
      'RX ${frame.transport.name} cmd=0x${frame.command.toRadixString(16)} '
      'bigType=${frame.bigDataType} stage=${_currentStage?.name} '
      'raw=${DebugTrace.hex(frame.raw)}',
    );
    if (frame.isBigData) {
      _handleBigDataFrame(frame);
      return;
    }
    switch (frame.command) {
      case ColmiCommand.syncActivity:
        if (_currentStage != SyncStage.activity) return;
        _handleActivity(frame.raw);
      case ColmiCommand.syncHeartRate:
        if (_currentStage != SyncStage.heartRate) return;
        _handleHeartRate(frame.raw);
      case ColmiCommand.syncStress:
        if (_currentStage != SyncStage.stress) return;
        _handleStress(frame.raw);
      case ColmiCommand.syncHrv:
        if (_currentStage != SyncStage.hrv) return;
        _handleHrv(frame.raw);
    }
  }

  void _handleBigDataFrame(ColmiFrame frame) {
    switch (frame.bigDataType) {
      case ColmiBigDataType.sleep:
        if (_currentStage != SyncStage.sleep) return;
        _consume(
          _sleepParser.parse(frame.raw, ringClock: ringClock),
          (samples) => _sink.saveSleep(samples),
        );
      case ColmiBigDataType.spO2:
        if (_currentStage != SyncStage.spO2) return;
        _consume(
          _spO2Parser.parse(frame.raw, ringClock: ringClock),
          (samples) => _sink.saveSpO2(samples),
        );
      case ColmiBigDataType.temperature:
        if (_currentStage != SyncStage.temperature) return;
        _consume(
          _temperatureParser.parse(frame.raw, ringClock: ringClock),
          (samples) => _sink.saveTemperature(samples),
        );
      case ColmiBigDataType.alarm:
        final result = _alarmParser.parse(frame.raw);
        unawaited(_sink.saveAlarms(result.samples));
    }
  }

  void _handleActivity(Uint8List packet) {
    _consume(
      _activityParser.parse(packet, ringClock: ringClock),
      (samples) => _sink.saveActivity(samples),
    );
  }

  void _handleHeartRate(Uint8List packet) {
    _consume(
      _heartRateParser.parse(packet, _currentDay, ringClock: ringClock),
      (samples) => _sink.saveHeartRate(samples),
    );
  }

  void _handleStress(Uint8List packet) {
    final result = _halfHourParser.parse(
      packet,
      _currentDay,
      ringClock: ringClock,
    );
    final samples = result.samples
        .map((s) => StressSample(timestamp: s.timestamp, value: s.value))
        .toList();
    _consumeParsed(
      result.isComplete,
      result.isEmpty,
      samples,
      (list) => _sink.saveStress(list),
    );
  }

  void _handleHrv(Uint8List packet) {
    final result = _halfHourParser.parse(
      packet,
      _currentDay,
      ringClock: ringClock,
    );
    final samples = result.samples
        .map((s) => HrvSample(timestamp: s.timestamp, milliseconds: s.value))
        .toList();
    _consumeParsed(
      result.isComplete,
      result.isEmpty,
      samples,
      (list) => _sink.saveHrv(list),
    );
  }

  void _consume<T>(
    StreamParseResult<T> result,
    Future<void> Function(List<T> samples) save,
  ) {
    _consumeParsed(result.isComplete, result.isEmpty, result.samples, save);
  }

  void _consumeParsed<T>(
    bool isComplete,
    bool isEmpty,
    List<T> samples,
    Future<void> Function(List<T> samples) save,
  ) {
    final waiter = _stageCompleter;
    final stage = _currentStage;
    if (waiter == null || _cancelled) return;
    _pendingSaves = _pendingSaves.then((_) async {
      try {
        if (samples.isNotEmpty) await save(samples);
        if (isComplete && !waiter.isCompleted) {
          waiter.complete(
            isEmpty ? SyncStageStatus.empty : SyncStageStatus.done,
          );
        }
      } catch (error) {
        if (stage != null) _statuses[stage] = SyncStageStatus.failed;
        if (!waiter.isCompleted) waiter.complete(SyncStageStatus.failed);
        debugPrint('Could not save ring readings: $error');
      }
    });
  }

  Future<void> dispose() async {
    cancel();
    await _pendingSaves;
    await _frameSubscription.cancel();
    await _progress.close();
  }
}
