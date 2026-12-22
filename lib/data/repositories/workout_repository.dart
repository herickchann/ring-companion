import 'dart:async';

import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/metrics_repository.dart';
import 'package:ring_companion/domain/models/active_workout.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/effort_bout_detector.dart';
import 'package:ring_companion/domain/services/heart_rate_profile.dart';
import 'package:ring_companion/domain/services/heart_rate_quality.dart';
import 'package:ring_companion/domain/services/motion_features.dart';
import 'package:ring_companion/domain/services/workout_classifier.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
import 'package:ring_companion/domain/services/workout_features.dart';
import 'package:flutter/foundation.dart';

/// Finds workouts in the record, says what they were, and records the ones the
/// wearer starts themselves.
///
/// Kept apart from `RingRepository`, which owns the link to the ring: this
/// needs the ring for exactly two things — to be told when a heart-rate
/// reading or an accelerometer frame arrives, and to be asked to start and
/// stop streaming them — and both come in as plain callbacks.
class WorkoutRepository {
  WorkoutRepository({
    required this.database,
    required this._metrics,
    required this._restingHeartRate,
    required this._beginLiveCapture,
    required this._endLiveCapture,
    required this._syncRing,
    this._detector = const WorkoutDetector(),
    this._effortDetector = const EffortBoutDetector(),
    this._classifier = const WorkoutClassifier(),
    this._extractor = const WorkoutFeatureExtractor(),
  });

  final AppDatabase database;
  final MetricsRepository _metrics;
  final Future<double?> Function() _restingHeartRate;
  final Future<bool> Function() _beginLiveCapture;
  final Future<void> Function() _endLiveCapture;
  final Future<void> Function() _syncRing;
  final WorkoutDetector _detector;
  final EffortBoutDetector _effortDetector;
  final WorkoutClassifier _classifier;
  final WorkoutFeatureExtractor _extractor;

  /// A workout left running is a workout forgotten about. Past this it is
  /// ended at the limit rather than counting the night as exercise.
  static const longestSession = Duration(hours: 6);

  /// Live readings arrive about once a second; a session keeps one in this
  /// many seconds. Enough to redraw the heart-rate trace, and an hour of it
  /// is a few hundred rows rather than several thousand.
  static const _keptEvery = Duration(seconds: 15);

  /// How long after a workout starts before the ring's heart-rate readings
  /// are believed.
  static const _settling = Duration(seconds: 10);

  /// A guard on the in-memory accelerometer buffer: about two hours at the
  /// ring's fastest streaming rate.
  static const _motionCap = 360000;

  // ------------------------------------------------------------- the profile

  /// The wearer's heart as the pipeline reads it: published population values
  /// where nothing has been measured, and their own resting and maximum rates
  /// as the record grows.
  Future<HeartRateProfile> heartRateProfile() async {
    return HeartRateProfile.from(
      await database.getUserProfile(),
      restingBpm: await _restingHeartRate(),
      observedPeakBpm: await database.observedPeakHeartRate(),
    );
  }

  // ----------------------------------------------------------- detection

  /// Looks again at [days] days back from today and rewrites what was
  /// detected. Sessions the wearer has labelled, dismissed or recorded are
  /// kept by the store — see `AppDatabase.replaceWorkoutsForDay`.
  Future<void> detectAndStore({required int days}) async {
    final today = startOfDay(DateTime.now());
    final profile = await heartRateProfile();
    final examples = await database.labelledWorkouts();

    for (var offset = 0; offset <= days; offset++) {
      await _detectAndStoreDay(
        today.subtract(Duration(days: offset)),
        profile,
        examples,
      );
    }
  }

  /// The same for one day, for a day the sync no longer reaches back to.
  Future<void> detectAndStoreDay(DateTime day) async {
    await _detectAndStoreDay(
      startOfDay(day),
      await heartRateProfile(),
      await database.labelledWorkouts(),
    );
  }

  Future<void> _detectAndStoreDay(
    DateTime day,
    HeartRateProfile profile,
    List<LabelledWorkout> examples,
  ) async {
    final metrics = await _metrics.metricsFor(day);

    final stepBouts = _detector.detect(
      metrics.activityIntervals,
      heartRate: metrics.heartRateSamples,
      profile: profile,
    );
    final sleep = metrics.sleep;
    final effortBouts = _effortDetector.detect(
      heartRate: metrics.heartRateSamples,
      intervals: metrics.activityIntervals,
      profile: profile,
      excluding: [
        for (final bout in stepBouts) (start: bout.start, end: bout.end),
        if (sleep != null) (start: sleep.start, end: sleep.end),
      ],
    );

    await database.replaceWorkoutsForDay(day, [
      for (final bout in [...stepBouts, ...effortBouts])
        assess(
          // A reading speaks for the minutes either side of it, which puts
          // the start of a bout found at the day's first reading just before
          // midnight. It is stored under this day, so it must start in it.
          bout.start.isBefore(day) ? bout.copyWith(start: day) : bout,
          intervals: metrics.activityIntervals,
          heartRate: metrics.heartRateSamples,
          profile: profile,
          examples: examples,
        ),
    ]);
  }

  /// Measures a bout and puts the best name to it.
  DetectedWorkout assess(
    DetectedWorkout bout, {
    required List<ActivityInterval> intervals,
    required List<HeartRateSample> heartRate,
    required HeartRateProfile profile,
    required List<LabelledWorkout> examples,
    MotionFeatures? motion,
  }) {
    final features = _extractor.extract(
      start: bout.start,
      end: bout.end,
      intervals: intervals,
      heartRate: heartRate,
      profile: profile,
      motion: motion,
    );
    final guess = _classifier.classify(features, examples);
    final activity = ActivityWindow.of(intervals, bout.start, bout.end);

    // Energy from heart rate where there is enough of it to trust, whether
    // streamed live or read back from the ring's log. A session with too few
    // readings keeps the ring's step-derived figure, which cannot tell a
    // rally from a stroll.
    final average = bout.averageHeartRate;
    final fromHeartRate =
        average == null || features.heartRateSamples < _minimumReadingsForEnergy
        ? null
        : profile.activeKilocalories(
            averageBpm: average.toDouble(),
            minutes: bout.duration.inSeconds / 60,
          );

    return bout.copyWith(
      // A guess that is no better than a coin toss is not worth a name. The
      // detector's own cadence rule (or "Activity") stands, and the wearer is
      // asked.
      kind: guess.confidence >= _minimumConfidenceToName
          ? guess.kind
          : bout.kind,
      confidence: guess.confidence,
      features: features,
      steps: activity.steps.round(),
      calories: (fromHeartRate ?? activity.kilocalories).round(),
      caloriesFromHeartRate: fromHeartRate != null,
    );
  }

  static const _minimumConfidenceToName = 0.55;

  /// One reading is a spike and two a coincidence; three are an average.
  static const _minimumReadingsForEnergy = 3;

  /// The classifier's view of a session, for the screen that explains a guess.
  Future<WorkoutGuess> guessFor(DetectedWorkout workout) async {
    return _classifier.classify(
      workout.features,
      await database.labelledWorkouts(),
    );
  }

  /// Which of [workouts] are worth putting to the wearer: the ones nobody has
  /// named and the app is not sure enough about to leave alone.
  Future<List<DetectedWorkout>> needingLabel(
    List<DetectedWorkout> workouts,
  ) async {
    final examples = await database.labelledWorkouts();
    return [
      for (final workout in workouts)
        if (!workout.confirmed &&
            _classifier.needsLabel(
              _classifier.classify(workout.features, examples),
              examples,
            ))
          workout,
    ];
  }

  Future<LearningReport> learningReport() async =>
      _classifier.evaluate(await database.labelledWorkouts());

  Future<void> confirm(DateTime start, WorkoutKind kind) =>
      database.confirmWorkout(start, kind);

  Future<void> dismiss(DateTime start) => database.dismissWorkout(start);

  // ----------------------------------------------------- recording a workout

  final _session = StreamController<ActiveWorkout?>.broadcast();
  ActiveWorkout? _active;
  final List<HeartRateSample> _heart = [];
  final List<AccelerometerSample> _motion = [];

  Stream<ActiveWorkout?> get session => _session.stream;
  ActiveWorkout? get active => _active;
  bool get isRecording => _active != null;

  void _publish(ActiveWorkout? next) {
    _active = next;
    if (!_session.isClosed) _session.add(next);
  }

  /// Picks up a workout that was running when the app last closed. Its live
  /// readings are gone, but the start is not, and ending it still produces a
  /// session the ring's own log can describe.
  ///
  /// One left running past [longestSession] was forgotten about, and ending it
  /// would file the better part of a day as exercise, so it is let go.
  Future<void> restore() async {
    final saved = await database.activeWorkout();
    if (saved == null) return;
    if (DateTime.now().difference(saved.start) > longestSession) {
      await database.setActiveWorkout(null, null);
      return;
    }
    _publish(ActiveWorkout(start: saved.start, kind: saved.kind));
  }

  Future<void> start({WorkoutKind? kind}) async {
    if (_active != null) return;
    final start = DateTime.now();
    _heart.clear();
    _motion.clear();
    await database.setActiveWorkout(start, kind);
    _publish(ActiveWorkout(start: start, kind: kind));

    try {
      final live = await _beginLiveCapture();
      if (_active != null) _publish(_active!.copyWith(capturingLive: live));
    } on Object catch (error) {
      // Streaming is a bonus. A workout that could not get it is still a
      // workout, with a start and an end.
      debugPrint('Workout could not start live capture: $error');
    }
  }

  /// Changes what the running workout is, or clears it to decide later.
  Future<void> setKind(WorkoutKind? kind) async {
    final current = _active;
    if (current == null) return;
    await database.setActiveWorkout(current.start, kind);
    _publish(current.copyWith(kind: kind, clearKind: kind == null));
  }

  void addHeartRate(int bpm, DateTime at) {
    final current = _active;
    if (current == null || !HeartRateQuality.isPlausibleSample(bpm)) return;
    // The sensor hunts for the pulse before it locks on, and what it reports
    // meanwhile is scattered across the whole plausible range. Those first
    // seconds are not a heart rate.
    if (at.difference(current.start) < _settling) return;
    _heart.add(
      HeartRateSample(timestamp: at, bpm: bpm, source: HeartRateSource.live),
    );
    _publish(
      current.copyWith(heartRate: bpm, heartRateReadings: _heart.length),
    );
  }

  void addMotion(AccelerometerSample sample) {
    if (_active == null || _motion.length >= _motionCap) return;
    _motion.add(sample);
  }

  /// Ends the workout and files it as [kind], or as whatever the wearer chose
  /// when it began. With neither, it is filed as a guess and asked about.
  Future<DetectedWorkout?> finish({WorkoutKind? kind}) async {
    final current = _active;
    if (current == null) return null;

    final latest = current.start.add(longestSession);
    final now = DateTime.now();
    final end = now.isAfter(latest) ? latest : now;
    final chosen = kind ?? current.kind;

    try {
      await _endLiveCapture();
    } on Object catch (error) {
      debugPrint('Workout could not stop live capture: $error');
    }

    final heart = _thinned(HeartRateQuality.clean(_heart));
    final motion = MotionFeatures.extract(List.of(_motion));
    _heart.clear();
    _motion.clear();
    _publish(null);
    await database.setActiveWorkout(null, null);
    await database.upsertHeartRateSamples(heart);

    final saved = await _record(current.start, end, chosen, motion);

    // The ring keeps its own log of the same stretch, at a coarser grain but
    // with the steps. Fetch it and read the session again against it. Not
    // awaited: the wearer has a session on screen already, and this only
    // sharpens it.
    unawaited(_refreshAfterSync(current.start, end, chosen, motion));
    return saved;
  }

  /// Throws the running workout away.
  Future<void> discard() async {
    if (_active == null) return;
    try {
      await _endLiveCapture();
    } on Object catch (error) {
      debugPrint('Workout could not stop live capture: $error');
    }
    _heart.clear();
    _motion.clear();
    _publish(null);
    await database.setActiveWorkout(null, null);
  }

  List<HeartRateSample> _thinned(List<HeartRateSample> sorted) {
    final kept = <HeartRateSample>[];
    for (final sample in sorted) {
      if (kept.isEmpty ||
          sample.timestamp.difference(kept.last.timestamp) >= _keptEvery) {
        kept.add(sample);
      }
    }
    return kept;
  }

  Future<DetectedWorkout> _record(
    DateTime start,
    DateTime end,
    WorkoutKind? chosen,
    MotionFeatures? motion,
  ) async {
    final metrics = await _metrics.metricsFor(startOfDay(start));
    final profile = await heartRateProfile();
    final examples = await database.labelledWorkouts();

    final during = [
      for (final s in metrics.heartRateSamples)
        if (!s.timestamp.isBefore(start) && s.timestamp.isBefore(end)) s.bpm,
    ];
    final average = during.isEmpty
        ? null
        : (during.reduce((a, b) => a + b) / during.length).round();

    final bout = DetectedWorkout(
      start: start,
      end: end,
      kind: chosen ?? WorkoutKind.other,
      steps: 0,
      calories: 0,
      averageHeartRate: average,
      peakHeartRate: WorkoutDetector.peakOf(during),
      origin: WorkoutOrigin.recorded,
      confirmed: chosen != null,
    );

    final assessed = assess(
      bout,
      intervals: metrics.activityIntervals,
      heartRate: metrics.heartRateSamples,
      profile: profile,
      examples: examples,
      motion: motion,
    );
    // What the wearer said is not up for revision by a classifier.
    final workout = chosen != null
        ? assessed.copyWith(kind: chosen, confirmed: true)
        : assessed;
    await database.saveRecordedWorkout(workout);
    return workout;
  }

  Future<void> _refreshAfterSync(
    DateTime start,
    DateTime end,
    WorkoutKind? chosen,
    MotionFeatures? motion,
  ) async {
    try {
      await _syncRing();
      // The wearer may have said what it was in the meantime, in which case
      // that, and not what they said at the start, is the answer.
      final stored = (await database.workoutsForDay(
        start,
      )).where((w) => w.start == start).firstOrNull;
      await _record(
        start,
        end,
        stored != null && stored.confirmed ? stored.kind : chosen,
        motion,
      );
    } on Object catch (error) {
      debugPrint('Workout could not be refreshed after sync: $error');
    }
  }

  Future<void> dispose() async {
    await _session.close();
  }
}
