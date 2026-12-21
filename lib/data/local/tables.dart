import 'package:drift/drift.dart';

/// Sample tables use their timestamp as the primary key so a re-synced day
/// upserts in place instead of duplicating. The ring re-sends whole days
/// routinely, so this is load-bearing rather than defensive.

@DataClassName('DeviceRow')
class Devices extends Table {
  TextColumn get deviceId => text()();
  TextColumn get name => text()();
  DateTimeColumn get pairedAt => dateTime()();
  DateTimeColumn get lastConnectedAt => dateTime().nullable()();
  TextColumn get firmwareRevision => text().nullable()();
  TextColumn get hardwareRevision => text().nullable()();
  IntColumn get battery => integer().nullable()();
  DateTimeColumn get batteryReadAt => dateTime().nullable()();

  /// The finish the user told us this ring is, by [RingFinish] name. Null
  /// until they have been asked — which is what drives the asking.
  TextColumn get finish => text().nullable()();
  BoolColumn get charging => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {deviceId};
}

/// Every *change* in the charge the ring reports.
///
/// One row per change rather than per poll: this firmware answers 100 for
/// days and then collapses, so the shape of the discharge is the only thing
/// worth keeping, and it is what tells a ring that is genuinely full from one
/// that has stopped telling the truth.
@DataClassName('BatteryReadingRow')
class BatteryReadings extends Table {
  DateTimeColumn get timestamp => dateTime()();
  IntColumn get level => integer()();
  BoolColumn get charging => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {timestamp};
}

@DataClassName('HeartRateRow')
class HeartRateSamples extends Table {
  DateTimeColumn get timestamp => dateTime()();
  IntColumn get bpm => integer()();

  /// 0 = periodic log, 1 = live session, 2 = manual spot check. Resting heart
  /// rate is derived from log samples only; the others are too noisy.
  IntColumn get source => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {timestamp};
}

@DataClassName('SpO2Row')
class SpO2Samples extends Table {
  DateTimeColumn get timestamp => dateTime()();
  IntColumn get minValue => integer()();
  IntColumn get maxValue => integer()();

  @override
  Set<Column> get primaryKey => {timestamp};
}

@DataClassName('HrvRow')
class HrvSamples extends Table {
  DateTimeColumn get timestamp => dateTime()();
  IntColumn get milliseconds => integer()();

  @override
  Set<Column> get primaryKey => {timestamp};
}

@DataClassName('StressRow')
class StressSamples extends Table {
  DateTimeColumn get timestamp => dateTime()();
  IntColumn get value => integer()();

  @override
  Set<Column> get primaryKey => {timestamp};
}

@DataClassName('TemperatureRow')
class TemperatureSamples extends Table {
  DateTimeColumn get timestamp => dateTime()();
  RealColumn get celsius => real()();

  @override
  Set<Column> get primaryKey => {timestamp};
}

@DataClassName('ActivityIntervalRow')
class ActivityIntervals extends Table {
  DateTimeColumn get timestamp => dateTime()();
  IntColumn get steps => integer()();
  IntColumn get calories => integer()();
  IntColumn get distanceMeters => integer()();

  @override
  Set<Column> get primaryKey => {timestamp};
}

@DataClassName('SleepSessionRow')
class SleepSessions extends Table {
  DateTimeColumn get start => dateTime()();
  DateTimeColumn get end => dateTime()();

  /// The morning you woke up — the day this night is filed under.
  DateTimeColumn get night => dateTime()();
  IntColumn get asleepMinutes => integer()();
  IntColumn get inBedMinutes => integer()();
  IntColumn get deepMinutes => integer()();
  IntColumn get lightMinutes => integer()();
  IntColumn get remMinutes => integer()();
  IntColumn get awakeMinutes => integer()();
  IntColumn get latencyMinutes => integer()();
  IntColumn get wakeEpisodes => integer()();

  @override
  Set<Column> get primaryKey => {start};
}

@DataClassName('SleepStageRow')
class SleepStageSegments extends Table {
  DateTimeColumn get timestamp => dateTime()();
  DateTimeColumn get sessionStart => dateTime()();
  IntColumn get stage => integer()();
  IntColumn get minutes => integer()();

  @override
  Set<Column> get primaryKey => {timestamp};
}

@DataClassName('DailyScoreRow')
class DailyScores extends Table {
  TextColumn get algorithm => text().withDefault(const Constant('legacy-v1'))();
  DateTimeColumn get calculatedAt => dateTime().nullable()();
  DateTimeColumn get date => dateTime()();

  /// 0 = readiness, 1 = sleep, 2 = activity.
  IntColumn get kind => integer()();
  IntColumn get value => integer()();

  /// 0 = ready, 1 = building baseline, 2 = no data.
  IntColumn get availability => integer()();
  IntColumn get nightsRecorded => integer().withDefault(const Constant(0))();
  TextColumn get summary => text().withDefault(const Constant(''))();

  /// Contributors serialised as JSON. A score you cannot explain later is a
  /// number, not an insight, so the breakdown is stored with the value.
  TextColumn get contributors => text().withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {date, kind};
}

@DataClassName('DayTagRow')
class DayTags extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get kind => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
}

@DataClassName('WorkoutRow')
class Workouts extends Table {
  DateTimeColumn get start => dateTime()();
  DateTimeColumn get end => dateTime()();
  TextColumn get kind => text()();
  IntColumn get steps => integer().withDefault(const Constant(0))();
  IntColumn get calories => integer().withDefault(const Constant(0))();
  IntColumn get averageHeartRate => integer().nullable()();

  /// Detected automatically from movement rather than logged by hand.
  BoolColumn get autoDetected => boolean().withDefault(const Constant(true))();

  /// Hardest effort of the session, in bpm. What the maximum heart rate is
  /// learned from, so it is kept whatever the session turns out to be.
  IntColumn get peakHeartRate => integer().nullable()();

  /// How the session came to be on record, by `WorkoutOrigin` name. Decides
  /// what a re-sync may do to it: see `AppDatabase.replaceWorkoutsForDay`.
  TextColumn get origin => text().withDefault(const Constant('steps'))();

  TextColumn get healthRecordKey => text().nullable()();

  /// The kind came from the wearer or a health-store import. Classifier
  /// training also requires ring-derived features.
  BoolColumn get confirmed => boolean().withDefault(const Constant(false))();

  /// "Not a workout." Kept rather than deleted, so the same stretch is not
  /// found and asked about again on the next sync.
  BoolColumn get dismissed => boolean().withDefault(const Constant(false))();

  /// For a guess: how far ahead of the next-best kind it was.
  RealColumn get confidence => real().nullable()();

  /// What the session looked like, as `WorkoutFeatures` JSON. Kept in place of
  /// the samples it was measured from, so a better classifier can be run over
  /// every labelled session without having kept the sensor data.
  TextColumn get featuresJson => text().withDefault(const Constant('{}'))();

  /// Whether `calories` was worked out from heart rate rather than taken from
  /// the ring's step-derived counter.
  BoolColumn get caloriesFromHeartRate =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {start};
}

@DataClassName('AlarmRow')
class Alarms extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get hour => integer()();
  IntColumn get minute => integer()();
  IntColumn get weekdayMask => integer().withDefault(const Constant(0x7f))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  TextColumn get label => text().withDefault(const Constant(''))();
}

/// Per-stream freshness. Lets a resumed sync fetch only the gap, and lets the
/// UI say which sensor is stale rather than showing one opaque timestamp.
@DataClassName('SyncStateRow')
class SyncStates extends Table {
  TextColumn get stream => text()();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {stream};
}

@DataClassName('PreferenceRow')
class Preferences extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();
  BoolColumn get onboardingComplete =>
      boolean().withDefault(const Constant(false))();
  IntColumn get heightCm => integer().withDefault(const Constant(175))();
  IntColumn get weightKg => integer().withDefault(const Constant(70))();
  IntColumn get age => integer().withDefault(const Constant(30))();
  IntColumn get sex => integer().withDefault(const Constant(1))();
  IntColumn get stepGoal => integer().withDefault(const Constant(8000))();
  IntColumn get sleepGoalMinutes =>
      integer().withDefault(const Constant(480))();

  /// Active kilocalories, not total daily energy.
  ///
  /// The ring only reports energy derived from steps, so this is compared
  /// against movement alone — never against basal metabolism. The old 2200
  /// default was a whole-day budget, which no step count could ever reach and
  /// which held the activity score near zero for everybody.
  IntColumn get calorieGoal => integer().withDefault(const Constant(500))();
  IntColumn get bedtimeHour => integer().withDefault(const Constant(23))();
  IntColumn get bedtimeMinute => integer().withDefault(const Constant(0))();
  BoolColumn get bedtimeReminder =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get morningSummary =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get moveReminders => boolean().withDefault(const Constant(true))();
  BoolColumn get lowBatteryAlert =>
      boolean().withDefault(const Constant(true))();

  /// Hold the ring's connection while the app is not on screen.
  ///
  /// Android stops an app's process soon after it leaves the foreground, and
  /// a stopped process cannot read the ring: the charge, the day's data and
  /// the moments the ring goes on and off the charger are then seen only when
  /// the app happens to be open. Staying alive costs a standing notification,
  /// so it can be turned off. On by default because without it the rest of
  /// the app is working from a record with most of its days missing.
  BoolColumn get connectionPaused =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get keepConnectedInBackground =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get cycleInsights =>
      boolean().withDefault(const Constant(false))();
  IntColumn get backfillDays => integer().withDefault(const Constant(7))();
  IntColumn get themeMode => integer().withDefault(const Constant(0))();

  /// Mirror the local record into Health Connect / Apple Health.
  ///
  /// Off until asked for: besides export, this is the only way data leaves
  /// the device, so it is never something the app starts doing on its own.
  /// Which *types* travel is left to the platform's own permission screen
  /// rather than duplicated here, where the two could disagree.
  BoolColumn get healthSyncEnabled =>
      boolean().withDefault(const Constant(false))();

  /// End of the window last written out. One watermark rather than the
  /// per-stream table [SyncStates] uses: ring streams arrive independently
  /// over separate BLE commands, but the mirror runs as a single pass over a
  /// single window.
  DateTimeColumn get healthLastMirroredAt => dateTime().nullable()();
  TextColumn get healthLastError => text().nullable()();

  /// JSON array of trained gesture templates for accelerometer matching.
  TextColumn get gestureTemplatesJson =>
      text().withDefault(const Constant('[]'))();

  /// A workout the wearer started in the app and has not yet ended. Held here
  /// rather than in memory so that closing the app does not lose it — what the
  /// ring logged meanwhile is still there to be read once it is finished.
  DateTimeColumn get activeWorkoutStart => dateTime().nullable()();

  /// What they said it was, by `WorkoutKind` name, or null for "decide later".
  TextColumn get activeWorkoutKind => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Versioned local feature documents. Typed domain services own each payload.
@DataClassName('LocalDocumentRow')
class LocalDocuments extends Table {
  TextColumn get key => text()();
  TextColumn get payload => text()();
  BoolColumn get healthData => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {key};
}

@DataClassName('SampleEvidenceRow')
class SampleEvidence extends Table {
  TextColumn get stream => text()();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get firmware => text().nullable()();
  TextColumn get hardware => text().nullable()();
  TextColumn get definition => text()();
  DateTimeColumn get observedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {stream, timestamp};
}

@DataClassName('CoverageRow')
class SyncCoverage extends Table {
  TextColumn get stream => text()();
  DateTimeColumn get requestedDay => dateTime()();
  TextColumn get outcome => text()();
  DateTimeColumn get observedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {stream, requestedDay};
}

@DataClassName('ScoreSnapshotRow')
class ScoreSnapshots extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get kind => integer()();
  TextColumn get algorithm => text()();
  TextColumn get payload => text()();
  DateTimeColumn get recordedAt => dateTime()();
}
