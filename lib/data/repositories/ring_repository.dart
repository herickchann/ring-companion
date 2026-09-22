import 'dart:async';

import 'package:colmi_portal/core/feedback/haptics.dart';
import 'package:colmi_portal/data/colmi/colmi_ble_client.dart';
import 'package:colmi_portal/data/colmi/colmi_commands.dart';
import 'package:colmi_portal/data/colmi/colmi_constants.dart';
import 'package:colmi_portal/data/colmi/colmi_frames.dart';
import 'package:colmi_portal/data/colmi/parsers/live_parsers.dart';
import 'package:colmi_portal/data/colmi/colmi_sync_engine.dart';
import 'package:colmi_portal/data/local/app_database.dart';
import 'package:colmi_portal/data/repositories/metrics_repository.dart';
import 'package:colmi_portal/domain/models/ring_alarm.dart';
import 'package:colmi_portal/domain/models/ring_status.dart';
import 'package:colmi_portal/domain/models/samples.dart';
import 'package:colmi_portal/domain/models/scores.dart';
import 'package:colmi_portal/domain/models/sleep.dart';
import 'package:colmi_portal/domain/services/baseline_engine.dart';
import 'package:colmi_portal/domain/services/score_engine.dart';
import 'package:colmi_portal/domain/services/workout_detector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// Owns the ring connection, the sync engine and everything derived from
/// their output. UI never touches BLE or the database directly.
class RingRepository implements SyncSink {
  RingRepository({
    required this.database,
    ColmiBleClient? client,
    ScoreEngine scoreEngine = const ScoreEngine(),
    BaselineEngine baselineEngine = const BaselineEngine(),
    WorkoutDetector workoutDetector = const WorkoutDetector(),
    this.onDataSettled,
  })  : _client = client ?? ColmiBleClient(),
        _scores = scoreEngine,
        _baselines = baselineEngine,
        // ignore: prefer_initializing_formals
        _workoutDetector = workoutDetector {
    _metrics = MetricsRepository(database);
    _sync = ColmiSyncEngine(client: _client, sink: this);

    _connectionSubscription = _client.connectionState.listen((state) {
      _update(
        _status.copyWith(
          connection: state,
          supportsBigData: _client.supportsBigData,
        ),
      );
      switch (state) {
        case RingConnectionState.connected:
          // Fires for every link-up, including the ones the operating system
          // re-establishes on its own — which is exactly when nobody else
          // would think to set the clock or catch up on history.
          unawaited(_ensureSessionSetUp());
        case RingConnectionState.disconnected ||
              RingConnectionState.reconnecting:
          _sessionSetUp = null;
          _batteryPoll?.cancel();
          _update(
            _status.copyWith(
              liveHeartRateActive: false,
              liveSpO2Active: false,
              rawSensorActive: false,
            ),
          );
        case RingConnectionState.connecting || RingConnectionState.scanning:
          break;
      }
    });

    _frameSubscription = _client.frames.listen(_handleFrame);
    _syncSubscription = _sync.progress.listen((progress) {
      _update(_status.copyWith(sync: progress));
      if (!progress.isRunning && progress.finishedAt != null) {
        // The one moment worth confirming physically: the ring has handed
        // over everything it had. Errors stay silent here — the screen says
        // what went wrong, and a buzz adds nothing to a message you must
        // read anyway.
        if (progress.error == null) Haptics.success();
        // A full history transfer is the most expensive thing the ring does;
        // the charge afterwards is the number worth showing.
        if (_client.isConnected) {
          unawaited(
            _client.sendV1(ColmiCommands.battery()).catchError((Object _) {}),
          );
        }
        unawaited(_afterSyncCompleted());
      }
    });
  }

  Future<void> _afterSyncCompleted() async {
    await _persistDetectedWorkouts();
    await recomputeScores();
    await _notifySettled();
  }

  /// Runs once the stored record is complete and derived values agree with it.
  ///
  /// Deliberately a callback rather than a typed dependency: this keeps the
  /// repository ignorant of anything that carries data off the device, which
  /// is the whole reason it only depends on pure domain services today.
  final Future<void> Function()? onDataSettled;

  Future<void> _notifySettled() async {
    final notify = onDataSettled;
    if (notify == null) return;
    try {
      await notify();
    } catch (_) {
      // Somewhere to send the data failing is never a reason for the ring to
      // stop working. The listener records its own error for the UI.
    }
  }

  /// Local store. Exposed so screens can watch tables directly.
  final AppDatabase database;
  final ColmiBleClient _client;
  final ScoreEngine _scores;
  final BaselineEngine _baselines;
  final WorkoutDetector _workoutDetector;
  late final MetricsRepository _metrics;
  late final ColmiSyncEngine _sync;

  final _statusController = StreamController<RingStatus>.broadcast();
  final _accelerometer = StreamController<AccelerometerSample>.broadcast();
  final _parsers = const LivePacketParsers();

  StreamSubscription<RingConnectionState>? _connectionSubscription;
  StreamSubscription<ColmiFrame>? _frameSubscription;
  StreamSubscription<SyncProgress>? _syncSubscription;
  Timer? _liveKeepAlive;
  Timer? _refreshDebounce;
  Timer? _watchRetry;
  int _liveHrPacketCount = 0;
  Timer? _liveHrFallback;
  Timer? _batteryPoll;
  bool _liveHrAnswered = false;
  bool _liveHrUsesStream = false;
  bool _manualDisconnect = false;

  /// The handshake for the current link, shared by everyone who needs the
  /// ring ready. Cleared when the link drops.
  Future<void>? _sessionSetUp;

  /// The name picked at pairing, which Apple platforms often do not report
  /// on the device itself.
  String? _pendingName;

  RingStatus _status = const RingStatus();

  Stream<RingStatus> get status => _statusController.stream;
  RingStatus get currentStatus => _status;
  Stream<AccelerometerSample> get accelerometer => _accelerometer.stream;
  MetricsRepository get metrics => _metrics;
  bool get isConnected => _client.isConnected;

  void _update(RingStatus next) {
    _status = next;
    if (!_statusController.isClosed) _statusController.add(next);
  }

  // ------------------------------------------------------------- lifecycle

  Future<void> initialize() async {
    final device = await database.getActiveDevice();
    _update(
      _status.copyWith(
        deviceId: device?.deviceId,
        deviceName: device?.name,
        firmwareRevision: device?.firmwareRevision,
        battery: device?.battery,
        batteryReadAt: device?.lastConnectedAt,
        charging: device?.charging ?? false,
      ),
    );
    // Not awaited: waiting for the adapter can take seconds, and the first
    // frame should not wait with it.
    if (device != null) unawaited(_watchPairedRing());
  }

  Stream<List<DiscoveredRing>> scan() => _client.scan();

  /// Pairs with [device] and waits until it is ready for commands.
  Future<void> connect(BluetoothDevice device, {String? name}) async {
    _manualDisconnect = false;
    _watchRetry?.cancel();
    _pendingName = name;
    _update(_status.copyWith(clearError: true));
    try {
      await _client.connect(device);
      // Returning before the handshake would let the caller start a sync
      // against a ring whose clock has not been set.
      await _ensureSessionSetUp();
    } on Exception catch (error) {
      _update(_status.copyWith(errorMessage: _describe(error)));
      rethrow;
    }
  }

  /// Resumes the standing connection after a manual disconnect.
  Future<void> reconnect() async {
    _manualDisconnect = false;
    await _watchPairedRing();
  }

  /// Makes sure the paired ring is being looked for, unless the user
  /// disconnected it on purpose.
  Future<void> ensureConnected() async {
    if (!_status.isPaired || _manualDisconnect) return;
    if (_client.isConnected) return;
    await _watchPairedRing();
  }

  /// Hands the paired ring to the operating system's auto-connect.
  ///
  /// This replaces a timer that retried a 20-second direct connect with
  /// back-off. That loop spent most of its life between attempts, showing
  /// "Not connected" and the last failure in red, which invited pressing
  /// Connect on every launch; a direct connect to a ring that had not
  /// started advertising yet simply timed out. A pending OS connection has no
  /// timeout and completes the moment the ring is in range. The only retry
  /// left is for arming itself — Bluetooth off, or permission not yet given.
  Future<void> _watchPairedRing() async {
    if (_manualDisconnect || !_status.isPaired) return;
    _watchRetry?.cancel();
    final saved = await database.getActiveDevice();
    if (saved == null) return;
    try {
      await _client.ensureBluetoothReady();
      await _client.watch(BluetoothDevice.fromId(saved.deviceId));
      _update(_status.copyWith(clearError: true));
    } on Exception catch (error) {
      // Logged as well as surfaced: the status field shows the user one
      // sentence, which is right for them and useless for working out why a
      // particular ring will not come back.
      debugPrint('Watching ${saved.deviceId} failed: $error');
      _update(_status.copyWith(errorMessage: _describe(error)));
      _watchRetry = Timer(const Duration(seconds: 15), () {
        unawaited(_watchPairedRing());
      });
    }
  }

  Future<void> _ensureSessionSetUp() => _sessionSetUp ??= _setUpSession();

  /// Runs once per link: records the ring, performs the handshake, then
  /// catches up.
  Future<void> _setUpSession() async {
    final device = _client.device;
    if (device == null) return;
    final id = device.remoteId.str;
    final name = _pendingName ??
        (_status.deviceId == id ? _status.deviceName : null) ??
        device.platformName;
    _pendingName = null;

    try {
      await database.savePairedDevice(
        deviceId: id,
        name: name,
        firmwareRevision: _client.firmwareRevision,
        hardwareRevision: _client.hardwareRevision,
      );
    } on Exception catch (error) {
      debugPrint('Saving paired ring failed: $error');
    }
    _update(
      _status.copyWith(
        deviceId: id,
        deviceName: name,
        firmwareRevision: _client.firmwareRevision,
        supportsBigData: _client.supportsBigData,
        clearError: true,
      ),
    );
    await _handshake();
    // Reconnecting is not the same as catching up. Without this, a link the
    // OS restored would sit showing yesterday's numbers until the user pulled
    // to refresh. The debounced refresh keeps it out of the handshake itself
    // and yields to a sync someone else has already started.
    _scheduleQuickRefresh();
  }

  /// Waits for the paired ring to be connected and handshaken.
  Future<bool> _waitForSession(Duration timeout) async {
    if (!_client.isConnected) {
      try {
        await _client.connectionState
            .firstWhere((state) => state == RingConnectionState.connected)
            .timeout(timeout);
      } on TimeoutException {
        return false;
      }
    }
    await _ensureSessionSetUp();
    return _client.isConnected;
  }

  /// Everything that must happen before history is trustworthy.
  ///
  /// The clock goes first: every historical response the ring sends is dated
  /// against its own clock, so reading history from a drifted ring files whole
  /// days under the wrong date.
  Future<void> _handshake() async {
    final profile = await database.getUserProfile();
    try {
      // A live measurement started in a previous run outlives the app: the
      // ring keeps its sensor lit until it is told to stop, and a crash or a
      // force-quit never sends that stop. Clearing both sessions on every
      // connect is the only place that reliably catches an orphaned one.
      await _client.sendV1(ColmiCommands.stopRealtimeHeartRate());
      await _client.sendV1(
        ColmiCommands.stopManualMeasurement(ColmiRealtimeReading.spO2),
      );

      await _client.sendV1(ColmiCommands.setDateTime(DateTime.now()));
      await _client.sendV1(ColmiCommands.packetSize());
      await _client.sendV1(ColmiCommands.userProfile(profile));
      await _client.sendV1(
        ColmiCommands.setGoals(stepGoal: profile.stepGoal),
      );
      await _client.sendV1(ColmiCommands.phoneName('Colmi Portal'));

      // Read the ring's real sensor configuration rather than assuming it.
      await _client.sendV1(ColmiCommands.readAutoHeartRateInterval());
      await _client.sendV1(ColmiCommands.readAutoSpO2());
      await _client.sendV1(ColmiCommands.readAutoStress());
      await _client.sendV1(ColmiCommands.readAutoHrv());
      await _client.sendV1(ColmiCommands.readAutoTemperature());
      await _client.sendV1(ColmiCommands.readGoals());
      await _client.sendV1(ColmiCommands.battery());

      if (_client.supportsBigData) {
        await _client.sendV2(ColmiCommands.readAlarms());
      }
    } on Exception catch (error) {
      debugPrint('Handshake incomplete: $error');
    }
    _startBatteryPolling();
  }

  /// Ask the ring what its charge is, repeatedly.
  ///
  /// The handshake asked exactly once per connection and nothing asked again,
  /// so a session that stayed connected showed the charge it had on connect
  /// for as long as it lasted — which reads as a battery that never moves.
  /// The ring does not push level changes reliably, so this polls.
  void _startBatteryPolling() {
    _batteryPoll?.cancel();
    _batteryPoll = Timer.periodic(const Duration(minutes: 5), (_) {
      if (!_client.isConnected || _sync.isRunning) return;
      unawaited(
        _client.sendV1(ColmiCommands.battery()).catchError((Object error) {
          debugPrint('Battery poll failed: $error');
        }),
      );
    });
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _watchRetry?.cancel();
    _batteryPoll?.cancel();
    _liveKeepAlive?.cancel();
    await _client.disconnect();
  }

  Future<void> forgetRing() async {
    final id = _status.deviceId;
    await disconnect();
    if (id != null) await database.forgetDevice(id);
    _update(const RingStatus());
  }

  // ------------------------------------------------------------------ sync

  Future<void> syncNow({int? backfillDays}) async {
    if (!_client.isConnected) {
      if (!_status.isPaired) return;
      _manualDisconnect = false;
      unawaited(_watchPairedRing());
      final reconnected = await _waitForSession(const Duration(seconds: 15));
      if (!reconnected) {
        _update(
          _status.copyWith(
            errorMessage: "Couldn't reach your ring. Bring it closer and "
                'try again.',
          ),
        );
        return;
      }
    }
    final prefs = await database.getPreferences();
    await _sync.run(backfillDays: backfillDays ?? prefs.backfillDays);
  }

  /// Reconnects and pulls today's data when the app returns to the foreground.
  Future<void> onAppResumed() async {
    if (_sync.isRunning) return;
    await ensureConnected();
    if (_client.isConnected) {
      await _ensureSessionSetUp();
      await syncNow(backfillDays: 1);
    }
    // Also the retry point. A sync that times out reports an error and no
    // finish time, so it never reaches [_afterSyncCompleted] — without this,
    // a flaky ring would quietly stop anything downstream from ever catching
    // up, even though the data it did deliver was stored.
    await _notifySettled();
  }

  /// Called when the app leaves the foreground. A live measurement must not
  /// outlive the session that started it — the ring has no idle timeout and
  /// would keep its sensor lit until the next connect.
  Future<void> onAppPaused() async {
    if (!_status.liveHeartRateActive && !_status.liveSpO2Active) return;
    await stopLiveHeartRate();
    await stopSpO2Measurement();
  }

  void _scheduleQuickRefresh() {
    if (_sync.isRunning || _status.liveHeartRateActive) return;
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(seconds: 4), () {
      if (_sync.isRunning || !_client.isConnected) return;
      unawaited(syncNow(backfillDays: 0));
    });
  }

  Future<void> _persistDetectedWorkouts() async {
    final prefs = await database.getPreferences();
    final days = prefs.backfillDays.clamp(0, 14);
    final today = startOfDay(DateTime.now());
    for (var offset = 0; offset <= days; offset++) {
      final day = today.subtract(Duration(days: offset));
      final metrics = await _metrics.metricsFor(day);
      final detected = _workoutDetector.detect(
        metrics.activityIntervals,
        heartRate: metrics.heartRateSamples,
      );
      await database.replaceWorkoutsForDay(day, detected);
    }
  }

  // ----------------------------------------------------------- live session

  Future<void> startLiveHeartRate() async {
    if (_sync.isRunning) {
      throw const RingException(
        'Wait for the current sync to finish, then try again.',
      );
    }
    if (!_client.isConnected) {
      throw const RingException('The ring is not connected.');
    }
    if (_status.liveSpO2Active) {
      await stopSpO2Measurement();
    }

    _liveHrPacketCount = 0;
    _liveHrAnswered = false;
    _liveHrUsesStream = false;

    // 0x69 with [heartRate, start] is the documented real-time request, and
    // the one the reference web client uses successfully against this ring
    // family. The ring then pushes readings on its own — nothing needs to
    // poll it. This used to ask on the 0x1E stream instead, which the ring
    // never answered, so the screen sat on "Searching for pulse…" forever.
    await _client.sendV1(
      ColmiCommands.startManualMeasurement(ColmiRealtimeReading.heartRate),
    );
    _update(
      _status.copyWith(
        liveHeartRateActive: true,
        liveHeartRateMessage: 'Searching for pulse…',
      ),
    );

    // Some firmware really does answer only on 0x1E. Rather than bet the
    // feature on one command, ask for the stream too if the documented path
    // has said nothing — a duplicate request costs one packet, and a silent
    // measurement costs the user the whole screen.
    _liveHrFallback?.cancel();
    _liveHrFallback = Timer(const Duration(seconds: 6), () async {
      if (_liveHrAnswered || !_status.liveHeartRateActive) return;
      if (!_client.isConnected) return;
      try {
        await _client.sendV1(ColmiCommands.startRealtimeHeartRate());
      } on Exception catch (error) {
        debugPrint('Live heart rate stream fallback failed: $error');
      }
    });

    _liveKeepAlive?.cancel();
    _liveKeepAlive = Timer.periodic(
      const Duration(seconds: 25),
      (_) async {
        if (!_status.liveHeartRateActive || !_client.isConnected) return;
        try {
          await _client.sendV1(
            ColmiCommands.continueManualMeasurement(
              ColmiRealtimeReading.heartRate,
            ),
          );
          if (_liveHrUsesStream) {
            await _client.sendV1(ColmiCommands.continueRealtimeHeartRate());
          }
        } on Exception catch (error) {
          debugPrint('Live heart rate keep-alive failed: $error');
        }
      },
    );
  }

  Future<void> stopLiveHeartRate() async {
    _liveKeepAlive?.cancel();
    _liveKeepAlive = null;
    _liveHrFallback?.cancel();
    _liveHrFallback = null;
    _liveHrPacketCount = 0;
    _liveHrAnswered = false;
    _liveHrUsesStream = false;
    if (_client.isConnected) {
      // Stop both paths. Whichever one the ring accepted has to be told to
      // stop or its sensor stays lit, and a stop for a session that never
      // started is ignored.
      await _client.sendV1(
        ColmiCommands.stopManualMeasurement(ColmiRealtimeReading.heartRate),
      );
      await _client.sendV1(ColmiCommands.stopRealtimeHeartRate());
    }
    _update(
      _status.copyWith(
        liveHeartRateActive: false,
        clearLiveHeartRateMessage: true,
      ),
    );
  }

  Future<void> startSpO2Measurement() async {
    await _client.sendV1(
      ColmiCommands.startManualMeasurement(ColmiRealtimeReading.spO2),
    );
    _update(_status.copyWith(liveSpO2Active: true));
  }

  Future<void> stopSpO2Measurement() async {
    if (_client.isConnected) {
      await _client.sendV1(
        ColmiCommands.stopManualMeasurement(ColmiRealtimeReading.spO2),
      );
    }
    _update(_status.copyWith(liveSpO2Active: false));
  }

  Future<void> startRawSensor() async {
    await _client.sendV1(ColmiCommands.startRawSensor());
    _update(_status.copyWith(rawSensorActive: true));
  }

  Future<void> stopRawSensor() async {
    if (_client.isConnected) {
      await _client.sendV1(ColmiCommands.stopRawSensor());
    }
    _update(_status.copyWith(rawSensorActive: false));
  }

  // ---------------------------------------------------------- ring controls

  Future<void> findRing() =>
      _client.sendV1(ColmiCommands.findDevice());

  Future<void> powerOffRing() =>
      _client.sendV1(ColmiCommands.powerOff());

  Future<void> factoryResetRing() =>
      _client.sendV1(ColmiCommands.factoryReset());

  Future<void> pushNotification(String title, String body) =>
      _client.sendV1(ColmiCommands.pushNotification(title, body));

  Future<void> setHeartRateInterval(int minutes) async {
    await _client.sendV1(ColmiCommands.setAutoHeartRateInterval(minutes));
    _update(
      _status.copyWith(
        sensors: _status.sensors.mergedWith(
          RingSensorSettings(heartRateIntervalMinutes: minutes),
        ),
      ),
    );
  }

  Future<void> setAutoSpO2(bool enabled) async {
    await _client.sendV1(ColmiCommands.setAutoSpO2(enabled));
    _update(
      _status.copyWith(
        sensors:
            _status.sensors.mergedWith(RingSensorSettings(spO2Enabled: enabled)),
      ),
    );
  }

  Future<void> setAutoStress(bool enabled) async {
    await _client.sendV1(ColmiCommands.setAutoStress(enabled));
    _update(
      _status.copyWith(
        sensors: _status.sensors
            .mergedWith(RingSensorSettings(stressEnabled: enabled)),
      ),
    );
  }

  Future<void> setAutoHrv(bool enabled) async {
    await _client.sendV1(ColmiCommands.setAutoHrv(enabled));
    _update(
      _status.copyWith(
        sensors:
            _status.sensors.mergedWith(RingSensorSettings(hrvEnabled: enabled)),
      ),
    );
  }

  Future<void> setAutoTemperature(bool enabled) async {
    await _client.sendV1(ColmiCommands.setAutoTemperature(enabled));
    _update(
      _status.copyWith(
        sensors: _status.sensors
            .mergedWith(RingSensorSettings(temperatureEnabled: enabled)),
      ),
    );
  }

  Future<void> saveAlarmsToRing(List<RingAlarm> alarms) async {
    await database.replaceAlarms(alarms);
    if (_client.supportsBigData && _client.isConnected) {
      await _client.sendV2(ColmiCommands.writeAlarms(alarms));
    }
  }

  Future<void> pushProfileToRing() async {
    final profile = await database.getUserProfile();
    if (!_client.isConnected) return;
    await _client.sendV1(ColmiCommands.userProfile(profile));
    await _client.sendV1(ColmiCommands.setGoals(stepGoal: profile.stepGoal));
  }

  // --------------------------------------------------------------- scoring

  /// Recomputes today's three scores from stored samples and persists them
  /// along with their contributor breakdown.
  Future<void> recomputeScores({DateTime? date}) async {
    final day = startOfDay(date ?? DateTime.now());
    final profile = await database.getUserProfile();
    final history = await _metrics.history(days: 15, endingAt: day);
    if (history.isEmpty) return;

    final today = history.first;
    final yesterday = history.length > 1 ? history[1] : null;
    final baselines = _baselines.computeAll(history, excluding: day);
    final nights = _baselines.nightsRecorded(history);

    final sleep = _scores.sleepScore(
      today: today,
      baselines: baselines,
      profile: profile,
      nightsRecorded: nights,
    );
    final readiness = _scores.readinessScore(
      today: today,
      yesterday: yesterday,
      recent: history.skip(1).toList(),
      baselines: baselines,
      profile: profile,
      sleep: sleep,
      nightsRecorded: nights,
    );
    final activity = _scores.activityScore(
      today: today,
      recent: history.skip(1).toList(),
      profile: profile,
    );

    await database.saveScore(sleep);
    await database.saveScore(readiness);
    await database.saveScore(activity);
  }

  Future<Map<String, MetricBaseline>> baselinesFor(DateTime date) async {
    final history = await _metrics.history(days: 15, endingAt: date);
    return _baselines.computeAll(history, excluding: startOfDay(date));
  }

  // ------------------------------------------------------------- SyncSink

  @override
  Future<void> saveHeartRate(List<HeartRateSample> samples) =>
      database.upsertHeartRateSamples(samples);

  @override
  Future<void> saveSpO2(List<SpO2Sample> samples) =>
      database.upsertSpO2Samples(samples);

  @override
  Future<void> saveHrv(List<HrvSample> samples) =>
      database.upsertHrvSamples(samples);

  @override
  Future<void> saveStress(List<StressSample> samples) =>
      database.upsertStressSamples(samples);

  @override
  Future<void> saveTemperature(List<TemperatureSample> samples) =>
      database.upsertTemperatureSamples(samples);

  @override
  Future<void> saveActivity(List<ActivityInterval> intervals) =>
      database.upsertActivityIntervals(intervals);

  @override
  Future<void> saveSleep(List<SleepSession> sessions) =>
      database.upsertSleepSessions(sessions);

  @override
  Future<void> saveAlarms(List<RingAlarm> alarms) =>
      database.replaceAlarms(alarms);

  @override
  Future<void> markStreamSynced(MetricStream stream, DateTime at) =>
      database.markStreamSynced(stream, at);

  // ------------------------------------------------------- frame handling

  void _handleFrame(ColmiFrame frame) {
    if (frame.isBigData) return;

    switch (frame.command) {
      case ColmiCommand.battery:
        final reading = _parsers.battery(frame.raw);
        if (reading != null) _applyLive(reading);
      case ColmiCommand.manualHeartRate:
        final reading = _parsers.manualMeasurement(frame.raw);
        if (reading != null) {
          _applyLive(reading);
          if (reading.heartRate != null) {
            _liveHrAnswered = true;
            // A running measurement is shown, not filed. The sensor hunts
            // for the pulse before it locks on, and those first seconds
            // scatter across the whole plausible range — 406 stored samples
            // spread evenly from 35 to 219 bpm, which is not a heart rate,
            // it is a sensor settling. Recording every packet buried twenty
            // real logged readings under four hundred guesses and put noise
            // where resting heart rate is calculated. Only the settled
            // figure at the end of a session is written, via
            // [recordMeasuredHeartRate].
            if (!_status.liveHeartRateActive) {
              _persistLiveHeartRate(reading, HeartRateSource.manual);
            } else {
              _update(_status.copyWith(clearLiveHeartRateMessage: true));
            }
          }
        } else if (_status.liveHeartRateActive &&
            frame.raw[1] == ColmiRealtimeReading.heartRate) {
          final errorCode = frame.raw[2] & 0xff;
          // Same two candidate slots the parser uses, so the message agrees
          // with what the parser actually saw.
          final value = (frame.raw[3] & 0xff) != 0
              ? frame.raw[3] & 0xff
              : frame.raw[6] & 0xff;
          // Once a pulse has been found, a packet carrying no value is a
          // gap in the signal, not a restart. Saying "searching" underneath
          // a number that is still on screen just contradicts it.
          final searching = value == 0;
          if (!(searching && errorCode == 0 && _liveHrAnswered)) {
            _update(
              _status.copyWith(
                liveHeartRateMessage: errorCode != 0
                    ? 'Could not read pulse — adjust the ring'
                    : searching
                        ? 'Searching for pulse…'
                        : 'Reading out of range — keep still',
              ),
            );
          }
        }
      case ColmiCommand.realtimeHeartRate:
        if (_status.liveHeartRateActive) {
          _liveHrPacketCount = (_liveHrPacketCount + 1) % 30;
          if (_liveHrPacketCount == 0) {
            unawaited(_client.sendV1(ColmiCommands.continueRealtimeHeartRate()));
          }
        }
        final streamReading = _parsers.realtimeHeartRate(frame.raw);
        if (streamReading != null) {
          _liveHrAnswered = true;
          _liveHrUsesStream = true;
          _applyLive(streamReading);
          _update(_status.copyWith(clearLiveHeartRateMessage: true));
        } else if (_status.liveHeartRateActive) {
          final subcommand = frame.raw[1] & 0xff;
          if (subcommand == 0 || subcommand <= 3) {
            _update(
              _status.copyWith(liveHeartRateMessage: 'Searching for pulse…'),
            );
          }
        }
      case ColmiCommand.notification:
        final notification = _parsers.deviceNotification(frame.raw);
        if (notification == null) break;
        if (notification.reading != null) {
          _applyLive(notification.reading!);
          final hr = notification.reading!.heartRate;
          if (hr != null) {
            _persistLiveHeartRate(
              notification.reading!,
              HeartRateSource.log,
            );
          }
        }
        if (notification.refreshHeartRate ||
            notification.refreshActivity ||
            notification.refreshSpO2) {
          _scheduleQuickRefresh();
        }
      case ColmiCommand.rawSensor:
        final sample = _parsers.accelerometer(frame.raw);
        if (sample != null && !_accelerometer.isClosed) {
          _accelerometer.add(sample);
        }
      case ColmiCommand.autoHeartRatePref:
        _applySensors(_parsers.heartRateInterval(frame.raw));
      case ColmiCommand.autoSpO2Pref:
        _applySensors(_parsers.spO2Setting(frame.raw));
      case ColmiCommand.autoStressPref:
        _applySensors(_parsers.stressSetting(frame.raw));
      case ColmiCommand.autoHrvPref:
        _applySensors(_parsers.hrvSetting(frame.raw));
      case ColmiCommand.autoTemperaturePref:
        _applySensors(_parsers.temperatureSetting(frame.raw));
      case ColmiCommand.goals:
        _applySensors(_parsers.goals(frame.raw));
    }
  }

  void _applyLive(LiveReading reading) {
    final merged = _status.live?.mergedWith(reading) ?? reading;
    _update(
      _status.copyWith(
        live: merged,
        battery: merged.battery,
        batteryReadAt: reading.battery != null ? reading.timestamp : null,
        charging: merged.charging ?? _status.charging,
      ),
    );
    final deviceId = _status.deviceId;
    if (reading.battery != null && deviceId != null) {
      unawaited(
        database.updateDeviceBattery(
          deviceId: deviceId,
          battery: reading.battery!,
          charging: reading.charging ?? false,
        ),
      );
    }
  }

  void _applySensors(RingSensorSettings? settings) {
    if (settings == null) return;
    _update(_status.copyWith(sensors: _status.sensors.mergedWith(settings)));
  }

  /// Files the settled result of a measurement session.
  ///
  /// One row per measurement rather than one per packet: this is the number
  /// the user was actually shown, and the only one the session justifies.
  Future<void> recordMeasuredHeartRate(int bpm) async {
    if (bpm < ColmiLimits.minPlausibleBpm ||
        bpm > ColmiLimits.maxPlausibleBpm) {
      return;
    }
    await database.upsertHeartRateSamples([
      HeartRateSample(
        timestamp: DateTime.now(),
        bpm: bpm,
        source: HeartRateSource.manual,
      ),
    ]);
  }

  void _persistLiveHeartRate(LiveReading reading, HeartRateSource source) {
    final bpm = reading.heartRate;
    if (bpm == null) return;
    unawaited(
      database.upsertHeartRateSamples([
        HeartRateSample(
          timestamp: reading.timestamp,
          bpm: bpm,
          source: source,
        ),
      ]),
    );
  }

  String _describe(Object error) {
    if (error is RingException) return error.message;
    return 'Something went wrong talking to your ring: $error';
  }

  Future<void> dispose() async {
    _liveKeepAlive?.cancel();
    _liveHrFallback?.cancel();
    _batteryPoll?.cancel();
    _refreshDebounce?.cancel();
    _watchRetry?.cancel();
    await _connectionSubscription?.cancel();
    await _frameSubscription?.cancel();
    await _syncSubscription?.cancel();
    await _sync.dispose();
    await _client.dispose();
    await _statusController.close();
    await _accelerometer.close();
  }
}
