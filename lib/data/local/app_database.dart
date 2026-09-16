import 'dart:convert';

import 'package:colmi_portal/data/local/tables.dart';
import 'package:colmi_portal/domain/models/gesture_storage.dart';
import 'package:colmi_portal/domain/models/ring_alarm.dart';
import 'package:colmi_portal/domain/models/samples.dart';
import 'package:colmi_portal/domain/models/scores.dart';
import 'package:colmi_portal/domain/services/score_engine.dart';
import 'package:colmi_portal/domain/models/sleep.dart';
import 'package:colmi_portal/domain/models/user_profile.dart';
import 'package:colmi_portal/domain/services/gesture_recognizer.dart';
import 'package:colmi_portal/domain/services/workout_detector.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

DateTime startOfDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime endOfDay(DateTime value) =>
    startOfDay(value).add(const Duration(days: 1));

@DriftDatabase(
  tables: [
    Devices,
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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 5;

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
          if (from < 3) {
            await m.addColumn(
              preferences,
              preferences.gestureTemplatesJson,
            );
          }
          if (from < 4) {
            // The calorie goal used to be a whole-day energy budget, back
            // when the ring's step-derived counter was misread as
            // kilocalories. It is an active-calorie target now, and 2200 of
            // those is unreachable. Only the untouched default is moved —
            // anyone who set their own number keeps it.
            await (update(preferences)
                  ..where((t) => t.calorieGoal.equals(2200)))
                .write(const PreferencesCompanion(calorieGoal: Value(500)));
          }
          if (from < 5) {
            await m.addColumn(preferences, preferences.healthSyncEnabled);
            await m.addColumn(preferences, preferences.healthLastMirroredAt);
            await m.addColumn(preferences, preferences.healthLastError);
          }
        },
      );

  // ------------------------------------------------------------ preferences

  Future<PreferenceRow> _ensurePreferences() async {
    final existing = await (select(preferences)
          ..where((t) => t.id.equals(0)))
        .getSingleOrNull();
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
    await (update(preferences)..where((t) => t.id.equals(0)))
        .write(PreferencesCompanion(onboardingComplete: Value(value)));
  }

  Future<void> savePreferences(PreferencesCompanion companion) async {
    await _ensurePreferences();
    await (update(preferences)..where((t) => t.id.equals(0)))
        .write(companion);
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

  Future<DeviceRow?> getActiveDevice() =>
      (select(devices)..where((t) => t.isActive.equals(true)))
          .getSingleOrNull();

  Stream<DeviceRow?> watchActiveDevice() =>
      (select(devices)..where((t) => t.isActive.equals(true)))
          .watchSingleOrNull();

  Future<void> savePairedDevice({
    required String deviceId,
    required String name,
    String? firmwareRevision,
    String? hardwareRevision,
  }) async {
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
        lastConnectedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> forgetDevice(String deviceId) async {
    await (delete(devices)..where((t) => t.deviceId.equals(deviceId))).go();
  }

  // ----------------------------------------------------------- sample writes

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

  Future<void> upsertTemperatureSamples(
    List<TemperatureSample> samples,
  ) async {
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
            latencyMinutes: s.latencyMinutes,
            wakeEpisodes: s.wakeEpisodes,
          ),
        ),
      );
      for (final session in sessions) {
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
    final rows = await (select(heartRateSamples)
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
    final rows = await (select(spO2Samples)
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
    final rows = await (select(hrvSamples)
          ..where((t) => t.timestamp.isBiggerOrEqualValue(from))
          ..where((t) => t.timestamp.isSmallerThanValue(to))
          ..orderBy([(t) => OrderingTerm(expression: t.timestamp)]))
        .get();
    return rows
        .map(
          (r) => HrvSample(
            timestamp: r.timestamp,
            milliseconds: r.milliseconds,
          ),
        )
        .toList();
  }

  Future<List<StressSample>> stressBetween(
    DateTime from,
    DateTime to,
  ) async {
    final rows = await (select(stressSamples)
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
    final rows = await (select(temperatureSamples)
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
    final rows = await (select(activityIntervals)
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
  Future<SleepSession?> sleepSessionForNight(DateTime night) async {
    final day = startOfDay(night);
    final row = await (select(sleepSessions)
          ..where((t) => t.night.equals(day))
          ..orderBy([
            (t) => OrderingTerm(
                  expression: t.asleepMinutes,
                  mode: OrderingMode.desc,
                ),
          ])
          ..limit(1))
        .getSingleOrNull();
    if (row == null) return null;
    return _hydrateSession(row);
  }

  /// Every staged session for [night] except the main one.
  ///
  /// The ring stages daytime sleep the same way it stages a night, and those
  /// rows were already being written — [sleepSessionForNight] simply took the
  /// longest and dropped the rest on the floor. A nap here is defined by the
  /// data rather than by a clock rule: whatever the ring recorded that was not
  /// your longest sleep of that day.
  Future<List<SleepSession>> napSessionsForNight(DateTime night) async {
    final day = startOfDay(night);
    final rows = await (select(sleepSessions)
          ..where((t) => t.night.equals(day))
          ..orderBy([
            (t) => OrderingTerm(
                  expression: t.asleepMinutes,
                  mode: OrderingMode.desc,
                ),
          ]))
        .get();
    if (rows.length < 2) return const [];
    return Future.wait(rows.skip(1).map(_hydrateSession));
  }

  Future<List<SleepSession>> sleepSessionsBetween(
    DateTime from,
    DateTime to,
  ) async {
    final rows = await (select(sleepSessions)
          ..where((t) => t.night.isBiggerOrEqualValue(startOfDay(from)))
          ..where((t) => t.night.isSmallerThanValue(to))
          ..orderBy([(t) => OrderingTerm(expression: t.night)]))
        .get();
    final sessions = <SleepSession>[];
    for (final row in rows) {
      sessions.add(await _hydrateSession(row));
    }
    return sessions;
  }

  Future<SleepSession> _hydrateSession(SleepSessionRow row) async {
    final segments = await (select(sleepStageSegments)
          ..where((t) => t.sessionStart.equals(row.start))
          ..orderBy([(t) => OrderingTerm(expression: t.timestamp)]))
        .get();
    return SleepSession(
      start: row.start,
      end: row.end,
      segments: segments
          .map(
            (s) => SleepSegment(
              start: s.timestamp,
              stage: SleepStage.values[s.stage.clamp(0, 3)],
              minutes: s.minutes,
            ),
          )
          .toList(),
    );
  }

  // ----------------------------------------------------------------- scores

  Future<void> saveScore(DailyScore score) async {
    await into(dailyScores).insertOnConflictUpdate(
      DailyScoresCompanion.insert(
        date: startOfDay(score.date),
        kind: score.kind.index,
        value: score.value,
        availability: score.availability.index,
        nightsRecorded: Value(score.nightsRecorded),
        summary: Value(score.summary),
        contributors: Value(
          jsonEncode(
            score.contributors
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
          ),
        ),
      ),
    );
  }

  Future<DailyScore?> scoreFor(ScoreKind kind, DateTime date) async {
    final row = await (select(dailyScores)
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
    final rows = await (select(dailyScores)
          ..where((t) => t.kind.equals(kind.index))
          ..where((t) => t.date.isBiggerOrEqualValue(startOfDay(from)))
          ..where((t) => t.date.isSmallerThanValue(to))
          ..orderBy([(t) => OrderingTerm(expression: t.date)]))
        .get();
    return rows.map(_hydrateScore).toList();
  }

  DailyScore _hydrateScore(DailyScoreRow row) {
    final decoded = jsonDecode(row.contributors) as List<dynamic>;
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
      SyncStatesCompanion.insert(
        stream: stream.name,
        lastError: Value(error),
      ),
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
    await savePreferences(
      PreferencesCompanion(healthLastError: Value(error)),
    );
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

  // --------------------------------------------------------------- workouts

  Future<void> upsertWorkouts(List<WorkoutsCompanion> items) async {
    if (items.isEmpty) return;
    await batch((b) => b.insertAllOnConflictUpdate(workouts, items));
  }

  Stream<List<WorkoutRow>> watchWorkoutsBetween(DateTime from, DateTime to) {
    return (select(workouts)
          ..where((t) => t.start.isBiggerOrEqualValue(from))
          ..where((t) => t.start.isSmallerThanValue(to))
          ..orderBy([(t) => OrderingTerm(expression: t.start)]))
        .watch();
  }

  Future<void> deleteWorkout(DateTime start) async {
    await (delete(workouts)..where((t) => t.start.equals(start))).go();
  }

  Future<List<DetectedWorkout>> workoutsForDay(DateTime day) async {
    final from = startOfDay(day);
    final to = endOfDay(day);
    final rows = await (select(workouts)
          ..where((t) => t.start.isBiggerOrEqualValue(from))
          ..where((t) => t.start.isSmallerThanValue(to))
          ..orderBy([(t) => OrderingTerm(expression: t.start)]))
        .get();
    return rows.map(_workoutFromRow).toList();
  }

  Future<List<DetectedWorkout>> workoutsBetween(
    DateTime from,
    DateTime to,
  ) async {
    final rows = await (select(workouts)
          ..where((t) => t.start.isBiggerOrEqualValue(from))
          ..where((t) => t.start.isSmallerThanValue(to))
          ..orderBy([(t) => OrderingTerm(expression: t.start)]))
        .get();
    return rows.map(_workoutFromRow).toList();
  }

  DetectedWorkout _workoutFromRow(WorkoutRow row) {
    return DetectedWorkout(
      start: row.start,
      end: row.end,
      kind: WorkoutKind.values.firstWhere(
        (k) => k.name == row.kind,
        orElse: () => WorkoutKind.other,
      ),
      steps: row.steps,
      calories: row.calories,
      averageHeartRate: row.averageHeartRate,
    );
  }

  Future<void> replaceWorkoutsForDay(
    DateTime day,
    List<DetectedWorkout> items,
  ) async {
    final from = startOfDay(day);
    final to = endOfDay(day);
    await transaction(() async {
      await (delete(workouts)
            ..where((t) => t.start.isBiggerOrEqualValue(from))
            ..where((t) => t.start.isSmallerThanValue(to)))
          .go();
      if (items.isEmpty) return;
      await batch((b) {
        b.insertAll(
          workouts,
          items
              .map(
                (w) => WorkoutsCompanion.insert(
                  start: w.start,
                  end: w.end,
                  kind: w.kind.name,
                  steps: Value(w.steps),
                  calories: Value(w.calories),
                  averageHeartRate: Value(w.averageHeartRate),
                  autoDetected: const Value(true),
                ),
              )
              .toList(),
        );
      });
    });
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

  // ------------------------------------------------------------ maintenance

  Future<void> deleteAllHealthData() async {
    await transaction(() async {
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

QueryExecutor _openConnection() =>
    driftDatabase(name: 'colmi_portal');
