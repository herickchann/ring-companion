import 'dart:convert';

import 'package:ring_companion/data/colmi/ring_clock.dart';
import 'package:ring_companion/data/local/tables.dart';
import 'package:ring_companion/domain/models/gesture_storage.dart';
import 'package:ring_companion/domain/models/ring_alarm.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/services/score_engine.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/gesture_recognizer.dart';
import 'package:ring_companion/domain/services/workout_classifier.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
import 'package:ring_companion/domain/services/workout_features.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

DateTime startOfDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime endOfDay(DateTime value) =>
    DateTime(value.year, value.month, value.day + 1);

@DriftDatabase(
  tables: [
    Devices,
    BatteryReadings,
    HeartRateSamples,
    SpO2Samples,
    HrvSamples,
    StressSamples,
    TemperatureSamples,
    ActivityIntervals,
    SleepSessions,
    SleepStageSegments,
    DailyScores,
    DayTags,
    Workouts,
    Alarms,
    SyncStates,
    Preferences,
    LocalDocuments,
    SampleEvidence,
    SyncCoverage,
    ScoreSnapshots,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 13;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v1 held only transient live-poll readings with an incompatible
      // shape. Nothing there survives the move to typed sample streams.
      //
      // `createAll` builds the *current* schema, so every later step has
      // already happened — returning here rather than falling through is
      // load-bearing: the v3 step would otherwise re-add a column that
      // now exists and fail the whole migration.
      if (from < 2) {
        for (final table in allTables) {
          await m.deleteTable(table.actualTableName);
        }
        await m.createAll();
        return;
      }
      if (from < 12) {
        await m.createTable(localDocuments);
        await m.createTable(sampleEvidence);
        await m.createTable(syncCoverage);
        await m.createTable(scoreSnapshots);
        await _addMissingColumns(m, dailyScores, [
          dailyScores.algorithm,
          dailyScores.calculatedAt,
        ]);
      }
      if (from < 3) {
        await m.addColumn(preferences, preferences.gestureTemplatesJson);
      }
      if (from < 4) {
        // The calorie goal used to be a whole-day energy budget, back
        // when the ring's step-derived counter was misread as
        // kilocalories. It is an active-calorie target now, and 2200 of
        // those is unreachable. Only the untouched default is moved —
        // anyone who set their own number keeps it.
        await (update(preferences)..where((t) => t.calorieGoal.equals(2200)))
            .write(const PreferencesCompanion(calorieGoal: Value(500)));
      }
      if (from < 5) {
        await m.addColumn(preferences, preferences.healthSyncEnabled);
        await m.addColumn(preferences, preferences.healthLastMirroredAt);
        await m.addColumn(preferences, preferences.healthLastError);
      }
      if (from < 6) {
        await _deleteFabricatedHeartRates();
      }
      if (from < 7) {
        await m.createTable(batteryReadings);
      }
      if (from < 8) {
        await m.addColumn(devices, devices.finish);
      }
      if (from < 11) {
        await m.addColumn(devices, devices.batteryReadAt);
        await m.addColumn(preferences, preferences.connectionPaused);
      }
      if (from < 10) {
        // Two features each added columns under version 9 — workout
        // learning and the background link — and a phone running either
        // build alone is already "at 9" without the other's columns.
        // Checking what exists, rather than trusting the version number,
        // is what lets every one of those databases arrive at the same
        // place.
        await _addMissingColumns(m, workouts, [
          workouts.peakHeartRate,
          workouts.origin,
          workouts.confirmed,
          workouts.dismissed,
          workouts.confidence,
          workouts.featuresJson,
          workouts.caloriesFromHeartRate,
        ]);
        await _addMissingColumns(m, preferences, [
          preferences.activeWorkoutStart,
          preferences.activeWorkoutKind,
          preferences.keepConnectedInBackground,
        ]);
      }
      if (from < 13) {
        await _addMissingColumns(m, workouts, [workouts.healthRecordKey]);
      }
    },
  );

  Future<void> _addMissingColumns(
    Migrator m,
    TableInfo table,
    List<GeneratedColumn> columns,
  ) async {
    final existing = {
      for (final row in await customSelect(
        'PRAGMA table_info(${table.actualTableName})',
      ).get())
        row.read<String>('name'),
    };
    for (final column in columns) {
      if (!existing.contains(column.name)) await m.addColumn(table, column);
    }
  }

  // ------------------------------------------------------------ preferences

  Future<PreferenceRow> _ensurePreferences() async {
    final existing = await (select(
      preferences,
    )..where((t) => t.id.equals(0))).getSingleOrNull();
    if (existing != null) return existing;
    await into(preferences).insert(
      const PreferencesCompanion(id: Value(0)),
      mode: InsertMode.insertOrIgnore,
    );
    return (select(preferences)..where((t) => t.id.equals(0))).getSingle();
  }

  Stream<PreferenceRow> watchPreferences() {
    return (select(preferences)..where((t) => t.id.equals(0)))
        .watchSingleOrNull()
        .asyncMap((row) async => row ?? await _ensurePreferences());
  }

  Future<PreferenceRow> getPreferences() => _ensurePreferences();

  Future<bool> isOnboardingComplete() async =>
      (await _ensurePreferences()).onboardingComplete;

  Future<void> setOnboardingComplete(bool value) async {
    await _ensurePreferences();
    await (update(preferences)..where((t) => t.id.equals(0))).write(
      PreferencesCompanion(onboardingComplete: Value(value)),
    );
  }

  Future<void> savePreferences(PreferencesCompanion companion) async {
    await _ensurePreferences();
    await (update(preferences)..where((t) => t.id.equals(0))).write(companion);
  }

  Future<UserProfile> getUserProfile() async {
    final row = await _ensurePreferences();
    return UserProfile(
      heightCm: row.heightCm,
      weightKg: row.weightKg,
      age: row.age,
      sex: BiologicalSex.values[row.sex.clamp(0, 1)],
      stepGoal: row.stepGoal,
      sleepGoalMinutes: row.sleepGoalMinutes,
      calorieGoal: row.calorieGoal,
      bedtimeHour: row.bedtimeHour,
      bedtimeMinute: row.bedtimeMinute,
    );
  }

  Future<List<GestureTemplate>> getGestureTemplates() async {
    final row = await _ensurePreferences();
    return decodeGestureTemplates(row.gestureTemplatesJson);
  }

  Future<void> saveGestureTemplates(List<GestureTemplate> templates) async {
    await _ensurePreferences();
    await (update(preferences)..where((t) => t.id.equals(0))).write(
      PreferencesCompanion(
        gestureTemplatesJson: Value(encodeGestureTemplates(templates)),
      ),
    );
  }

  // ---------------------------------------------------------------- devices

  /// The ring in use, most recently paired first.
  ///
  /// Ordered and limited rather than asserted to be single: `getSingleOrNull`
  /// throws when two rows are somehow both active, and this is read during
  /// start-up, so that throw took the whole app down instead of picking a
  /// ring. The newest pairing is the right one to prefer.
  SimpleSelectStatement<$DevicesTable, DeviceRow> _activeDevice() =>
      select(devices)
        ..where((t) => t.isActive.equals(true))
        ..orderBy([(t) => OrderingTerm.desc(t.pairedAt)])
        ..limit(1);

  Future<DeviceRow?> getActiveDevice() => _activeDevice().getSingleOrNull();

  Stream<DeviceRow?> watchActiveDevice() => _activeDevice().watchSingleOrNull();

  /// Files the ring in use, and restarts calibration when it is not the ring,
  /// or not the firmware, that the existing history came from.
  Future<void> savePairedDevice({
    required String deviceId,
    required String name,
    String? firmwareRevision,
    String? hardwareRevision,
  }) => transaction(() async {
    final active = await getActiveDevice();
    final forgotten = active == null ? await document(_forgottenRing) : null;
    final previousId = active?.deviceId ?? forgotten?['deviceId'];
    final previousFirmware =
        active?.firmwareRevision ?? forgotten?['firmwareRevision'];
    if (previousId != null &&
        (previousId != deviceId ||
            (previousFirmware != null &&
                firmwareRevision != null &&
                previousFirmware != firmwareRevision))) {
      await putDocument('calibration-origin', {
        'deviceId': deviceId,
        'since': DateTime.now().toUtc().toIso8601String(),
      }, healthData: false);
    }
    await update(devices).write(const DevicesCompanion(isActive: Value(false)));
    await into(devices).insertOnConflictUpdate(
      DevicesCompanion.insert(
        deviceId: deviceId,
        name: name,
        pairedAt: DateTime.now(),
        lastConnectedAt: Value(DateTime.now()),
        firmwareRevision: Value(firmwareRevision),
        hardwareRevision: Value(hardwareRevision),
        isActive: const Value(true),
      ),
    );
    await removeDocument(_forgottenRing);
  });

  /// Records what the user said their ring's finish is.
  ///
  /// Separate from [savePairedDevice] on purpose: that runs on every link and
  /// does not carry a finish, and an upsert only writes the columns its
  /// companion actually sets — so the answer survives reconnecting.
  Future<void> updateDeviceFinish({
    required String deviceId,
    required String finish,
  }) async {
    await (update(devices)..where((t) => t.deviceId.equals(deviceId))).write(
      DevicesCompanion(finish: Value(finish)),
    );
  }

  Future<void> updateDeviceBattery({
    required String deviceId,
    required int battery,
    required bool charging,
  }) async {
    await (update(devices)..where((t) => t.deviceId.equals(deviceId))).write(
      DevicesCompanion(
        battery: Value(battery),
        charging: Value(charging),
        batteryReadAt: Value(DateTime.now()),
      ),
    );
  }

  /// Files a charge reading, but only when it differs from the last one.
  ///
  /// The poll runs every five minutes and the answer rarely moves, so storing
  /// every reply would bury the two or three moments that matter under
  /// hundreds of identical rows.
  Future<void> recordBatteryReading({
    required DateTime timestamp,
    required int level,
    required bool charging,
  }) async {
    final latest = await latestBatteryReading();
    if (latest != null &&
        latest.level == level &&
        latest.charging == charging &&
        timestamp.difference(latest.timestamp) < _batteryHeartbeat) {
      return;
    }
    await into(batteryReadings).insert(
      BatteryReadingsCompanion.insert(
        timestamp: timestamp,
        level: level,
        charging: Value(charging),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<BatteryReadingRow?> latestBatteryReading() async {
    final rows = await recentBatteryReadings(limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  /// Oldest first, and all of it — for export.
  ///
  /// Chronological because the point of this series is the shape of the
  /// discharge, and a shape only reads in the order it happened.
  Future<List<BatteryReadingRow>> allBatteryReadings() =>
      _batteryReadingsInOrder().get();

  /// The same series, re-emitted whenever a reading is written.
  ///
  /// The row is written a beat after the status that announces it, so a screen
  /// that re-queried on the status change could read the table before the new
  /// row landed and show the previous reading as the latest.
  Stream<List<BatteryReadingRow>> watchBatteryReadings() =>
      _batteryReadingsInOrder().watch();

  Selectable<BatteryReadingRow> _batteryReadingsInOrder() =>
      select(batteryReadings)..orderBy([(t) => OrderingTerm.asc(t.timestamp)]);

  /// How often to record the charge even when it has not moved.
  ///
  /// Change-only rows made a flat column ambiguous: a level that never moves
  /// and an app that stopped asking look identical in the data, which is
  /// exactly the question this series exists to answer. A heartbeat costs
  /// about two dozen rows a day and tells the two apart.
  static const _batteryHeartbeat = Duration(hours: 1);

  /// Newest first.
  Future<List<BatteryReadingRow>> recentBatteryReadings({int limit = 30}) =>
      (select(batteryReadings)
            ..orderBy([(t) => OrderingTerm.desc(t.timestamp)])
            ..limit(limit))
          .get();

  /// The ring most recently forgotten. Its history stays, so the next pairing
  /// needs to know whether that history came from the same ring.
  /// Documents holding each ring's record of clock changes, by device.
  static const ringClockPrefix = 'ring-clock:';

  static const _forgottenRing = 'forgotten-ring';

  Future<void> forgetDevice(String deviceId) => transaction(() async {
    final active = await getActiveDevice();
    if (active != null && active.deviceId == deviceId) {
      await putDocument(_forgottenRing, {
        'deviceId': deviceId,
        'firmwareRevision': active.firmwareRevision,
      }, healthData: false);
    }
    await (delete(devices)..where((t) => t.deviceId.equals(deviceId))).go();
  });

  // ----------------------------------------------------------- sample writes

  /// Removes the heart rates the `0x73` notification handler used to invent.
  ///
  /// Every time the ring announced that new data was ready, byte 2 of that
  /// notification was read as a heart rate and filed as a logged sample. The
  /// byte is not a heart rate — the packet carries none — so those rows are
  /// fiction, and because they were stored as log samples they went straight
  /// into the pool resting heart rate is computed from.
  ///
  /// They are identifiable exactly. A genuine log sample is built from
  /// midnight plus a whole number of minutes, so it always lands on a minute
  /// boundary; a fabricated one was stamped with the moment its notification
  /// arrived, so it almost never does. Live and manual readings are left alone
  /// — they are real measurements, and nothing derives a resting rate from
  /// them.
  Future<void> _deleteFabricatedHeartRates() async {
    await customStatement(
      'DELETE FROM heart_rate_samples '
      'WHERE source = 0 AND timestamp % 60 != 0',
    );
  }

  Future<void> upsertHeartRateSamples(List<HeartRateSample> samples) async {
    if (samples.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(
        heartRateSamples,
        samples.map(
          (s) => HeartRateSamplesCompanion.insert(
            timestamp: s.timestamp,
            bpm: s.bpm,
            source: Value(s.source.index),
          ),
        ),
      );
    });
  }

  Future<void> upsertSpO2Samples(List<SpO2Sample> samples) async {
    if (samples.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(
        spO2Samples,
        samples.map(
          (s) => SpO2SamplesCompanion.insert(
            timestamp: s.timestamp,
            minValue: s.min,
            maxValue: s.max,
          ),
        ),
      );
    });
  }

  Future<void> upsertHrvSamples(List<HrvSample> samples) async {
    if (samples.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(
        hrvSamples,
        samples.map(
          (s) => HrvSamplesCompanion.insert(
            timestamp: s.timestamp,
            milliseconds: s.milliseconds,
          ),
        ),
      );
    });
  }

  Future<void> upsertStressSamples(List<StressSample> samples) async {
    if (samples.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(
        stressSamples,
        samples.map(
          (s) => StressSamplesCompanion.insert(
            timestamp: s.timestamp,
            value: s.value,
          ),
        ),
      );
    });
  }

  Future<void> upsertTemperatureSamples(List<TemperatureSample> samples) async {
    if (samples.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(
        temperatureSamples,
        samples.map(
          (s) => TemperatureSamplesCompanion.insert(
            timestamp: s.timestamp,
            celsius: s.celsius,
          ),
        ),
      );
    });
  }

  Future<void> upsertActivityIntervals(List<ActivityInterval> items) async {
    if (items.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(
        activityIntervals,
        items.map(
          (i) => ActivityIntervalsCompanion.insert(
            timestamp: i.timestamp,
            steps: i.steps,
            calories: i.calories,
            distanceMeters: i.distanceMeters,
          ),
        ),
      );
    });
  }

  Future<void> upsertSleepSessions(List<SleepSession> sessions) async {
    if (sessions.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(
        sleepSessions,
        sessions.map(
          (s) => SleepSessionsCompanion.insert(
            start: s.start,
            end: s.end,
            night: s.night,
            asleepMinutes: s.asleepMinutes,
            inBedMinutes: s.inBedMinutes,
            deepMinutes: s.minutesIn(SleepStage.deep),
            lightMinutes: s.minutesIn(SleepStage.light),
            remMinutes: s.minutesIn(SleepStage.rem),
            awakeMinutes: s.awakeMinutes,
            latencyMinutes: s.latencyMinutes ?? 0,
            wakeEpisodes: s.wakeEpisodes,
          ),
        ),
      );
      for (final session in sessions) {
        b.deleteWhere(
          sleepStageSegments,
          (t) => t.sessionStart.equals(session.start),
        );
        b.insertAllOnConflictUpdate(
          sleepStageSegments,
          session.segments.map(
            (segment) => SleepStageSegmentsCompanion.insert(
              timestamp: segment.start,
              sessionStart: session.start,
              stage: segment.stage.index,
              minutes: segment.minutes,
            ),
          ),
        );
      }
    });
  }

  // ------------------------------------------------------------ sample reads

  Future<List<HeartRateSample>> heartRateBetween(
    DateTime from,
    DateTime to,
  ) async {
    final rows =
        await (select(heartRateSamples)
              ..where((t) => t.timestamp.isBiggerOrEqualValue(from))
              ..where((t) => t.timestamp.isSmallerThanValue(to))
              ..orderBy([(t) => OrderingTerm(expression: t.timestamp)]))
            .get();
    return rows
        .map(
          (r) => HeartRateSample(
            timestamp: r.timestamp,
            bpm: r.bpm,
            source: HeartRateSource.values[r.source.clamp(0, 2)],
          ),
        )
        .toList();
  }

  Future<List<SpO2Sample>> spO2Between(DateTime from, DateTime to) async {
    final rows =
        await (select(spO2Samples)
              ..where((t) => t.timestamp.isBiggerOrEqualValue(from))
              ..where((t) => t.timestamp.isSmallerThanValue(to))
              ..orderBy([(t) => OrderingTerm(expression: t.timestamp)]))
            .get();
    return rows
        .map(
          (r) => SpO2Sample(
            timestamp: r.timestamp,
            min: r.minValue,
            max: r.maxValue,
          ),
        )
        .toList();
  }

  Future<List<HrvSample>> hrvBetween(DateTime from, DateTime to) async {
    final rows =
        await (select(hrvSamples)
              ..where((t) => t.timestamp.isBiggerOrEqualValue(from))
              ..where((t) => t.timestamp.isSmallerThanValue(to))
              ..orderBy([(t) => OrderingTerm(expression: t.timestamp)]))
            .get();
    return rows
        .map(
          (r) =>
              HrvSample(timestamp: r.timestamp, milliseconds: r.milliseconds),
        )
        .toList();
  }

  Future<List<StressSample>> stressBetween(DateTime from, DateTime to) async {
    final rows =
        await (select(stressSamples)
              ..where((t) => t.timestamp.isBiggerOrEqualValue(from))
              ..where((t) => t.timestamp.isSmallerThanValue(to))
              ..orderBy([(t) => OrderingTerm(expression: t.timestamp)]))
            .get();
    return rows
        .map((r) => StressSample(timestamp: r.timestamp, value: r.value))
        .toList();
  }

  Future<List<TemperatureSample>> temperatureBetween(
    DateTime from,
    DateTime to,
  ) async {
    final rows =
        await (select(temperatureSamples)
              ..where((t) => t.timestamp.isBiggerOrEqualValue(from))
              ..where((t) => t.timestamp.isSmallerThanValue(to))
              ..orderBy([(t) => OrderingTerm(expression: t.timestamp)]))
            .get();
    return rows
        .map(
          (r) => TemperatureSample(timestamp: r.timestamp, celsius: r.celsius),
        )
        .toList();
  }

  Future<List<ActivityInterval>> activityBetween(
    DateTime from,
    DateTime to,
  ) async {
    final rows =
        await (select(activityIntervals)
              ..where((t) => t.timestamp.isBiggerOrEqualValue(from))
              ..where((t) => t.timestamp.isSmallerThanValue(to))
              ..orderBy([(t) => OrderingTerm(expression: t.timestamp)]))
            .get();
    return rows
        .map(
          (r) => ActivityInterval(
            timestamp: r.timestamp,
            steps: r.steps,
            calories: r.calories,
            distanceMeters: r.distanceMeters,
          ),
        )
        .toList();
  }

  Stream<List<ActivityInterval>> watchActivityBetween(
    DateTime from,
    DateTime to,
  ) {
    return (select(activityIntervals)
          ..where((t) => t.timestamp.isBiggerOrEqualValue(from))
          ..where((t) => t.timestamp.isSmallerThanValue(to))
          ..orderBy([(t) => OrderingTerm(expression: t.timestamp)]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => ActivityInterval(
                  timestamp: r.timestamp,
                  steps: r.steps,
                  calories: r.calories,
                  distanceMeters: r.distanceMeters,
                ),
              )
              .toList(),
        );
  }

  /// The night filed under [night] — the morning the user woke up.
  Future<List<SleepSession>> _sessionsForDay(DateTime night) async {
    final day = startOfDay(night);
    final rows =
        await (select(sleepSessions)..where(
              (t) => t.night.isBetweenValues(
                DateTime(day.year, day.month, day.day - 2),
                DateTime(day.year, day.month, day.day + 2),
              ),
            ))
            .get();
    final zones = await _sleepZones();
    final sessions = <SleepSession>[];
    for (final row in rows) {
      final s = await _hydrateSession(row, zones);
      if (s.night == day) sessions.add(s);
    }
    sessions.sort((a, b) => b.asleepMinutes.compareTo(a.asleepMinutes));
    return sessions;
  }

  Future<SleepSession?> sleepSessionForNight(DateTime night) async =>
      (await _sessionsForDay(night)).firstOrNull;
  Future<List<SleepSession>> napSessionsForNight(DateTime night) async =>
      (await _sessionsForDay(night)).skip(1).toList();

  Future<void> editSleep(
    SleepSession session,
    DateTime start,
    DateTime end, {
    bool? confirmedNap,
  }) async {
    if (start.difference(session.recordStart).abs() >
        const Duration(hours: 24)) {
      throw ArgumentError(
        'Keep a correction within one day of the recorded sleep.',
      );
    }
    session.withBounds(start, end);
    await putDocument(
      'sleep-edit:${session.recordStart.millisecondsSinceEpoch}',
      {
        'start': start.toUtc().toIso8601String(),
        'end': end.toUtc().toIso8601String(),
        'napConfirmed': confirmedNap ?? session.napConfirmed,
      },
    );
  }

  Future<DateTime?> resetSleepEdit(SleepSession session) async {
    final original = await (select(
      sleepSessions,
    )..where((t) => t.start.equals(session.recordStart))).getSingleOrNull();
    await removeDocument(
      'sleep-edit:${session.recordStart.millisecondsSinceEpoch}',
    );
    return original == null
        ? null
        : (await _hydrateSession(original, await _sleepZones())).night;
  }

  Future<List<SleepSession>> sleepSessionsBetween(
    DateTime from,
    DateTime to,
  ) async {
    final rows =
        await (select(sleepSessions)
              ..where(
                (t) => t.night.isBiggerOrEqualValue(
                  DateTime(from.year, from.month, from.day - 2),
                ),
              )
              ..where(
                (t) => t.night.isSmallerThanValue(
                  DateTime(to.year, to.month, to.day + 2),
                ),
              )
              ..orderBy([(t) => OrderingTerm(expression: t.night)]))
            .get();
    final zones = await _sleepZones();
    final sessions = <SleepSession>[];
    for (final row in rows) {
      final session = await _hydrateSession(row, zones);
      if (!session.night.isBefore(startOfDay(from)) &&
          session.night.isBefore(to)) {
        sessions.add(session);
      }
    }
    return sessions;
  }

  /// The full sleep record. Segments and corrections are read in one pass
  /// each rather than once per night, which a year of nights would feel.
  Future<List<SleepSession>> allSleepSessions() async {
    final rows = await select(sleepSessions).get();
    final segments = <DateTime, List<SleepStageRow>>{};
    for (final segment in await (select(
      sleepStageSegments,
    )..orderBy([(t) => OrderingTerm(expression: t.timestamp)])).get()) {
      segments.putIfAbsent(segment.sessionStart, () => []).add(segment);
    }
    final zones = await _sleepZones();
    final edits = {
      for (final row in await documentsWithPrefix('sleep-edit:'))
        row.key: (jsonDecode(row.payload) as Map).cast<String, dynamic>(),
    };
    return [
      for (final row in rows)
        _sessionFrom(
          row,
          segments[row.start] ?? const [],
          edits['sleep-edit:${row.start.millisecondsSinceEpoch}'],
          zones.offsetAt(row.start),
        ),
    ];
  }

  /// Which time zone the wearer was in, and when, from the ring's clock.
  Future<RingClock> _sleepZones() async {
    final settings = [
      for (final row in await documentsWithPrefix(ringClockPrefix))
        ...RingClock.fromJson(
          (jsonDecode(row.payload) as Map).cast<String, dynamic>(),
        ).settings,
    ]..sort((a, b) => a.setAt.compareTo(b.setAt));
    return RingClock(settings);
  }

  Future<SleepSession> _hydrateSession(
    SleepSessionRow row,
    RingClock zones,
  ) async {
    final segments =
        await (select(sleepStageSegments)
              ..where((t) => t.sessionStart.equals(row.start))
              ..orderBy([(t) => OrderingTerm(expression: t.timestamp)]))
            .get();
    return _sessionFrom(
      row,
      segments,
      await document('sleep-edit:${row.start.millisecondsSinceEpoch}'),
      zones.offsetAt(row.start),
    );
  }

  static SleepSession _sessionFrom(
    SleepSessionRow row,
    List<SleepStageRow> segments,
    Map<String, dynamic>? edit,
    Duration? utcOffset,
  ) {
    final original = SleepSession(
      start: row.start,
      end: row.end,
      segments: segments
          .map(
            (s) => SleepSegment(
              start: s.timestamp,
              stage: SleepStage.values[s.stage.clamp(0, 4)],
              minutes: s.minutes,
            ),
          )
          .toList(),
      utcOffset: utcOffset,
    ).withBounds(row.start, row.end);
    if (edit == null) return original;
    return original.withBounds(
      DateTime.parse(edit['start'] as String).toLocal(),
      DateTime.parse(edit['end'] as String).toLocal(),
      confirmedNap: edit['napConfirmed'] as bool?,
    );
  }

  // ----------------------------------------------------------------- scores

  Future<void> saveScore(DailyScore score) => transaction(() async {
    final previous =
        await (select(dailyScores)..where(
              (t) =>
                  t.date.equals(startOfDay(score.date)) &
                  t.kind.equals(score.kind.index),
            ))
            .getSingleOrNull();
    final payload = jsonEncode({
      'value': score.value,
      'summary': score.summary,
      'availability': score.availability.name,
      'evidence': score.evidence?.toJson(),
      'contributors': [
        for (final c in score.contributors)
          {
            'label': c.label,
            'value': c.value,
            'baseline': c.baseline,
            'earned': c.earned,
            'weight': c.weight,
          },
      ],
    });
    final latest =
        await (select(scoreSnapshots)
              ..where(
                (t) =>
                    t.date.equals(startOfDay(score.date)) &
                    t.kind.equals(score.kind.index),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.id)])
              ..limit(1))
            .getSingleOrNull();
    if (latest == null && previous != null) {
      await into(scoreSnapshots).insert(
        ScoreSnapshotsCompanion.insert(
          date: previous.date,
          kind: previous.kind,
          algorithm: previous.algorithm,
          payload: jsonEncode({
            'value': previous.value,
            'summary': previous.summary,
            'contributors': jsonDecode(previous.contributors),
          }),
          recordedAt: previous.calculatedAt ?? DateTime.now(),
        ),
      );
    }
    if (latest?.payload != payload || latest?.algorithm != score.algorithm) {
      await into(scoreSnapshots).insert(
        ScoreSnapshotsCompanion.insert(
          date: startOfDay(score.date),
          kind: score.kind.index,
          algorithm: score.algorithm,
          payload: payload,
          recordedAt: DateTime.now(),
        ),
      );
    }
    await into(dailyScores).insertOnConflictUpdate(
      DailyScoresCompanion.insert(
        date: startOfDay(score.date),
        kind: score.kind.index,
        value: score.value,
        availability: score.availability.index,
        algorithm: Value(score.algorithm),
        calculatedAt: Value(DateTime.now()),
        nightsRecorded: Value(score.nightsRecorded),
        summary: Value(score.summary),
        contributors: Value(
          jsonEncode({
            'evidence': score.evidence?.toJson(),
            'items': score.contributors
                .map(
                  (c) => {
                    'label': c.label,
                    'earned': c.earned,
                    'weight': c.weight,
                    'detail': c.detail,
                    'value': c.value,
                    'baseline': c.baseline,
                  },
                )
                .toList(),
          }),
        ),
      ),
    );
  });

  Future<DailyScore?> scoreFor(ScoreKind kind, DateTime date) async {
    final row =
        await (select(dailyScores)
              ..where((t) => t.date.equals(startOfDay(date)))
              ..where((t) => t.kind.equals(kind.index)))
            .getSingleOrNull();
    return row == null ? null : _hydrateScore(row);
  }

  Stream<List<DailyScore>> watchScoresFor(DateTime date) {
    return (select(dailyScores)..where((t) => t.date.equals(startOfDay(date))))
        .watch()
        .map((rows) => rows.map(_hydrateScore).toList());
  }

  Future<List<DailyScore>> scoresBetween(
    ScoreKind kind,
    DateTime from,
    DateTime to,
  ) async {
    final rows =
        await (select(dailyScores)
              ..where((t) => t.kind.equals(kind.index))
              ..where((t) => t.date.isBiggerOrEqualValue(startOfDay(from)))
              ..where((t) => t.date.isSmallerThanValue(to))
              ..orderBy([(t) => OrderingTerm(expression: t.date)]))
            .get();
    return rows.map(_hydrateScore).toList();
  }

  DailyScore _hydrateScore(DailyScoreRow row) {
    final payload = jsonDecode(row.contributors);
    final decoded = payload is List
        ? payload
        : (payload as Map)['items'] as List;
    final evidence = payload is Map ? payload['evidence'] : null;
    return DailyScore(
      kind: ScoreKind.values[row.kind.clamp(0, 2)],
      date: row.date,
      value: row.value,
      availability: ScoreAvailability.values[row.availability.clamp(0, 2)],
      nightsRecorded: row.nightsRecorded,
      // Not a stored column, and it should not be one: how many nights a
      // baseline needs is a constant of this app, not a property of a
      // particular day. Omitting it here meant every score read back from
      // the database claimed it needed zero nights — so the ring read
      // "of 0 nights" while the summary beside it said "0 of 7".
      nightsRequired: ScoreEngine.requiredNights,
      summary: row.summary,
      algorithm: row.algorithm,
      calculatedAt: row.calculatedAt,
      evidence: evidence is Map
          ? ReadinessEvidence.fromJson(evidence.cast<String, dynamic>())
          : null,
      contributors: decoded
          .cast<Map<String, dynamic>>()
          .map(
            (c) => ScoreContributor(
              label: c['label'] as String,
              earned: (c['earned'] as num).toDouble(),
              weight: (c['weight'] as num).toDouble(),
              detail: c['detail'] as String,
              value: (c['value'] as num?)?.toDouble(),
              baseline: (c['baseline'] as num?)?.toDouble(),
            ),
          )
          .toList(),
    );
  }

  // ------------------------------------------------------------ sync states

  Future<void> markStreamSynced(MetricStream stream, DateTime at) async {
    await into(syncStates).insertOnConflictUpdate(
      SyncStatesCompanion.insert(
        stream: stream.name,
        lastSyncedAt: Value(at),
        lastError: const Value(null),
      ),
    );
  }

  Future<void> markStreamError(MetricStream stream, String error) async {
    await into(syncStates).insertOnConflictUpdate(
      SyncStatesCompanion.insert(stream: stream.name, lastError: Value(error)),
    );
  }

  Stream<Map<MetricStream, DateTime?>> watchSyncStates() {
    return select(syncStates).watch().map((rows) {
      final map = <MetricStream, DateTime?>{};
      for (final row in rows) {
        final stream = MetricStream.values
            .where((s) => s.name == row.stream)
            .firstOrNull;
        if (stream != null) map[stream] = row.lastSyncedAt;
      }
      return map;
    });
  }

  // ----------------------------------------------------------- health store

  /// Records that the window ending at [at] reached the platform health
  /// store, clearing any error the previous pass left behind.
  Future<void> markHealthMirrored(DateTime at) async {
    await savePreferences(
      PreferencesCompanion(
        healthLastMirroredAt: Value(at),
        healthLastError: const Value(null),
      ),
    );
  }

  /// Leaves the watermark alone: a failed pass has not written that window,
  /// so the next attempt must cover it again.
  Future<void> markHealthMirrorError(String error) async {
    await savePreferences(PreferencesCompanion(healthLastError: Value(error)));
  }

  // ------------------------------------------------------------------- tags

  Future<void> addTag(String kind, {String note = '', DateTime? at}) async {
    await into(dayTags).insert(
      DayTagsCompanion.insert(
        timestamp: at ?? DateTime.now(),
        kind: kind,
        note: Value(note),
      ),
    );
  }

  Future<void> deleteTag(int id) async {
    await (delete(dayTags)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<DayTagRow>> watchTagsBetween(DateTime from, DateTime to) {
    return (select(dayTags)
          ..where((t) => t.timestamp.isBiggerOrEqualValue(from))
          ..where((t) => t.timestamp.isSmallerThanValue(to))
          ..orderBy([(t) => OrderingTerm(expression: t.timestamp)]))
        .watch();
  }

  Future<List<DayTagRow>> tagsBetween(DateTime from, DateTime to) {
    return (select(dayTags)
          ..where((t) => t.timestamp.isBiggerOrEqualValue(from))
          ..where((t) => t.timestamp.isSmallerThanValue(to)))
        .get();
  }

  /// The calendar days between [from] and [to] marked with [kind].
  Future<Set<DateTime>> daysTagged(
    String kind,
    DateTime from,
    DateTime to,
  ) async {
    final rows =
        await (select(dayTags)
              ..where((t) => t.kind.equals(kind))
              ..where((t) => t.timestamp.isBiggerOrEqualValue(from))
              ..where((t) => t.timestamp.isSmallerThanValue(to)))
            .get();
    return {for (final row in rows) startOfDay(row.timestamp)};
  }

  // --------------------------------------------------------------- workouts

  Future<void> upsertWorkouts(List<WorkoutsCompanion> items) async {
    if (items.isEmpty) return;
    await batch((b) => b.insertAllOnConflictUpdate(workouts, items));
  }

  /// Sessions starting in [from]–[to], leaving out the ones the wearer said
  /// were not workouts.
  Stream<List<WorkoutRow>> watchWorkoutsBetween(DateTime from, DateTime to) {
    return (select(workouts)
          ..where((t) => t.start.isBiggerOrEqualValue(from))
          ..where((t) => t.start.isSmallerThanValue(to))
          ..where((t) => t.dismissed.equals(false))
          ..orderBy([(t) => OrderingTerm(expression: t.start)]))
        .watch();
  }

  Future<void> deleteWorkout(DateTime start) async {
    await (delete(workouts)..where((t) => t.start.equals(start))).go();
  }

  Future<List<DetectedWorkout>> workoutsForDay(DateTime day) =>
      workoutsBetween(startOfDay(day), endOfDay(day));

  /// Whether anything at all is stored for [day], dismissed or not. Telling
  /// "nothing was found" from "everything found was dismissed" is what stops a
  /// dismissed session being found again on the fly.
  Future<bool> hasWorkoutRows(DateTime day) async {
    final rows =
        await (select(workouts)
              ..where((t) => t.start.isBiggerOrEqualValue(startOfDay(day)))
              ..where((t) => t.start.isSmallerThanValue(endOfDay(day)))
              ..limit(1))
            .get();
    return rows.isNotEmpty;
  }

  Stream<List<DetectedWorkout>> watchWorkoutsForDay(DateTime day) =>
      watchSessions(startOfDay(day), endOfDay(day));

  /// Sessions starting in [from]–[to], oldest first, as the app's own model.
  Stream<List<DetectedWorkout>> watchSessions(DateTime from, DateTime to) {
    return watchWorkoutsBetween(
      from,
      to,
    ).map((rows) => rows.map(_workoutFromRow).toList());
  }

  Future<List<DetectedWorkout>> workoutsBetween(
    DateTime from,
    DateTime to,
  ) async {
    final rows =
        await (select(workouts)
              ..where((t) => t.start.isBiggerOrEqualValue(from))
              ..where((t) => t.start.isSmallerThanValue(to))
              ..where((t) => t.dismissed.equals(false))
              ..orderBy([(t) => OrderingTerm(expression: t.start)]))
            .get();
    return rows.map(_workoutFromRow).toList();
  }

  DetectedWorkout _workoutFromRow(WorkoutRow row) {
    return DetectedWorkout(
      start: row.start,
      end: row.end,
      kind: WorkoutKind.fromName(row.kind),
      steps: row.steps,
      calories: row.calories,
      averageHeartRate: row.averageHeartRate,
      peakHeartRate: row.peakHeartRate,
      origin: WorkoutOrigin.fromName(row.origin),
      confirmed: row.confirmed,
      confidence: row.confidence,
      features: WorkoutFeatures.fromJson(row.featuresJson),
      caloriesFromHeartRate: row.caloriesFromHeartRate,
    );
  }

  WorkoutsCompanion _workoutCompanion(
    DetectedWorkout w, {
    String? healthRecordKey,
  }) {
    return WorkoutsCompanion.insert(
      start: w.start,
      end: w.end,
      kind: w.kind.name,
      steps: Value(w.steps),
      calories: Value(w.calories),
      averageHeartRate: Value(w.averageHeartRate),
      peakHeartRate: Value(w.peakHeartRate),
      autoDetected: Value(w.origin.isDetection),
      origin: Value(w.origin.name),
      healthRecordKey: Value(healthRecordKey),
      confirmed: Value(w.confirmed),
      confidence: Value(w.confidence),
      featuresJson: Value(w.features.toJson()),
      caloriesFromHeartRate: Value(w.caloriesFromHeartRate),
    );
  }

  /// Whether a stored session belongs to the wearer rather than to the
  /// detector. These are never deleted by a re-sync.
  bool _isPinned(WorkoutRow row) =>
      row.confirmed ||
      row.dismissed ||
      !WorkoutOrigin.fromName(row.origin).isDetection;

  /// Two spans are the same session if they share most of the shorter one.
  /// Detection is by the hour and a re-sync can move an edge, so exact
  /// equality of start times is the wrong test.
  bool _sameSession(
    WorkoutRow row,
    DetectedWorkout item, {
    double overlapFraction = 0.3,
  }) {
    final from = row.start.isAfter(item.start) ? row.start : item.start;
    final to = row.end.isBefore(item.end) ? row.end : item.end;
    if (!to.isAfter(from)) return false;
    final shorter = row.end.difference(row.start) < item.duration
        ? row.end.difference(row.start)
        : item.duration;
    return to.difference(from).inMicroseconds >=
        shorter.inMicroseconds * overlapFraction;
  }

  bool _matchesImportedWorkout(WorkoutRow row, DetectedWorkout item) =>
      row.start.millisecondsSinceEpoch ~/ 1000 ==
          item.start.millisecondsSinceEpoch ~/ 1000 ||
      _sameSession(row, item, overlapFraction: 0.5);

  /// Stores external sessions through the same history used by ring and manual
  /// workouts. User decisions and existing imports take precedence.
  Future<int> importHealthWorkouts(
    List<({String key, DetectedWorkout workout})> items,
  ) async {
    return transaction(() async {
      var added = 0;
      for (final (:key, :workout) in items) {
        if (!workout.end.isAfter(workout.start)) continue;
        final known = await (select(
          workouts,
        )..where((t) => t.healthRecordKey.equals(key))).getSingleOrNull();
        if (known != null) continue;

        final overlapping =
            await (select(workouts)
                  ..where(
                    (t) =>
                        t.start.isSmallerThanValue(workout.end) |
                        t.start.equals(workout.start),
                  )
                  ..where(
                    (t) =>
                        t.end.isBiggerThanValue(workout.start) |
                        t.start.equals(workout.start),
                  ))
                .get();
        final matches = overlapping
            .where((row) => _matchesImportedWorkout(row, workout))
            .toList();
        if (matches.any(_isPinned)) continue;
        if (matches.isNotEmpty) {
          await (delete(
            workouts,
          )..where((t) => t.start.isIn(matches.map((row) => row.start)))).go();
        }
        await into(
          workouts,
        ).insert(_workoutCompanion(workout, healthRecordKey: key));
        added++;
      }
      return added;
    });
  }

  Future<List<WorkoutRow>> _importsCrossingMidnight(DateTime dayStart) {
    return (select(workouts)
          ..where((t) => t.origin.equals(WorkoutOrigin.imported.name))
          ..where((t) => t.start.isSmallerThanValue(dayStart))
          ..where((t) => t.end.isBiggerThanValue(dayStart)))
        .get();
  }

  Future<List<DetectedWorkout>> excludeCrossMidnightImports(
    DateTime day,
    List<DetectedWorkout> detections,
  ) async {
    if (detections.isEmpty) return detections;
    final imports = await _importsCrossingMidnight(startOfDay(day));
    return [
      for (final item in detections)
        if (!imports.any((row) => _matchesImportedWorkout(row, item))) item,
    ];
  }

  /// Replaces what was *detected* for [day] with [items].
  ///
  /// Detection reruns on every sync, over days it has seen before, so it must
  /// never be allowed to undo what the wearer has done. A session they have
  /// labelled, dismissed or recorded themselves is left in place: a labelled
  /// one is brought up to date with the newly measured figures but keeps its
  /// kind, and a recorded or dismissed one is left exactly as it is. Anything
  /// else is dropped and rewritten from [items].
  Future<void> replaceWorkoutsForDay(
    DateTime day,
    List<DetectedWorkout> items,
  ) async {
    final from = startOfDay(day);
    final to = endOfDay(day);
    await transaction(() async {
      final existing =
          await (select(workouts)
                ..where((t) => t.start.isBiggerOrEqualValue(from))
                ..where((t) => t.start.isSmallerThanValue(to)))
              .get();
      final pinned = existing.where(_isPinned).toList();
      pinned.addAll(await _importsCrossingMidnight(from));
      final stale = [
        for (final row in existing)
          if (!_isPinned(row)) row.start,
      ];
      if (stale.isNotEmpty) {
        await (delete(workouts)..where((t) => t.start.isIn(stale))).go();
      }

      final fresh = <WorkoutsCompanion>[];
      for (final item in items) {
        final owner = pinned
            .where(
              (row) =>
                  WorkoutOrigin.fromName(row.origin) == WorkoutOrigin.imported
                  ? _matchesImportedWorkout(row, item)
                  : _sameSession(row, item),
            )
            .firstOrNull;
        if (owner == null) {
          fresh.add(_workoutCompanion(item));
          continue;
        }
        final isDetection =
            !owner.dismissed &&
            WorkoutOrigin.fromName(owner.origin).isDetection;
        if (!isDetection) continue;
        await (update(
          workouts,
        )..where((t) => t.start.equals(owner.start))).write(
          WorkoutsCompanion(
            end: Value(item.end),
            steps: Value(item.steps),
            calories: Value(item.calories),
            averageHeartRate: Value(item.averageHeartRate),
            peakHeartRate: Value(item.peakHeartRate),
            featuresJson: Value(item.features.toJson()),
            caloriesFromHeartRate: Value(item.caloriesFromHeartRate),
          ),
        );
      }
      if (fresh.isEmpty) return;
      await batch((b) => b.insertAll(workouts, fresh));
    });
  }

  /// Saves a session the wearer recorded, replacing any earlier version of it.
  Future<void> saveRecordedWorkout(DetectedWorkout workout) async {
    await transaction(() async {
      // Anything the detector already found for the same stretch is this
      // session seen through a coarser lens.
      final overlapping =
          await (select(workouts)
                ..where((t) => t.start.isSmallerThanValue(workout.end))
                ..where((t) => t.end.isBiggerThanValue(workout.start)))
              .get();
      final superseded = [
        for (final row in overlapping)
          if (WorkoutOrigin.fromName(row.origin) == WorkoutOrigin.imported
              ? !row.dismissed && _matchesImportedWorkout(row, workout)
              : !row.confirmed &&
                    !row.dismissed &&
                    WorkoutOrigin.fromName(row.origin).isDetection &&
                    _sameSession(row, workout))
            row.start,
      ];
      if (superseded.isNotEmpty) {
        await (delete(workouts)..where((t) => t.start.isIn(superseded))).go();
      }
      await into(workouts).insertOnConflictUpdate(_workoutCompanion(workout));
    });
  }

  /// Records what the wearer said a session was.
  Future<void> confirmWorkout(DateTime start, WorkoutKind kind) async {
    await (update(workouts)..where((t) => t.start.equals(start))).write(
      WorkoutsCompanion(
        kind: Value(kind.name),
        confirmed: const Value(true),
        confidence: const Value(null),
        dismissed: const Value(false),
      ),
    );
  }

  /// "Not a workout." The row stays, hidden, so the stretch is not found again.
  Future<void> dismissWorkout(DateTime start) async {
    await (update(workouts)..where((t) => t.start.equals(start))).write(
      const WorkoutsCompanion(dismissed: Value(true)),
    );
  }

  /// Everything the wearer has labelled, for the classifier to learn from.
  /// Newest first and bounded: the oldest sessions say least about how the
  /// wearer trains now.
  Future<List<LabelledWorkout>> labelledWorkouts({int limit = 600}) async {
    final rows =
        await (select(workouts)
              ..where((t) => t.confirmed.equals(true))
              ..where((t) => t.dismissed.equals(false))
              ..orderBy([
                (t) =>
                    OrderingTerm(expression: t.start, mode: OrderingMode.desc),
              ])
              ..limit(limit))
            .get();
    return [
      for (final row in rows)
        if (WorkoutFeatures.fromJson(row.featuresJson).isNotEmpty)
          LabelledWorkout(
            kind: WorkoutKind.fromName(row.kind),
            features: WorkoutFeatures.fromJson(row.featuresJson),
          ),
    ];
  }

  /// Sessions since [since] that nobody has said anything about.
  Stream<List<DetectedWorkout>> watchUnconfirmedWorkouts(DateTime since) {
    return (select(workouts)
          ..where((t) => t.start.isBiggerOrEqualValue(since))
          ..where((t) => t.confirmed.equals(false))
          ..where((t) => t.dismissed.equals(false))
          ..orderBy([
            (t) => OrderingTerm(expression: t.start, mode: OrderingMode.desc),
          ]))
        .watch()
        .map((rows) => rows.map(_workoutFromRow).toList());
  }

  /// The hardest effort the wearer's sessions show, for learning their
  /// maximum heart rate — or null until there is enough to believe.
  ///
  /// The *second*-highest session peak, not the highest: one session's peak
  /// can be a loose ring misreading, and two sessions agreeing cannot. With
  /// fewer than two there is nothing to cross-check, so the age-predicted
  /// maximum stands.
  Future<int?> observedPeakHeartRate() async {
    final rows =
        await (select(workouts)
              ..where((t) => t.peakHeartRate.isNotNull())
              ..where((t) => t.dismissed.equals(false))
              ..orderBy([
                (t) => OrderingTerm(
                  expression: t.peakHeartRate,
                  mode: OrderingMode.desc,
                ),
              ])
              ..limit(2))
            .get();
    if (rows.length < 2) return null;
    return rows[1].peakHeartRate;
  }

  // ------------------------------------------------------ recording a workout

  Future<({DateTime start, WorkoutKind? kind})?> activeWorkout() async {
    final row = await _ensurePreferences();
    final start = row.activeWorkoutStart;
    if (start == null) return null;
    final name = row.activeWorkoutKind;
    return (
      start: start,
      kind: name == null ? null : WorkoutKind.fromName(name),
    );
  }

  Future<void> setActiveWorkout(DateTime? start, WorkoutKind? kind) async {
    await _ensurePreferences();
    await (update(preferences)..where((t) => t.id.equals(0))).write(
      PreferencesCompanion(
        activeWorkoutStart: Value(start),
        activeWorkoutKind: Value(start == null ? null : kind?.name),
      ),
    );
  }

  // ----------------------------------------------------------------- alarms

  Future<List<RingAlarm>> getAlarms() async {
    final rows = await select(alarms).get();
    return rows
        .map(
          (r) => RingAlarm(
            hour: r.hour,
            minute: r.minute,
            enabled: r.enabled,
            weekdayMask: r.weekdayMask,
            label: r.label,
          ),
        )
        .toList();
  }

  Stream<List<AlarmRow>> watchAlarms() => select(alarms).watch();

  Future<void> replaceAlarms(List<RingAlarm> items) async {
    await transaction(() async {
      await delete(alarms).go();
      for (final alarm in items) {
        await into(alarms).insert(
          AlarmsCompanion.insert(
            hour: alarm.hour,
            minute: alarm.minute,
            weekdayMask: Value(alarm.weekdayMask),
            enabled: Value(alarm.enabled),
            label: Value(alarm.label),
          ),
        );
      }
    });
  }

  Future<void> patchDocument(
    String key,
    Map<String, Object?> patch, {
    bool healthData = true,
  }) => transaction(() async {
    final existing = await document(key) ?? {};
    await putDocument(key, {...existing, ...patch}, healthData: healthData);
  });

  Future<List<SampleEvidenceRow>> evidenceBetween(DateTime from, DateTime to) =>
      (select(sampleEvidence)..where(
            (t) =>
                t.timestamp.isBiggerOrEqualValue(from) &
                t.timestamp.isSmallerThanValue(to),
          ))
          .get();

  Future<Map<String, dynamic>?> document(String key) async {
    final row = await (select(
      localDocuments,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row == null
        ? null
        : (jsonDecode(row.payload) as Map).cast<String, dynamic>();
  }

  Future<void> putDocument(
    String key,
    Map<String, Object?> payload, {
    bool healthData = true,
  }) => into(localDocuments).insertOnConflictUpdate(
    LocalDocumentsCompanion.insert(
      key: key,
      payload: jsonEncode(payload),
      healthData: Value(healthData),
      updatedAt: DateTime.now(),
    ),
  );

  Future<void> removeDocument(String key) =>
      (delete(localDocuments)..where((t) => t.key.equals(key))).go();

  Future<List<LocalDocumentRow>> documentsWithPrefix(String prefix) =>
      (select(localDocuments)
            ..where((t) => t.key.like('$prefix%'))
            ..orderBy([(t) => OrderingTerm(expression: t.key)]))
          .get();

  Stream<List<LocalDocumentRow>> watchDocuments() =>
      select(localDocuments).watch();

  Future<void> recordEvidence(
    MetricStream stream,
    Iterable<DateTime> times, {
    String? firmware,
    String? hardware,
  }) async {
    final definition = switch (stream) {
      MetricStream.hrv => 'colmi-hrv-vendor-unverified',
      MetricStream.spO2 => 'colmi-hourly-min-max',
      MetricStream.sleep => 'colmi-firmware-stages',
      _ => 'colmi-${stream.name}-v1',
    };
    final now = DateTime.now();
    await batch(
      (b) => b.insertAllOnConflictUpdate(sampleEvidence, [
        for (final time in times)
          SampleEvidenceCompanion.insert(
            stream: stream.name,
            timestamp: time,
            firmware: Value(firmware),
            hardware: Value(hardware),
            definition: definition,
            observedAt: now,
          ),
      ]),
    );
  }

  Future<void> recordCoverage(
    MetricStream stream,
    DateTime day,
    String outcome,
  ) => into(syncCoverage).insertOnConflictUpdate(
    SyncCoverageCompanion.insert(
      stream: stream.name,
      requestedDay: startOfDay(day),
      outcome: outcome,
      observedAt: DateTime.now(),
    ),
  );

  // ------------------------------------------------------------ maintenance

  Future<void> deleteAllHealthData() async {
    await transaction(() async {
      await (delete(
        localDocuments,
      )..where((t) => t.healthData.equals(true))).go();
      await delete(sampleEvidence).go();
      await delete(syncCoverage).go();
      await delete(scoreSnapshots).go();
      await delete(heartRateSamples).go();
      await delete(spO2Samples).go();
      await delete(hrvSamples).go();
      await delete(stressSamples).go();
      await delete(temperatureSamples).go();
      await delete(activityIntervals).go();
      await delete(sleepSessions).go();
      await delete(sleepStageSegments).go();
      await delete(dailyScores).go();
      await delete(workouts).go();
      await delete(dayTags).go();
      await delete(syncStates).go();
    });
  }
}

QueryExecutor _openConnection() => driftDatabase(name: 'ring_companion');
