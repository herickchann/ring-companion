import 'dart:async';

import 'package:ring_companion/data/colmi/colmi_constants.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/metrics_repository.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:health/health.dart';

/// Whether this device has a health store we can write to.
enum HealthStoreAvailability {
  available,

  /// Health Connect is present but too old for the current client.
  needsUpdate,

  /// Android without Health Connect installed. Recoverable — the Play Store
  /// entry is one tap away.
  notInstalled,

  /// Desktop and anything else with no health store at all.
  unsupported,
}

/// Outcome of one mirror pass, for the settings screen to report.
class HealthMirrorResult {
  const HealthMirrorResult({
    this.written = 0,
    this.skippedTypes = const [],
    this.error,
  });

  final int written;

  /// Types the user has not granted. Reported rather than treated as failure:
  /// someone who shares sleep but not heart rate has configured it, not
  /// broken it.
  final List<String> skippedTypes;

  final String? error;

  bool get succeeded => error == null;
}

/// Mirrors the local record into Health Connect (Android) or Apple Health
/// (iOS).
///
/// Workout imports are an explicit read, separate from background sharing.
///
/// On Android this is also the only supported route into Samsung Health, which
/// has no third-party write API of its own but does sync from Health Connect.
class HealthSyncService {
  HealthSyncService(this._database, {Health? health})
    : _health = health ?? Health();

  final AppDatabase _database;
  final Health _health;

  bool _configured = false;

  /// Passes are serialised through this. A reconnect schedules a sync four
  /// seconds later and returning to the foreground triggers another, so two
  /// mirrors racing over the same window is an ordinary occurrence rather
  /// than an edge case.
  Future<HealthMirrorResult>? _inFlight;
  Future<int>? _workoutImportInFlight;

  DateTime? _lastSuccessAt;

  /// How long a successful pass suppresses the next automatic one.
  static const _throttle = Duration(minutes: 5);

  /// Furthest back any single pass will reach, including the first.
  static const _maxWindowDays = 14;

  /// Writes are one platform round trip each — the plugin has no batch API —
  /// so they are yielded in chunks to keep the frame budget intact.
  static const _chunkSize = 25;

  /// Health stores exist on phones only; this project also builds for macOS.
  static bool get isSupportedPlatform =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// What the store is called where the user can see it.
  static String get storeName => _isAndroid ? 'Health Connect' : 'Apple Health';

  /// Distance, HRV and sleep are modelled differently by the two stores, so
  /// the type list is not the same on both.
  List<HealthDataType> _targetTypes({required bool skinTemperature}) => [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    if (_isAndroid)
      HealthDataType.DISTANCE_DELTA
    else
      HealthDataType.DISTANCE_WALKING_RUNNING,
    HealthDataType.HEART_RATE,
    HealthDataType.RESTING_HEART_RATE,
    // The ring HRV value is not verified RMSSD or SDNN; keep it local.
    // Hourly oxygen bounds are not point saturation measurements.
    if (_isAndroid && skinTemperature) HealthDataType.SKIN_TEMPERATURE,
    if (_isAndroid)
      HealthDataType.SLEEP_SESSION
    else ...[
      HealthDataType.SLEEP_DEEP,
      HealthDataType.SLEEP_LIGHT,
      HealthDataType.SLEEP_REM,
      HealthDataType.SLEEP_AWAKE,
    ],
    HealthDataType.WORKOUT,
  ];

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  Future<bool> _skinTemperatureAvailable() async {
    if (!_isAndroid) return false;
    try {
      return await _health.isSkinTemperatureAvailable();
    } on Exception {
      return false;
    }
  }

  Future<HealthStoreAvailability> availability() async {
    if (!isSupportedPlatform) return HealthStoreAvailability.unsupported;
    if (!_isAndroid) return HealthStoreAvailability.available;
    try {
      await _ensureConfigured();
      return switch (await _health.getHealthConnectSdkStatus()) {
        HealthConnectSdkStatus.sdkAvailable =>
          HealthStoreAvailability.available,
        HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired =>
          HealthStoreAvailability.needsUpdate,
        _ => HealthStoreAvailability.notInstalled,
      };
    } on Exception {
      return HealthStoreAvailability.notInstalled;
    }
  }

  /// Sends the user to the store listing for Health Connect.
  Future<void> installStore() async {
    if (!_isAndroid) return;
    await _health.installHealthConnect();
  }

  /// Asks for write access to everything we mirror. The platform's own sheet
  /// is where the per-type decision is made.
  Future<bool> requestPermissions() async {
    if (!isSupportedPlatform) return false;
    await _ensureConfigured();
    final types = _targetTypes(
      skinTemperature: await _skinTemperatureAvailable(),
    );
    try {
      return await _health.requestAuthorization(
        types,
        permissions: List.filled(types.length, HealthDataAccess.WRITE),
      );
    } on Exception {
      return false;
    }
  }

  /// `hasPermissions` answers for a whole list at once, so asking per type is
  /// the only way to learn *which* of them were granted.
  Future<Set<HealthDataType>> _grantedTypes(List<HealthDataType> types) async {
    final granted = <HealthDataType>{};
    for (final type in types) {
      try {
        final has = await _health.hasPermissions(
          [type],
          permissions: [HealthDataAccess.WRITE],
        );
        if (has ?? false) granted.add(type);
      } on Exception {
        // Treated as ungranted: a type we cannot ask about is one we should
        // not write.
      }
    }
    return granted;
  }

  /// Reads recent exercise sessions only, at the user's request.
  Future<int> importWorkouts() {
    return _workoutImportInFlight ??= _importWorkouts().whenComplete(() {
      _workoutImportInFlight = null;
    });
  }

  Future<int> _importWorkouts() async {
    if (!isSupportedPlatform) {
      throw StateError('Workout import is unavailable on this device.');
    }
    await _ensureConfigured();
    const types = [HealthDataType.WORKOUT];
    const access = [HealthDataAccess.READ];
    final hasPermission = await _health.hasPermissions(
      types,
      permissions: access,
    );
    if (hasPermission != true &&
        !await _health.requestAuthorization(types, permissions: access)) {
      throw StateError('Workout access was not granted.');
    }

    final now = DateTime.now();
    final from = now.subtract(const Duration(days: 30));
    final candidates = _isAndroid
        ? await _readHealthConnectWorkouts(from, now)
        : await _readAppleHealthWorkouts(from, now);
    candidates.removeWhere((item) => item.workout.end.isAfter(now));
    candidates.sort((a, b) {
      final durationOrder = b.workout.duration.compareTo(a.workout.duration);
      return durationOrder != 0 ? durationOrder : a.key.compareTo(b.key);
    });
    return _database.importHealthWorkouts(candidates);
  }

  Future<List<({String key, DetectedWorkout workout})>>
  _readHealthConnectWorkouts(DateTime from, DateTime to) async {
    const channel = MethodChannel(
      'com.anotherbyte.ring_companion/workout_import',
    );
    final rows = await channel.invokeListMethod<Map<Object?, Object?>>('read', {
      'start': from.millisecondsSinceEpoch,
      'end': to.millisecondsSinceEpoch,
    });
    return [
      for (final row in rows ?? <Map<Object?, Object?>>[])
        (
          key: 'Health Connect:${row['source']}:${row['uuid']}',
          workout: DetectedWorkout(
            start: DateTime.fromMillisecondsSinceEpoch(row['start'] as int),
            end: DateTime.fromMillisecondsSinceEpoch(row['end'] as int),
            kind: WorkoutKind.fromName(row['kind'] as String?),
            steps: 0,
            calories: 0,
            origin: WorkoutOrigin.imported,
            confirmed: true,
          ),
        ),
    ];
  }

  Future<List<({String key, DetectedWorkout workout})>>
  _readAppleHealthWorkouts(DateTime from, DateTime to) async {
    final points = await _health.getHealthDataFromTypes(
      types: const [HealthDataType.WORKOUT],
      startTime: from,
      endTime: to,
    );
    const ownSource = 'com.anotherbyte.ringCompanion';
    final candidates = <({String key, DetectedWorkout workout})>[];
    for (final point in points) {
      final value = point.value;
      if (point.sourceId == ownSource ||
          value is! WorkoutHealthValue ||
          !point.dateTo.isAfter(point.dateFrom)) {
        continue;
      }
      final kind = switch (value.workoutActivityType) {
        HealthWorkoutActivityType.RUNNING ||
        HealthWorkoutActivityType.RUNNING_TREADMILL => WorkoutKind.run,
        HealthWorkoutActivityType.WALKING ||
        HealthWorkoutActivityType.WALKING_TREADMILL => WorkoutKind.walk,
        HealthWorkoutActivityType.BIKING ||
        HealthWorkoutActivityType.BIKING_STATIONARY => WorkoutKind.cycle,
        HealthWorkoutActivityType.FUNCTIONAL_STRENGTH_TRAINING ||
        HealthWorkoutActivityType.TRADITIONAL_STRENGTH_TRAINING ||
        HealthWorkoutActivityType.STRENGTH_TRAINING ||
        HealthWorkoutActivityType.WEIGHTLIFTING => WorkoutKind.strength,
        HealthWorkoutActivityType.BADMINTON => WorkoutKind.badminton,
        HealthWorkoutActivityType.TENNIS => WorkoutKind.tennis,
        HealthWorkoutActivityType.HIGH_INTENSITY_INTERVAL_TRAINING =>
          WorkoutKind.hiit,
        HealthWorkoutActivityType.BASKETBALL ||
        HealthWorkoutActivityType.SOCCER ||
        HealthWorkoutActivityType.VOLLEYBALL => WorkoutKind.teamSport,
        _ => WorkoutKind.other,
      };
      final recordId = point.uuid.isNotEmpty
          ? point.uuid
          : '${point.dateFrom.millisecondsSinceEpoch}:'
                '${point.dateTo.millisecondsSinceEpoch}:${value.workoutActivityType.name}';
      final calories = value.totalEnergyBurned ?? 0;
      candidates.add((
        key: '$storeName:${point.sourceId}:$recordId',
        workout: DetectedWorkout(
          start: point.dateFrom.toLocal(),
          end: point.dateTo.toLocal(),
          kind: kind,
          steps: (value.totalSteps ?? 0).clamp(0, 1000000),
          calories:
              calories > 0 &&
                  value.totalEnergyBurnedUnit == HealthDataUnit.KILOCALORIE
              ? calories
              : 0,
          origin: WorkoutOrigin.imported,
          confirmed: true,
        ),
      ));
    }
    return candidates;
  }

  /// Mirrors recent days into the platform store.
  ///
  /// [force] bypasses the throttle for a button the user actually pressed.
  Future<HealthMirrorResult> mirror({bool force = false}) {
    return _inFlight ??= _run(force: force).whenComplete(() {
      _inFlight = null;
    });
  }

  Future<HealthMirrorResult> _run({required bool force}) async {
    if (!isSupportedPlatform) {
      return const HealthMirrorResult(error: 'Not available on this device.');
    }

    final prefs = await _database.getPreferences();
    if (!prefs.healthSyncEnabled) return const HealthMirrorResult();

    final since = _lastSuccessAt;
    if (!force &&
        since != null &&
        DateTime.now().difference(since) < _throttle) {
      return const HealthMirrorResult();
    }

    try {
      await _ensureConfigured();
      if (await availability() != HealthStoreAvailability.available) {
        throw StateError('${HealthSyncService.storeName} is unavailable.');
      }

      final now = DateTime.now();
      final windowEnd = endOfDay(now);
      final windowStart = startOfDay(
        now.subtract(Duration(days: _windowDays(prefs) - 1)),
      );

      final types = _targetTypes(
        skinTemperature: await _skinTemperatureAvailable(),
      );
      final granted = await _grantedTypes(types);
      if (granted.isEmpty) {
        throw StateError(
          'No write permissions granted in ${HealthSyncService.storeName}.',
        );
      }

      final written = await _mirrorWindow(
        from: windowStart,
        to: windowEnd,
        granted: granted,
      );

      // The watermark is when the pass ran, not the end of the window it
      // covered — `endOfDay` is midnight *tomorrow*, and a "last shared"
      // timestamp in the future is no use to the screen that displays it.
      final finishedAt = DateTime.now();
      _lastSuccessAt = finishedAt;
      await _database.markHealthMirrored(finishedAt);
      return HealthMirrorResult(
        written: written,
        skippedTypes: types
            .where((type) => !granted.contains(type))
            .map(_labelOf)
            .toList(),
      );
    } catch (error) {
      // Deliberately everything, not just Exception: the plugin throws plain
      // Errors too (ArgumentError for a rejected value, for one), and this
      // runs from a fire-and-forget hook where an escape becomes an unhandled
      // zone error rather than a message anyone sees.
      final message = _describe(error);
      await _database.markHealthMirrorError(message);
      return HealthMirrorResult(error: message);
    }
  }

  /// How far back to reach: enough to cover everything since the last
  /// successful pass, never less than the ring's own backfill (a re-sent day
  /// must be re-mirrored) and never more than [_maxWindowDays].
  int _windowDays(PreferenceRow prefs) {
    final last = prefs.healthLastMirroredAt;
    if (last == null) return _maxWindowDays;
    final elapsed = DateTime.now().difference(last).inDays + 1;
    final days = elapsed > prefs.backfillDays ? elapsed : prefs.backfillDays;
    return days.clamp(1, _maxWindowDays);
  }

  Future<int> _mirrorWindow({
    required DateTime from,
    required DateTime to,
    required Set<HealthDataType> granted,
  }) async {
    final intervals = await _database.activityBetween(from, to);
    final heartRate = await _database.heartRateBetween(from, to);
    final spO2 = await _database.spO2Between(from, to);
    final temperature = await _database.temperatureBetween(from, to);
    // A night abroad can belong to a day in the window and still have ended
    // before it, where the clearing below would not reach.
    final sessions = (await _database.sleepSessionsBetween(
      from,
      to,
    )).where((session) => session.end.isAfter(from)).toList();
    final workouts = await _database.workoutsBetween(from, to);

    final records = <_MirrorRecord>[
      ..._activityRecords(intervals),
      ..._heartRateRecords(heartRate),
      ...await _restingHeartRateRecords(sessions),
      ..._spO2Records(spO2),
      ..._temperatureRecords(temperature),
      ..._sleepRecords(sessions),
    ];

    final now = DateTime.now();
    final usable = records
        .where((record) => granted.contains(record.type))
        .where((record) => !record.start.isAfter(now))
        .toList();

    // Clear this app's own previous output for the window before rewriting
    // it. The ring re-sends whole days routinely, so a pass has to be safe to
    // repeat; `delete` only ever touches records we wrote, so nothing
    // belonging to Samsung Health or another app is at risk.
    //
    // A type whose clear fails is then left alone entirely — writing it over
    // records that are still there is the one way this could double a total.
    final cleared = <HealthDataType>{};
    for (final type in usable.map((record) => record.type).toSet()) {
      try {
        // Reported as a result rather than thrown, for instance while an
        // iPhone is locked and its health store cannot be read.
        final ok = await _health.delete(
          type: type,
          startTime: from,
          endTime: to,
        );
        if (ok) cleared.add(type);
      } catch (error) {
        debugPrint('Health mirror could not clear ${type.name}: $error');
      }
    }

    final writable = usable
        .where((record) => cleared.contains(record.type))
        .toList();

    var written = 0;
    for (var i = 0; i < writable.length; i++) {
      final record = writable[i];
      // Per record, because the store validates each one on its own terms and
      // rejects individually — an out-of-range value, or a record type whose
      // shape it disagrees with. Letting one rejection abort the pass would
      // silently cost every type queued behind it.
      try {
        final ok = await _health.writeHealthData(
          value: record.value,
          type: record.type,
          startTime: record.start,
          endTime: record.end,
        );
        if (ok) written++;
      } catch (error) {
        debugPrint('Health mirror rejected ${record.type.name}: $error');
      }
      if (i % _chunkSize == _chunkSize - 1) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    written += await _writeWorkouts(
      workouts,
      intervals: intervals,
      from: from,
      to: to,
      granted: granted,
    );

    return written;
  }

  // ------------------------------------------------------------- mapping

  /// Activity is rolled up to the hour rather than mirrored at the ring's
  /// native quarter-hour.
  ///
  /// Every record is its own platform round trip, and no consumer of Health
  /// Connect shows a quarter-hour energy figure. Hourly is lossless for
  /// totals, keeps a usable intraday curve, and cuts the write count fourfold.
  /// The 15-minute detail stays in this app, where the charts are.
  List<_MirrorRecord> _activityRecords(List<ActivityInterval> intervals) {
    final steps = <DateTime, int>{};
    final kilocalories = <DateTime, double>{};
    final metres = <DateTime, int>{};

    for (final interval in intervals) {
      final at = interval.timestamp;
      final hour = DateTime(at.year, at.month, at.day, at.hour);
      steps[hour] = (steps[hour] ?? 0) + interval.steps;
      kilocalories[hour] = (kilocalories[hour] ?? 0) + interval.kilocalories;
      metres[hour] = (metres[hour] ?? 0) + interval.distanceMeters;
    }

    final distanceType = _isAndroid
        ? HealthDataType.DISTANCE_DELTA
        : HealthDataType.DISTANCE_WALKING_RUNNING;

    final records = <_MirrorRecord>[];
    for (final hour in steps.keys) {
      final end = hour.add(const Duration(hours: 1));
      // Health Connect rejects an empty interval record, so silent hours are
      // omitted rather than written as zero.
      if ((steps[hour] ?? 0) > 0) {
        records.add(
          _MirrorRecord(
            HealthDataType.STEPS,
            steps[hour]!.toDouble(),
            hour,
            end,
          ),
        );
      }
      if ((kilocalories[hour] ?? 0) > 0) {
        records.add(
          _MirrorRecord(
            HealthDataType.ACTIVE_ENERGY_BURNED,
            kilocalories[hour]!,
            hour,
            end,
          ),
        );
      }
      if ((metres[hour] ?? 0) > 0) {
        records.add(
          _MirrorRecord(distanceType, metres[hour]!.toDouble(), hour, end),
        );
      }
    }
    return records;
  }

  /// Live-session samples are left behind: they are dense bursts from a
  /// measurement the user was watching, and [RingRepository.recordMeasuredHeartRate]
  /// already files the settled result of each session as a `manual` sample.
  List<_MirrorRecord> _heartRateRecords(List<HeartRateSample> samples) {
    return samples
        .where((sample) => sample.source != HeartRateSource.live)
        .where(_plausibleBpm)
        .map(
          (sample) => _MirrorRecord(
            HealthDataType.HEART_RATE,
            sample.bpm.toDouble(),
            sample.timestamp,
            sample.timestamp,
          ),
        )
        .toList();
  }

  /// Resting heart rate is a property of a night, so it is timestamped at the
  /// moment that night ended rather than at an invented hour. Nights the ring
  /// never staged simply have no resting figure to publish.
  Future<List<_MirrorRecord>> _restingHeartRateRecords(
    List<SleepSession> sessions,
  ) async {
    final records = <_MirrorRecord>[];
    final metricsRepository = MetricsRepository(_database);
    for (final night in sessions.map((s) => s.night).toSet()) {
      // Use the same sleep, provenance and coverage gates as the app. A value
      // withheld on Heart must not appear as accepted in the health store.
      final metrics = await metricsRepository.metricsFor(night);
      final resting = metrics.restingHeartRate;
      final session = metrics.sleep;
      if (resting == null || session == null) continue;
      records.add(
        _MirrorRecord(
          HealthDataType.RESTING_HEART_RATE,
          resting,
          session.end,
          session.end,
        ),
      );
    }
    return records;
  }

  /// Range bounds cannot be faithfully mirrored as point measurements.
  List<_MirrorRecord> _spO2Records(List<SpO2Sample> samples) {
    // Hourly range summaries cannot be exported as point measurements.
    return const [];
  }

  /// Skin temperature only, and only where the store models it.
  ///
  /// There is deliberately no `BODY_TEMPERATURE` fallback: the ring reads the
  /// skin at around 30–34 °C, and publishing that as a core body temperature
  /// would describe severe hypothermia to anything that read it.
  ///
  /// Unlike the other point measurements this one is a *span* in Health
  /// Connect, which rejects a record whose start and end coincide. A minute is
  /// the shortest window that satisfies it without implying the ring measured
  /// for any longer than it did.
  List<_MirrorRecord> _temperatureRecords(List<TemperatureSample> samples) {
    if (!_isAndroid) return const [];
    return samples
        .where((sample) => sample.celsius > 20 && sample.celsius < 45)
        .map(
          (sample) => _MirrorRecord(
            HealthDataType.SKIN_TEMPERATURE,
            sample.celsius,
            sample.timestamp,
            sample.timestamp.add(const Duration(minutes: 1)),
          ),
        )
        .toList();
  }

  /// Sleep is the one mapping the two stores disagree about.
  ///
  /// On Android the plugin wraps *each* stage write in its own
  /// `SleepSessionRecord`, so mirroring a night's segments would publish
  /// twenty overlapping sessions. Android therefore gets a single session
  /// spanning the night — the total Samsung Health displays — and the stage
  /// breakdown stays in this app's hypnogram. HealthKit models stages as
  /// overlapping samples within one window, which is what it expects, so iOS
  /// gets the real detail.
  List<_MirrorRecord> _sleepRecords(List<SleepSession> sessions) {
    final records = <_MirrorRecord>[];
    for (final session in sessions) {
      if (!session.end.isAfter(session.start)) continue;
      if (_isAndroid) {
        records.add(
          _MirrorRecord(
            HealthDataType.SLEEP_SESSION,
            session.inBedMinutes.toDouble(),
            session.start,
            session.end,
          ),
        );
        continue;
      }
      for (final segment in session.segments) {
        if (segment.minutes <= 0) continue;
        records.add(
          _MirrorRecord(
            switch (segment.stage) {
              SleepStage.deep => HealthDataType.SLEEP_DEEP,
              SleepStage.light => HealthDataType.SLEEP_LIGHT,
              SleepStage.rem => HealthDataType.SLEEP_REM,
              SleepStage.awake => HealthDataType.SLEEP_AWAKE,
              SleepStage.unknown => HealthDataType.SLEEP_UNKNOWN,
            },
            segment.minutes.toDouble(),
            segment.start,
            segment.end,
          ),
        );
      }
    }
    return records;
  }

  /// Workouts go through their own plugin entry point, which takes no client
  /// record id — so the window is cleared first, exactly as the sample types
  /// are.
  Future<int> _writeWorkouts(
    List<DetectedWorkout> workouts, {
    required List<ActivityInterval> intervals,
    required DateTime from,
    required DateTime to,
    required Set<HealthDataType> granted,
  }) async {
    if (!granted.contains(HealthDataType.WORKOUT)) return 0;
    try {
      final cleared = await _health.delete(
        type: HealthDataType.WORKOUT,
        startTime: from,
        endTime: to,
      );
      if (!cleared) return 0;
    } catch (error) {
      debugPrint('Health mirror could not clear workouts: $error');
      return 0;
    }

    final now = DateTime.now();
    var written = 0;
    for (final workout in workouts) {
      if (workout.origin == WorkoutOrigin.imported) continue;
      if (workout.start.isAfter(now)) continue;
      if (!workout.end.isAfter(workout.start)) continue;
      final metres = intervals
          .where(
            (interval) =>
                !interval.timestamp.isBefore(workout.start) &&
                interval.timestamp.isBefore(workout.end),
          )
          .fold<int>(0, (sum, interval) => sum + interval.distanceMeters);

      // Health keeps whatever it is given, and a wrong "badminton" sits in it
      // as fact. So a session the wearer has not confirmed is only ever
      // written as the broad kind movement alone justifies, and a candidate
      // found from heart rate with no movement — which could as easily be a
      // stressful meeting — is not written at all until it is confirmed.
      final trusted =
          workout.confirmed || workout.origin == WorkoutOrigin.recorded;
      if (!trusted && workout.origin == WorkoutOrigin.heartRate) continue;
      final kind =
          trusted ||
              workout.kind == WorkoutKind.walk ||
              workout.kind == WorkoutKind.brisk ||
              workout.kind == WorkoutKind.run
          ? workout.kind
          : WorkoutKind.other;

      final activity = switch (kind) {
        WorkoutKind.run => HealthWorkoutActivityType.RUNNING,
        // Health Connect has no brisk-walk type of its own.
        WorkoutKind.walk ||
        WorkoutKind.brisk => HealthWorkoutActivityType.WALKING,
        WorkoutKind.cycle => HealthWorkoutActivityType.BIKING,
        WorkoutKind.badminton => HealthWorkoutActivityType.BADMINTON,
        WorkoutKind.tennis => HealthWorkoutActivityType.TENNIS,
        WorkoutKind.strength =>
          _isAndroid
              ? HealthWorkoutActivityType.STRENGTH_TRAINING
              : HealthWorkoutActivityType.TRADITIONAL_STRENGTH_TRAINING,
        WorkoutKind.hiit =>
          HealthWorkoutActivityType.HIGH_INTENSITY_INTERVAL_TRAINING,
        // Soccer, basketball and the rest look the same to a ring, and
        // Health wants one of them by name.
        WorkoutKind.teamSport ||
        WorkoutKind.other => HealthWorkoutActivityType.OTHER,
      };

      final ok = await _writeOne(
        () => _health.writeWorkoutData(
          activityType: activity,
          start: workout.start,
          end: workout.end,
          totalEnergyBurned: workout.calories > 0 ? workout.calories : null,
          totalDistance: metres > 0 ? metres : null,
          title: kind.label,
        ),
      );
      if (ok) written++;
    }
    return written;
  }

  /// Runs one write, treating a rejection as a skipped record rather than a
  /// failed pass.
  Future<bool> _writeOne(Future<bool> Function() write) async {
    try {
      return await write();
    } catch (error) {
      debugPrint('Health mirror rejected a record: $error');
      return false;
    }
  }

  /// Removes everything this app has written, for turning the mirror off
  /// without leaving a copy behind.
  Future<void> removeMirroredData() async {
    if (!isSupportedPlatform) return;
    await _ensureConfigured();
    final to = endOfDay(DateTime.now());
    final from = startOfDay(
      to.subtract(const Duration(days: _maxWindowDays * 2)),
    );
    for (final type in _targetTypes(
      skinTemperature: await _skinTemperatureAvailable(),
    )) {
      try {
        await _health.delete(type: type, startTime: from, endTime: to);
      } on Exception {
        // A type that was never granted has nothing to remove.
      }
    }
    await _database.savePreferences(
      const PreferencesCompanion(
        healthLastMirroredAt: Value(null),
        healthLastError: Value(null),
      ),
    );
  }

  static bool _plausibleBpm(HeartRateSample sample) =>
      sample.bpm >= ColmiLimits.minPlausibleBpm &&
      sample.bpm <= ColmiLimits.maxPlausibleBpm;

  static String _labelOf(HealthDataType type) => switch (type) {
    HealthDataType.STEPS => 'Steps',
    HealthDataType.ACTIVE_ENERGY_BURNED => 'Calories',
    HealthDataType.DISTANCE_DELTA ||
    HealthDataType.DISTANCE_WALKING_RUNNING => 'Distance',
    HealthDataType.HEART_RATE => 'Heart rate',
    HealthDataType.RESTING_HEART_RATE => 'Resting heart rate',
    HealthDataType.HEART_RATE_VARIABILITY_RMSSD ||
    HealthDataType.HEART_RATE_VARIABILITY_SDNN => 'HRV',
    HealthDataType.BLOOD_OXYGEN => 'Blood oxygen',
    HealthDataType.SKIN_TEMPERATURE => 'Skin temperature',
    HealthDataType.WORKOUT => 'Workouts',
    _ => 'Sleep',
  };

  String _describe(Object error) {
    if (error is StateError) return error.message;
    return "Couldn't reach ${HealthSyncService.storeName}.";
  }
}

/// One value bound for the platform store.
class _MirrorRecord {
  const _MirrorRecord(this.type, this.value, this.start, this.end);

  final HealthDataType type;
  final double value;
  final DateTime start;

  /// Equal to [start] for the instant types — heart rate, HRV, oxygen
  /// saturation — which both stores model as a point rather than a span.
  final DateTime end;
}
