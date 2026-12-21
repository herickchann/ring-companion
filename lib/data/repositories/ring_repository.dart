import 'package:ring_companion/data/repositories/recovery_repository.dart';
import 'package:ring_companion/domain/services/movement_goal_service.dart';
import 'dart:async';
import 'package:drift/drift.dart' show Value;

import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/platform/background_link.dart';
import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:ring_companion/data/colmi/colmi_commands.dart';
import 'package:ring_companion/data/colmi/colmi_constants.dart';
import 'package:ring_companion/data/colmi/colmi_frames.dart';
import 'package:ring_companion/data/colmi/debug_trace.dart';
import 'package:ring_companion/data/colmi/parsers/live_parsers.dart';
import 'package:ring_companion/data/colmi/colmi_ota_engine.dart';
import 'package:ring_companion/data/colmi/colmi_sync_engine.dart';
import 'package:ring_companion/data/colmi/ring_clock.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/metrics_repository.dart';
import 'package:ring_companion/data/repositories/workout_repository.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/day_tag.dart';
import 'package:ring_companion/domain/models/ring_alarm.dart';
import 'package:ring_companion/domain/models/ring_finish.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/services/baseline_engine.dart';
import 'package:ring_companion/domain/services/score_engine.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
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
    BackgroundLink backgroundLink = const BackgroundLink(),
    this.onDataSettled,
    Timer Function(Duration, void Function())? recoveryTimer,
  }) : _recoveryTimer = recoveryTimer ?? Timer.new,
       _client = client ?? ColmiBleClient(),
       // ignore: prefer_initializing_formals
       _backgroundLink = backgroundLink,
       _scores = scoreEngine,
       _baselines = baselineEngine {
    _metrics = MetricsRepository(database);
    _workouts = WorkoutRepository(
      database: database,
      metrics: _metrics,
      detector: workoutDetector,
      restingHeartRate: _usableRestingHeartRate,
      beginLiveCapture: _beginWorkoutCapture,
      endLiveCapture: _endWorkoutCapture,
      syncRing: () => syncNow(backfillDays: 0),
    );
    _sync = ColmiSyncEngine(
      client: _client,
      sink: this,
      hasSensor: _reportsSensor,
    );
    _ota = ColmiOtaEngine(client: _client);

    _connectionSubscription = _client.connectionState.listen((state) {
      _update(
        _status.copyWith(
          connection: state,
          // A link that comes up and fails to settle is still the same wait.
          searchingSince: state == RingConnectionState.reconnecting
              ? _status.searchingSince ?? DateTime.now()
              : null,
          clearSearchingSince:
              state == RingConnectionState.connected ||
              state == RingConnectionState.disconnected,
          supportsBigData: _client.supportsBigData,
        ),
      );
      switch (state) {
        case RingConnectionState.connected:
          _watchRetry?.cancel();
          _recoveryAttempt = 0;
          // Fires for every link-up, including the ones the operating system
          // re-establishes on its own — which is exactly when nobody else
          // would think to set the clock or catch up on history.
          unawaited(
            _ensureSessionSetUp().catchError((Object error) {
              _update(_status.copyWith(errorMessage: _describe(error)));
            }),
          );
        case RingConnectionState.disconnected ||
            RingConnectionState.reconnecting:
          _sessionSetUp = null;
          _sync.cancel();
          _refreshDebounce?.cancel();
          _liveKeepAlive?.cancel();
          _liveHrFallback?.cancel();
          _batteryPoll?.cancel();
          _update(
            _status.copyWith(
              liveHeartRateActive: false,
              liveSpO2Active: false,
              rawSensorActive: false,
            ),
          );
          _scheduleWatchRecovery();
        case RingConnectionState.connecting || RingConnectionState.scanning:
          break;
      }
    });

    _frameSubscription = _client.frames.listen(_handleFrame);
    // The switch in Settings only saves a preference; this is what acts on it.
    _keepConnectedSubscription = database
        .watchPreferences()
        .map((prefs) => prefs.keepConnectedInBackground)
        .distinct()
        .listen((_) => unawaited(_syncBackgroundLink()));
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
        unawaited(
          _afterSyncCompleted().catchError((Object error) {
            _update(
              _status.copyWith(
                errorMessage:
                    'Your readings were saved, but insights could not be updated. Sync again to retry.',
              ),
            );
            debugPrint('Updating insights failed: $error');
          }),
        );
      }
    });
  }

  Future<void> _afterSyncCompleted() async {
    await _persistDetectedWorkouts();
    await recomputeScores();
    _update(_status.copyWith(dataRevision: _status.dataRevision + 1));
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
  final BackgroundLink _backgroundLink;
  final ScoreEngine _scores;
  final BaselineEngine _baselines;
  late final WorkoutRepository _workouts;
  late final MetricsRepository _metrics;
  late final ColmiSyncEngine _sync;
  late final ColmiOtaEngine _ota;

  final _statusController = StreamController<RingStatus>.broadcast();
  final _accelerometer = StreamController<AccelerometerSample>.broadcast();
  final _parsers = const LivePacketParsers();

  StreamSubscription<RingConnectionState>? _connectionSubscription;
  StreamSubscription<ColmiFrame>? _frameSubscription;
  StreamSubscription<SyncProgress>? _syncSubscription;
  StreamSubscription<bool>? _keepConnectedSubscription;
  Timer? _liveKeepAlive;
  Timer? _refreshDebounce;
  final Timer Function(Duration, void Function()) _recoveryTimer;
  Timer? _watchRetry;
  int _liveHrPacketCount = 0;
  Timer? _liveHrFallback;
  Timer? _batteryPoll;
  bool _liveHrAnswered = false;
  bool _liveHrUsesStream = false;
  bool _manualDisconnect = false;
  bool _disposed = false;
  bool _appInBackground = false;
  int _recoveryAttempt = 0;
  Future<void>? _watchInFlight;

  /// Set while a pairing attempt owns the link, so that recovery of the ring
  /// already on record does not take it back halfway through.
  bool _pairing = false;

  /// Set while firmware is being written. Everything else that talks to the
  /// ring stands down for the duration: a battery poll or a history request
  /// landing between two firmware blocks is how an upload is lost.
  bool _firmwareUpdateActive = false;

  /// The handshake for the current link, shared by everyone who needs the
  /// ring ready. Cleared when the link drops.
  Future<void>? _sessionSetUp;

  /// The name picked at pairing, which Apple platforms often do not report
  /// on the device itself.
  String? _pendingName;

  RingStatus _status = const RingStatus();

  Stream<RingStatus> get status async* {
    yield _status;
    yield* _statusController.stream;
  }

  RingStatus get currentStatus => _status;
  Stream<AccelerometerSample> get accelerometer => _accelerometer.stream;
  MetricsRepository get metrics => _metrics;

  /// Finds, names and records workouts. See [WorkoutRepository].
  WorkoutRepository get workouts => _workouts;
  ColmiOtaEngine get firmwareUpdates => _ota;
  bool get isConnected => _client.isConnected;

  void _update(RingStatus next) {
    if (_disposed) return;
    final previous = _status;
    _status = next;
    if (!_statusController.isClosed) _statusController.add(next);
    // Live sensor frames can arrive many times per second. Only the fields
    // visible in the notification cross the platform channel.
    if (previous.connection != next.connection ||
        previous.battery != next.battery ||
        previous.batteryReadAt != next.batteryReadAt ||
        previous.charging != next.charging) {
      unawaited(_backgroundLink.update(next));
    }
  }

  // ------------------------------------------------------------- lifecycle

  Future<void> initialize() async {
    final device = await database.getActiveDevice();
    _manualDisconnect = (await database.getPreferences()).connectionPaused;
    _update(
      _status.copyWith(
        deviceId: device?.deviceId,
        deviceName: device?.name,
        firmwareRevision: device?.firmwareRevision,
        hardwareRevision: device?.hardwareRevision,
        finish: RingFinish.fromName(device?.finish),
        battery: device?.battery,
        batteryReadAt: device?.batteryReadAt,
        charging: device?.charging ?? false,
      ),
    );
    await _workouts.restore();
    // Not awaited: waiting for the adapter can take seconds, and the first
    // frame should not wait with it.
    if (device != null) unawaited(_watchPairedRing());
  }

  Stream<List<DiscoveredRing>> scan() => _client.scan();

  /// Records the finish the user picked for the paired ring.
  ///
  /// Purely cosmetic — it changes what the drawn ring is made of and nothing
  /// else — but it is the user's answer to a question the hardware cannot
  /// answer, so it is stored rather than guessed at again next launch.
  Future<void> setFinish(RingFinish finish) async {
    final id = _status.deviceId;
    if (id == null) return;
    _update(_status.copyWith(finish: finish));
    try {
      await database.updateDeviceFinish(deviceId: id, finish: finish.name);
    } on Exception catch (error) {
      debugPrint('Saving ring finish failed: $error');
    }
  }

  /// Pairs with [device] and waits until it is ready for commands.
  Future<void> connect(BluetoothDevice device, {String? name}) async {
    _pairing = true;
    _watchRetry?.cancel();
    _pendingName = name != null && name.isNotEmpty ? name : null;
    _update(_status.copyWith(clearError: true));
    try {
      await _client.connect(device);
      _manualDisconnect = false;
      await database.savePreferences(
        const PreferencesCompanion(connectionPaused: Value(false)),
      );
      // Returning before the handshake would let the caller start a sync
      // against a ring whose clock has not been set.
      await _ensureSessionSetUp();
      await _syncBackgroundLink();
    } on Exception catch (error) {
      _update(_status.copyWith(errorMessage: _describe(error)));
      rethrow;
    } finally {
      _pairing = false;
      _pendingName = null;
      // After a failed attempt, go back to looking for the ring on record.
      _scheduleWatchRecovery();
    }
  }

  /// Resumes the standing connection after a manual disconnect.
  Future<void> reconnect() async {
    _watchRetry?.cancel();
    _recoveryAttempt = 0;
    _manualDisconnect = false;
    await database.savePreferences(
      const PreferencesCompanion(connectionPaused: Value(false)),
    );
    await _watchPairedRing();
  }

  /// Makes sure the paired ring is being looked for, unless the user
  /// disconnected it on purpose.
  Future<void> ensureConnected() async {
    if (!_status.isPaired || _manualDisconnect) return;
    if (_client.isConnected || (_watchRetry?.isActive ?? false)) {
      return;
    }
    await _watchPairedRing();
  }

  /// OS auto-connect remains the primary connection mechanism. Sparse checks
  /// only re-arm a missing watch; they never cancel a healthy pending request.
  Future<void> _watchPairedRing() => _watchInFlight ??= _armPairedRing()
      .whenComplete(() => _watchInFlight = null);

  Future<void> _armPairedRing() async {
    if (_disposed ||
        _pairing ||
        _manualDisconnect ||
        !_status.isPaired ||
        _client.isConnected ||
        _firmwareUpdateActive) {
      return;
    }
    _watchRetry?.cancel();
    try {
      final saved = await database.getActiveDevice();
      if (saved == null || saved.deviceId != _status.deviceId) return;
      await _client.ensureBluetoothReady();
      if (_disposed ||
          _pairing ||
          _manualDisconnect ||
          saved.deviceId != _status.deviceId) {
        return;
      }
      await _client.watch(BluetoothDevice.fromId(saved.deviceId));
      _update(_status.copyWith(clearError: true));
      unawaited(_syncBackgroundLink());
    } on Exception catch (error) {
      // Logged as well as surfaced: the status field shows the user one
      // sentence, which is right for them and useless for working out why a
      // particular ring will not come back.
      debugPrint('Watching paired ring failed: $error');
      _update(_status.copyWith(errorMessage: _describe(error)));
    }
    _scheduleWatchRecovery();
  }

  void _scheduleWatchRecovery() {
    if (_disposed ||
        _pairing ||
        _manualDisconnect ||
        !_status.isPaired ||
        _client.isConnected ||
        _firmwareUpdateActive ||
        (_watchRetry?.isActive ?? false)) {
      return;
    }
    final seconds = (15 * (1 << _recoveryAttempt)).clamp(
      _appInBackground ? 60 : 15,
      300,
    );
    _recoveryAttempt = (_recoveryAttempt + 1).clamp(0, 5);
    _watchRetry = _recoveryTimer(Duration(seconds: seconds), () {
      _watchRetry = null;
      unawaited(_watchPairedRing());
    });
  }

  /// Starts or stops the foreground service to match whether a ring is wanted.
  ///
  /// Wanted means paired, not disconnected on purpose, and not switched off in
  /// Settings. The service is the only thing that keeps the link alive with
  /// the app closed, and it costs a standing notification, so it runs exactly
  /// as long as there is something to keep.
  Future<void> _syncBackgroundLink() async {
    if (!BackgroundLink.isSupported) return;
    try {
      final prefs = await database.getPreferences();
      final wanted =
          prefs.keepConnectedInBackground &&
          _status.isPaired &&
          !_manualDisconnect;
      if (wanted) {
        await _backgroundLink.update(_status);
        if (_disposed) return;
        await _backgroundLink.start();
      } else {
        await _backgroundLink.stop();
      }
    } on Exception catch (error) {
      debugPrint('Syncing the background link failed: $error');
    }
  }

  Future<void> _ensureSessionSetUp() => _sessionSetUp ??= _setUpSession();

  /// Runs once per link: records the ring, performs the handshake, then
  /// catches up.
  Future<void> _setUpSession() async {
    final device = _client.device;
    if (device == null) return;
    final id = device.remoteId.str;
    final name =
        _pendingName ??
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
    final current = _status.deviceId == id
        ? _status
        : await _freshStatusFor(id);
    _update(
      current.copyWith(
        deviceId: id,
        deviceName: name,
        firmwareRevision: _client.firmwareRevision,
        hardwareRevision: _client.hardwareRevision,
        gattServices: _client.serviceUuids,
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

  /// The status to start from when [deviceId] replaces another ring: nothing
  /// read from the previous one, and whatever is on record for this one.
  Future<RingStatus> _freshStatusFor(String deviceId) async {
    final saved = await database.getActiveDevice();
    final known = saved?.deviceId == deviceId ? saved : null;
    return RingStatus(
      dataRevision: _status.dataRevision,
      connection: _status.connection,
      sync: _status.sync,
      finish: RingFinish.fromName(known?.finish),
      battery: known?.battery,
      batteryReadAt: known?.batteryReadAt,
      charging: known?.charging ?? false,
    );
  }

  /// Whether the ring answered when asked how [stage]'s sensor is scheduled.
  ///
  /// Models without a sensor leave its setting unanswered, which is what tells
  /// a stream this ring does not have from one that failed to arrive. Streams
  /// with no such setting are common to every model.
  bool _reportsSensor(SyncStage stage) {
    final sensors = _status.sensors;
    return switch (stage) {
      SyncStage.stress => sensors.stressEnabled != null,
      SyncStage.spO2 => sensors.spO2Enabled != null,
      SyncStage.hrv => sensors.hrvEnabled != null,
      SyncStage.temperature => sensors.temperatureEnabled != null,
      SyncStage.activity || SyncStage.heartRate || SyncStage.sleep => true,
    };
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

      await _setRingClock();
      await _client.sendV1(ColmiCommands.packetSize());
      await _client.sendV1(ColmiCommands.userProfile(profile));
      await _client.sendV1(ColmiCommands.setGoals(stepGoal: profile.stepGoal));
      await _client.sendV1(ColmiCommands.phoneName('RingBuddy'));

      // Read the ring's real sensor configuration rather than assuming it.
      await _client.sendV1(ColmiCommands.readAutoHeartRateInterval());
      await _client.sendV1(ColmiCommands.readAutoSpO2());
      await _client.sendV1(ColmiCommands.readAutoStress());
      await _client.sendV1(ColmiCommands.readAutoHrv());
      await _client.sendV1(ColmiCommands.readAutoTemperature());
      await _client.sendV1(ColmiCommands.readGoals());
      await _client.sendV1(ColmiCommands.battery());
    } on Exception {
      _update(
        _status.copyWith(
          errorMessage: 'Ring setup was interrupted. Reconnect to retry.',
        ),
      );
      rethrow;
    }
    _startBatteryPolling();
  }

  /// Sets the ring to the phone's time, keeping a record of each change of
  /// time zone so the log it wrote before the change can still be dated.
  Future<void> _setRingClock() async {
    final key = '${AppDatabase.ringClockPrefix}${_status.deviceId}';
    final now = DateTime.now();
    final previous = RingClock.fromJson(await database.document(key));
    await _client.sendV1(ColmiCommands.setDateTime(now));
    final current = previous.setTo(now);
    if (!identical(current, previous)) {
      await database.putDocument(key, current.toJson(), healthData: false);
    }
    _sync.ringClock = current;
  }

  /// Sparse fallback for rings that do not push battery changes. Ordinary
  /// Dart timers allow device sleep; no wake lock or exact alarm is needed.
  void _startBatteryPolling() {
    _batteryPoll?.cancel();
    _batteryPoll = Timer.periodic(
      Duration(minutes: _appInBackground ? 15 : 5),
      (_) {
        if (!_client.isConnected || _sync.isRunning) return;
        if (_firmwareUpdateActive) return;
        unawaited(
          _client.sendV1(ColmiCommands.battery()).catchError((Object error) {
            debugPrint('Battery poll failed: $error');
          }),
        );
      },
    );
  }

  /// Asks the ring for its charge now, outside the poll's schedule.
  ///
  /// The answer arrives like any other battery frame, so callers watch the
  /// status for it rather than awaiting a value here.
  Future<void> requestBattery() async {
    if (!_client.isConnected || _firmwareUpdateActive) return;
    await _client.sendV1(ColmiCommands.battery());
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _sync.cancel();
    _refreshDebounce?.cancel();
    _liveHrFallback?.cancel();
    await database.savePreferences(
      const PreferencesCompanion(connectionPaused: Value(true)),
    );
    unawaited(_syncBackgroundLink());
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

  // -------------------------------------------------------------- firmware

  /// Asks the ring whether it speaks the firmware-upload protocol.
  ///
  /// No image is offered and nothing is written — this sends the first step
  /// of an upload and listens for the answer. The link is dropped afterwards
  /// because that opened upload has no command to cancel it; the operating
  /// system brings the ring straight back.
  Future<bool> probeFirmwareSupport() async {
    if (!_client.isConnected) {
      throw const RingException('Connect to your ring first.');
    }
    if (_sync.isRunning) {
      throw const RingException('Wait for the sync to finish, then try again.');
    }
    _firmwareUpdateActive = true;
    _refreshDebounce?.cancel();
    try {
      return await _ota.probe();
    } finally {
      _firmwareUpdateActive = false;
      _ota.reset();
      await _bounceLink();
    }
  }

  /// Writes [image] to the ring and restarts it.
  ///
  /// The caller is responsible for having decided that this image belongs to
  /// this ring — see `FirmwareImage`. Nothing below here can tell.
  Future<void> installFirmware(Uint8List image) async {
    if (!_client.isConnected) {
      throw const RingException('Connect to your ring before updating it.');
    }
    if (_sync.isRunning) {
      throw const RingException('Wait for the sync to finish, then try again.');
    }
    _firmwareUpdateActive = true;
    _refreshDebounce?.cancel();
    _batteryPoll?.cancel();
    _liveKeepAlive?.cancel();
    try {
      await _ota.flash(image);
    } finally {
      _firmwareUpdateActive = false;
    }
  }

  /// Drops the radio link without forgetting the ring, so the operating
  /// system reconnects it. The way to clear ring-side state that has no
  /// command to cancel it.
  Future<void> _bounceLink() async {
    final device = _client.device;
    if (device == null) return;
    try {
      await device.disconnect();
    } on Exception catch (error) {
      debugPrint('Bouncing the link failed: $error');
    }
  }

  // ------------------------------------------------------------------ sync

  Future<void> syncNow({int? backfillDays}) async {
    if (_firmwareUpdateActive) return;
    if (!_client.isConnected) {
      if (!_status.isPaired) return;
      _manualDisconnect = false;
      await database.savePreferences(
        const PreferencesCompanion(connectionPaused: Value(false)),
      );
      unawaited(_watchPairedRing());
      final reconnected = await _waitForSession(const Duration(seconds: 15));
      if (!reconnected) {
        _update(
          _status.copyWith(
            errorMessage:
                "Couldn't reach your ring. Bring it closer and "
                'try again.',
          ),
        );
        return;
      }
    }
    if (_status.liveHeartRateActive ||
        _status.liveSpO2Active ||
        _status.rawSensorActive) {
      _update(
        _status.copyWith(
          errorMessage: 'Finish the live measurement before syncing history.',
        ),
      );
      return;
    }
    await _ensureSessionSetUp();
    // The phone can change time zone while the link stays up.
    if (_sync.ringClock.utcOffset != DateTime.now().timeZoneOffset) {
      await _setRingClock();
    }
    final prefs = await database.getPreferences();
    await _sync.run(backfillDays: backfillDays ?? prefs.backfillDays);
  }

  /// Reconnects and pulls today's data when the app returns to the foreground.
  Future<void> onAppResumed() async {
    _appInBackground = false;
    DebugTrace.log('APP foreground');
    if (!_disposed && _client.isConnected) _startBatteryPolling();
    if (_disposed || _manualDisconnect || _sync.isRunning) return;
    await _syncBackgroundLink();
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
    if (_disposed) return;
    _appInBackground = true;
    DebugTrace.log('APP background');
    _refreshDebounce?.cancel();
    if (_client.isConnected) _startBatteryPolling();
    if (_status.rawSensorActive) await stopRawSensor();
    // The one measurement allowed to outlive the screen: a workout the wearer
    // started on purpose, which is ended by them (or by its own time limit)
    // and not by the phone going into a pocket.
    if (_workouts.isRecording) return;
    if (_status.liveHeartRateActive) await stopLiveHeartRate();
    if (_status.liveSpO2Active) await stopSpO2Measurement();
  }

  void _scheduleQuickRefresh() {
    // Resume catches up on history. Repeated out-of-range reconnects while
    // pocketed should not trigger full transfers and insight computation.
    if (_appInBackground) return;
    if (_disposed || _manualDisconnect || _firmwareUpdateActive) return;
    if (_sync.isRunning || _status.liveHeartRateActive) return;
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(seconds: 4), () {
      if (_sync.isRunning || !_client.isConnected) return;
      unawaited(syncNow(backfillDays: 0));
    });
  }

  Future<void> _persistDetectedWorkouts() async {
    final prefs = await database.getPreferences();
    await _workouts.detectAndStore(days: prefs.backfillDays.clamp(0, 14));
  }

  /// The wearer's typical resting heart rate, once there is enough history
  /// for one — the same baseline every other score is read against.
  Future<double?> _usableRestingHeartRate() async {
    final baselines = await baselinesFor(DateTime.now());
    final resting = baselines[BaselineMetric.restingHeartRate];
    return resting != null && resting.isUsable ? resting.typical : null;
  }

  /// Starts the ring streaming heart rate for a workout in the app. Best
  /// effort: a workout does not need it, it only learns more from it. Returns
  /// whether heart rate got going.
  ///
  /// Motion is left off. An R09 on RT09_3.10.22 streams it about once a
  /// second, below what `MotionFeatures` can read, so it would only cost
  /// battery.
  Future<bool> _beginWorkoutCapture() async {
    if (!_client.isConnected) return false;
    try {
      await startLiveHeartRate();
      return true;
    } on Object catch (error) {
      debugPrint('Workout heart rate did not start: $error');
      return false;
    }
  }

  Future<void> _endWorkoutCapture() async {
    if (_status.liveHeartRateActive) await stopLiveHeartRate();
    if (_status.rawSensorActive) await stopRawSensor();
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
    _liveKeepAlive = Timer.periodic(const Duration(seconds: 25), (_) async {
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
    });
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

  Future<void> findRing() => _client.sendV1(ColmiCommands.findDevice());

  Future<void> powerOffRing() => _client.sendV1(ColmiCommands.powerOff());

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
        sensors: _status.sensors.mergedWith(
          RingSensorSettings(spO2Enabled: enabled),
        ),
      ),
    );
  }

  Future<void> setAutoStress(bool enabled) async {
    await _client.sendV1(ColmiCommands.setAutoStress(enabled));
    _update(
      _status.copyWith(
        sensors: _status.sensors.mergedWith(
          RingSensorSettings(stressEnabled: enabled),
        ),
      ),
    );
  }

  Future<void> setAutoHrv(bool enabled) async {
    await _client.sendV1(ColmiCommands.setAutoHrv(enabled));
    _update(
      _status.copyWith(
        sensors: _status.sensors.mergedWith(
          RingSensorSettings(hrvEnabled: enabled),
        ),
      ),
    );
  }

  Future<void> setAutoTemperature(bool enabled) async {
    await _client.sendV1(ColmiCommands.setAutoTemperature(enabled));
    _update(
      _status.copyWith(
        sensors: _status.sensors.mergedWith(
          RingSensorSettings(temperatureEnabled: enabled),
        ),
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
    final history = await _baselineHistory(day);
    if (history.isEmpty) return;

    final today = history.first;
    final yesterday = history.length > 1 ? history[1] : null;
    final baselines = _baselines.computeAll(
      history,
      before: day,
      skipping: await _unwellDays(history),
    );
    final nights = _baselines.nightsRecorded(history);

    final sleep = _scores.sleepScore(
      today: today,
      baselines: baselines,
      profile: profile,
      nightsRecorded: nights,
      recent: history.skip(1).toList(),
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
    final routine = await database.document('routine-settings') ?? {};
    final isToday = day == startOfDay(DateTime.now());
    final movement = const MovementGoalService().suggest(
      chosenGoal: profile.stepGoal,
      now: day,
      readiness: readiness,
      restMode: isToday && routine['restMode'] == true,
      overrideSteps:
          isToday && routine['goalOverrideDate'] == day.toIso8601String()
          ? routine['goalOverrideSteps'] as int?
          : null,
    );
    final activity = _scores.activityScore(
      today: today,
      recent: history.skip(1).toList(),
      profile: profile,
      restMode: movement.steps == null,
      stepGoalOverride: movement.steps,
    );

    await database.saveScore(sleep);
    await database.saveScore(readiness);
    await database.saveScore(activity);
  }

  Future<void> recomputeAfterSleepEdit(
    DateTime originalNight,
    DateTime correctedNight,
  ) async {
    final earliest = originalNight.isBefore(correctedNight)
        ? originalNight
        : correctedNight;
    final today = startOfDay(DateTime.now());
    final latest = originalNight.isAfter(correctedNight)
        ? originalNight
        : correctedNight;
    final lastAffected = DateTime(
      latest.year,
      latest.month,
      latest.day + _baselines.windowDays,
    );
    final end = lastAffected.isBefore(today) ? lastAffected : today;
    var day = startOfDay(earliest);
    while (!day.isAfter(end)) {
      await recomputeScores(date: day);
      day = DateTime(day.year, day.month, day.day + 1);
    }
  }

  Future<Map<String, MetricBaseline>> baselinesFor(DateTime date) async {
    final day = startOfDay(date);
    final history = await _baselineHistory(day);
    return _baselines.computeAll(
      history,
      before: day,
      skipping: await _unwellDays(history),
    );
  }

  /// [day] and the full baseline window before it, newest first.
  Future<List<DailyMetrics>> _baselineHistory(DateTime day) =>
      _metrics.history(days: _baselines.windowDays + 1, endingAt: day);

  /// Days in [history] the wearer marked as feeling unwell. A baseline that
  /// learned from them would teach itself that being ill is normal.
  Future<Set<DateTime>> _unwellDays(List<DailyMetrics> history) async {
    if (history.isEmpty) return const {};
    final tagged = await database.daysTagged(
      DayTagKind.unwell.id,
      history.last.date,
      endOfDay(history.first.date),
    );
    final entries = await RecoveryRepository(database).entries();
    return {
      ...tagged,
      for (final entry in entries)
        if (entry.unwell) entry.day,
    };
  }

  // ------------------------------------------------------------- SyncSink

  Future<void> _saveObserved(
    MetricStream stream,
    List<DateTime> timestamps,
    Future<void> Function() save,
  ) async {
    await database.transaction(() async {
      await save();
      await database.recordEvidence(
        stream,
        timestamps,
        firmware: _status.firmwareRevision,
        hardware: _status.hardwareRevision,
      );
    });
    DebugTrace.log('PARSED ${stream.name} count=${timestamps.length}');
  }

  @override
  Future<void> recordCoverage(
    MetricStream stream,
    DateTime day,
    String outcome,
  ) => database.recordCoverage(stream, day, outcome);

  @override
  Future<void> saveHeartRate(List<HeartRateSample> samples) => _saveObserved(
    MetricStream.heartRate,
    samples.map((s) => s.timestamp).toList(),
    () => database.upsertHeartRateSamples(samples),
  );
  @override
  Future<void> saveSpO2(List<SpO2Sample> samples) => _saveObserved(
    MetricStream.spO2,
    samples.map((s) => s.timestamp).toList(),
    () => database.upsertSpO2Samples(samples),
  );
  @override
  Future<void> saveHrv(List<HrvSample> samples) => _saveObserved(
    MetricStream.hrv,
    samples.map((s) => s.timestamp).toList(),
    () => database.upsertHrvSamples(samples),
  );
  @override
  Future<void> saveStress(List<StressSample> samples) => _saveObserved(
    MetricStream.stress,
    samples.map((s) => s.timestamp).toList(),
    () => database.upsertStressSamples(samples),
  );
  @override
  Future<void> saveTemperature(List<TemperatureSample> samples) =>
      _saveObserved(
        MetricStream.temperature,
        samples.map((s) => s.timestamp).toList(),
        () => database.upsertTemperatureSamples(samples),
      );
  @override
  Future<void> saveActivity(List<ActivityInterval> samples) => _saveObserved(
    MetricStream.activity,
    samples.map((s) => s.timestamp).toList(),
    () => database.upsertActivityIntervals(samples),
  );
  @override
  Future<void> saveSleep(List<SleepSession> samples) => _saveObserved(
    MetricStream.sleep,
    samples.map((s) => s.start).toList(),
    () => database.upsertSleepSessions(samples),
  );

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
        final raw = DebugTrace.hex(frame.raw);
        // Permanent, and cheap at one line per reply every few minutes: it is
        // the only way to tell a ring that genuinely reports a fixed level
        // from an app that stopped asking.
        debugPrint(
          'Battery reply $raw -> '
          'level=${reading?.battery} charging=${reading?.charging}',
        );
        // Kept even when it does not decode: a reply the parser rejects is
        // the one worth seeing.
        _update(_status.copyWith(batteryReply: raw));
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
                    ? 'Couldn’t read your pulse. Adjust the ring.'
                    : searching
                    ? 'Searching for pulse…'
                    : 'That reading looked off. Keep still.',
              ),
            );
          }
        }
      case ColmiCommand.realtimeHeartRate:
        if (_status.liveHeartRateActive) {
          _liveHrPacketCount = (_liveHrPacketCount + 1) % 30;
          if (_liveHrPacketCount == 0) {
            unawaited(
              _client.sendV1(ColmiCommands.continueRealtimeHeartRate()),
            );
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
        // Rare — a handful a day — and the only record of what the ring
        // announces on its own, including the battery sub-type whose layout
        // has never been seen on this firmware.
        debugPrint('Ring notification ${DebugTrace.hex(frame.raw)}');
        final notification = _parsers.deviceNotification(frame.raw);
        if (notification == null) break;
        // Notifications are shown, never filed. A `0x73` frame announces that
        // the ring has something new; the heart-rate log itself is read back
        // with `0x15` by the refresh scheduled below, at the times the ring
        // actually measured rather than the moment its notification landed.
        if (notification.reading != null) _applyLive(notification.reading!);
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
        if (sample != null) _workouts.addMotion(sample);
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
    final bpm = reading.heartRate;
    if (bpm != null) _workouts.addHeartRate(bpm, reading.timestamp);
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
      unawaited(
        database.recordBatteryReading(
          timestamp: reading.timestamp,
          level: reading.battery!,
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
        HeartRateSample(timestamp: reading.timestamp, bpm: bpm, source: source),
      ]),
    );
  }

  String _describe(Object error) {
    if (error is RingException) return error.message;
    return 'Something went wrong talking to your ring: $error';
  }

  Future<void> dispose() async {
    _disposed = true;
    _manualDisconnect = true;
    _liveKeepAlive?.cancel();
    _liveHrFallback?.cancel();
    _batteryPoll?.cancel();
    _refreshDebounce?.cancel();
    _watchRetry?.cancel();
    await _connectionSubscription?.cancel();
    await _frameSubscription?.cancel();
    await _syncSubscription?.cancel();
    await _keepConnectedSubscription?.cancel();
    await _backgroundLink.stop();
    await _sync.dispose();
    await _ota.dispose();
    await _client.dispose();
    await _statusController.close();
    await _accelerometer.close();
    await _workouts.dispose();
  }
}
