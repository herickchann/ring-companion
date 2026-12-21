import 'package:ring_companion/data/repositories/recovery_repository.dart';
import 'dart:async';
import 'package:ring_companion/data/colmi/colmi_sync_engine.dart';
import 'package:ring_companion/domain/services/reminder_scheduler.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/metrics_repository.dart';
import 'package:ring_companion/data/repositories/ring_repository.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/day_tag.dart';
import 'package:ring_companion/domain/models/active_workout.dart';
import 'package:ring_companion/domain/models/battery_report.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/models/sleep_history.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/body_week.dart';
import 'package:ring_companion/domain/services/correlation_engine.dart';
import 'package:ring_companion/domain/services/cycle_insights.dart';
import 'package:ring_companion/domain/services/export_service.dart';
import 'package:ring_companion/domain/services/gesture_recognizer.dart';
import 'package:ring_companion/domain/services/health_sync_service.dart';
import 'package:ring_companion/domain/services/illness_signature.dart';
import 'package:ring_companion/domain/services/notification_service.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';
import 'package:ring_companion/domain/services/trend_engine.dart';
import 'package:ring_companion/domain/services/heart_rate_profile.dart';
import 'package:ring_companion/domain/services/workout_classifier.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
import 'package:ring_companion/data/repositories/workout_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

final minuteClockProvider = StreamProvider<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  controller.add(DateTime.now());
  final timer = Timer.periodic(
    const Duration(minutes: 1),
    (_) => controller.add(DateTime.now()),
  );
  ref.onDispose(() {
    timer.cancel();
    unawaited(controller.close());
  });
  return controller.stream;
});
final todayDateProvider = Provider<DateTime>((ref) {
  final day = ref.watch(
    minuteClockProvider.select(
      (value) => value.value == null ? null : startOfDay(value.value!),
    ),
  );
  return day ?? startOfDay(DateTime.now());
});

final packageInfoProvider = FutureProvider<PackageInfo>((ref) {
  return PackageInfo.fromPlatform();
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final healthSyncServiceProvider = Provider<HealthSyncService>(
  (ref) => HealthSyncService(ref.watch(appDatabaseProvider)),
);

/// Whether this device has a health store, and whether it is usable.
final healthAvailabilityProvider = FutureProvider<HealthStoreAvailability>((
  ref,
) {
  return ref.watch(healthSyncServiceProvider).availability();
});

final ringRepositoryProvider = Provider<RingRepository>((ref) {
  final repository = RingRepository(
    database: ref.watch(appDatabaseProvider),
    // Mirroring is wired in here rather than inside the repository so the
    // BLE layer keeps knowing nothing about where data goes afterwards.
    onDataSettled: () => ref.read(healthSyncServiceProvider).mirror(),
  );
  ref.onDispose(repository.dispose);
  return repository;
});

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) {
  final scheduler = ReminderScheduler(
    database: ref.watch(appDatabaseProvider),
    notifications: ref.watch(notificationServiceProvider),
    repository: ref.watch(ringRepositoryProvider),
  );
  ref.onDispose(scheduler.stop);
  return scheduler;
});

final exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(ref.watch(appDatabaseProvider)),
);

final workoutDetectorProvider = Provider<WorkoutDetector>(
  (ref) => const WorkoutDetector(),
);

final gestureRecognizerProvider = Provider<GestureRecognizer>(
  (ref) => GestureRecognizer(),
);

final gestureTemplatesProvider = FutureProvider<List<GestureTemplate>>((ref) {
  return ref.watch(appDatabaseProvider).getGestureTemplates();
});

final correlationEngineProvider = Provider<CorrelationEngine>(
  (ref) => const CorrelationEngine(),
);

final trendEngineProvider = Provider<TrendEngine>((ref) => const TrendEngine());

final cycleInsightsProvider = Provider<CycleInsights>(
  (ref) => const CycleInsights(),
);

/// Bumped whenever stored samples or scores change, so derived futures know
/// to recompute. Drift's own streams cover single tables; the daily rollups
/// span several, which is what this exists for.
final dataVersionProvider = StateProvider<int>((ref) => 0);

/// Every stored charge reading, oldest first, kept current by the database
/// rather than by the status that announces a reading: the row is written a
/// beat after the status changes, and a re-query keyed on the status could
/// run before it landed.
final batteryHistoryProvider = StreamProvider<List<BatteryReadingRow>>(
  (ref) => ref.watch(appDatabaseProvider).watchBatteryReadings(),
);

/// The charge read as a trend rather than as a percentage.
///
/// Narrowed with `select` on purpose: the status stream also carries live
/// heart-rate frames, which arrive many times a second during a session, and
/// recomputing the report on each of those would be pure waste. The record
/// only compares unequal when something about the battery changed.
final batteryReportProvider = FutureProvider<BatteryReport>((ref) {
  final (level, readAt, charging) = ref.watch(
    ringStatusProvider.select((async) {
      final status = async.value;
      return (
        status?.battery,
        status?.batteryReadAt,
        (status?.isConnected ?? false) && (status?.charging ?? false),
      );
    }),
  );
  // Until the history has loaded the trend would be computed against an empty
  // record and read as a plateau that began just now, so say nothing instead.
  final history = ref.watch(batteryHistoryProvider).value;
  if (history == null) return const BatteryReport();
  return BatteryReport.from(
    level: level,
    readAt: readAt,
    charging: charging,
    history: history,
  );
});

final ringStatusProvider = StreamProvider<RingStatus>((ref) {
  final repository = ref.watch(ringRepositoryProvider);
  DateTime? lastFinished;
  var lastRevision = -1;
  return repository.status.map((status) {
    // A finished sync is the moment every derived view goes stale.
    if (status.dataRevision != lastRevision ||
        (!status.sync.isRunning &&
            status.sync.finishedAt != null &&
            status.sync.finishedAt != lastFinished)) {
      lastRevision = status.dataRevision;
      lastFinished = status.sync.finishedAt;
      Future.microtask(() => ref.read(dataVersionProvider.notifier).state++);
    }
    return status;
  });
});

/// Saved sleep remains readable while the ring's sleep transfer is pending.
/// Other history streams may continue syncing after sleep is up to date.
final sleepSyncPendingProvider = Provider<bool>((ref) {
  final sync = ref.watch(
    ringStatusProvider.select((value) => value.value?.sync),
  );
  if (sync == null || !sync.isRunning) return false;
  final stage = sync.statusOf(SyncStage.sleep);
  return stage == SyncStageStatus.pending || stage == SyncStageStatus.running;
});

final preferencesProvider = StreamProvider<PreferenceRow>(
  (ref) => ref.watch(appDatabaseProvider).watchPreferences(),
);

final userProfileProvider = FutureProvider<UserProfile>((ref) {
  ref.watch(preferencesProvider);
  return ref.watch(appDatabaseProvider).getUserProfile();
});

final themeModeProvider = Provider<ThemeMode>((ref) {
  final prefs = ref.watch(preferencesProvider).value;
  return switch (prefs?.themeMode ?? 0) {
    1 => ThemeMode.light,
    2 => ThemeMode.dark,
    _ => ThemeMode.system,
  };
});

final onboardingCompleteProvider = FutureProvider<bool>((ref) async {
  final prefs = await ref.watch(preferencesProvider.future);
  return prefs.onboardingComplete;
});

final metricsRepositoryProvider = Provider<MetricsRepository>(
  (ref) => ref.watch(ringRepositoryProvider).metrics,
);

/// Rolled-up metrics for one day.
final dailyMetricsProvider = FutureProvider.family<DailyMetrics, DateTime>((
  ref,
  date,
) {
  ref.watch(dataVersionProvider);
  // Sleep can finish well before the rest of history and score recomputation.
  // Refresh every day view as soon as the newly saved sleep is available.
  ref.watch(
    syncStatesProvider.select((value) => value.value?[MetricStream.sleep]),
  );
  return ref.watch(metricsRepositoryProvider).metricsFor(date);
});

final todayMetricsProvider = FutureProvider<DailyMetrics>(
  (ref) => ref.watch(dailyMetricsProvider(ref.watch(todayDateProvider)).future),
);

/// History ending today, newest first.
final historyProvider = FutureProvider.family<List<DailyMetrics>, int>((
  ref,
  days,
) {
  ref.watch(dataVersionProvider);
  return ref
      .watch(metricsRepositoryProvider)
      .history(days: days, endingAt: ref.watch(todayDateProvider));
});

final scoresProvider = StreamProvider.family<List<DailyScore>, DateTime>((
  ref,
  date,
) {
  return ref.watch(appDatabaseProvider).watchScoresFor(date);
});

final todayScoresProvider = StreamProvider<Map<ScoreKind, DailyScore>>((ref) {
  final today = ref.watch(todayDateProvider);
  return ref
      .watch(appDatabaseProvider)
      .watchScoresFor(today)
      .map((scores) => {for (final score in scores) score.kind: score});
});

final scoreHistoryProvider = FutureProvider.family<List<DailyScore>, ScoreKind>(
  (ref, kind) {
    ref.watch(dataVersionProvider);
    final now = DateTime.now();
    return ref
        .watch(appDatabaseProvider)
        .scoresBetween(
          kind,
          now.subtract(const Duration(days: 30)),
          endOfDay(now),
        );
  },
);

/// Every recorded sleep, read once so paging between months never waits.
final sleepHistoryProvider = FutureProvider<SleepHistory>((ref) async {
  ref.watch(dataVersionProvider);
  return SleepHistory.fromSessions(
    await ref.watch(appDatabaseProvider).allSleepSessions(),
  );
});

/// Daytime sleep the ring staged, already stored and previously unread.
final napsProvider = FutureProvider.family<List<SleepSession>, DateTime>((
  ref,
  night,
) {
  ref.watch(dataVersionProvider);
  return ref.watch(appDatabaseProvider).napSessionsForNight(night);
});

final sleepSessionProvider = FutureProvider.family<SleepSession?, DateTime>((
  ref,
  night,
) {
  ref.watch(dataVersionProvider);
  return ref.watch(appDatabaseProvider).sleepSessionForNight(night);
});

final baselinesProvider =
    FutureProvider.family<Map<String, MetricBaseline>, DateTime>((ref, date) {
      ref.watch(dataVersionProvider);
      return ref.watch(ringRepositoryProvider).baselinesFor(date);
    });

final syncStatesProvider = StreamProvider<Map<MetricStream, DateTime?>>(
  (ref) => ref.watch(appDatabaseProvider).watchSyncStates(),
);

final tagsProvider = StreamProvider.family<List<DayTagRow>, DateTime>((
  ref,
  date,
) {
  final day = startOfDay(date);
  return ref.watch(appDatabaseProvider).watchTagsBetween(day, endOfDay(day));
});

final alarmsProvider = StreamProvider<List<AlarmRow>>(
  (ref) => ref.watch(appDatabaseProvider).watchAlarms(),
);

/// Workouts for a day — persisted after sync, with on-the-fly fallback.
///
/// Watches the store, so a session confirmed or dismissed anywhere appears
/// here at once.
final detectedWorkoutsProvider =
    StreamProvider.family<List<DetectedWorkout>, DateTime>((ref, date) {
      final day = startOfDay(date);
      final database = ref.watch(appDatabaseProvider);
      return database.watchWorkoutsForDay(day).asyncMap((stored) async {
        // Only when nothing was ever stored for the day — a day whose sessions
        // were all dismissed has rows, and must not have them found again.
        if (stored.isNotEmpty || await database.hasWorkoutRows(day)) {
          return stored;
        }
        final metrics = await ref.read(dailyMetricsProvider(day).future);
        final detections = ref
            .read(workoutDetectorProvider)
            .detect(
              metrics.activityIntervals,
              heartRate: metrics.heartRateSamples,
            );
        return database.excludeCrossMidnightImports(day, detections);
      });
    });

// ------------------------------------------------------------- workouts

final workoutRepositoryProvider = Provider<WorkoutRepository>(
  (ref) => ref.watch(ringRepositoryProvider).workouts,
);

/// The workout being recorded in the app, or null.
final activeWorkoutProvider = StreamProvider<ActiveWorkout?>((ref) async* {
  final workouts = ref.watch(workoutRepositoryProvider);
  yield workouts.active;
  yield* workouts.session;
});

/// The last three months of sessions, newest first. Also what the learned
/// figures below recompute from, so that confirming one session anywhere
/// updates every screen that reads them.
final recentWorkoutsProvider = StreamProvider<List<DetectedWorkout>>((ref) {
  final today = ref.watch(todayDateProvider);
  return ref
      .watch(appDatabaseProvider)
      .watchSessions(
        DateTime(today.year, today.month - 3, today.day),
        endOfDay(today),
      )
      .map((sessions) => sessions.reversed.toList());
});

/// Sessions in the last week that are worth asking the wearer about.
///
/// Not everything unconfirmed: once the app has seen a few sessions of a kind
/// and is sure of this one, it stops asking and just shows what it decided.
final pendingWorkoutsProvider = FutureProvider<List<DetectedWorkout>>((
  ref,
) async {
  final recent = await ref.watch(recentWorkoutsProvider.future);
  final since = startOfDay(DateTime.now()).subtract(const Duration(days: 6));
  return ref.read(workoutRepositoryProvider).needingLabel([
    for (final workout in recent)
      if (!workout.start.isBefore(since)) workout,
  ]);
});

/// The wearer's heart as the workout analysis reads it.
final heartRateProfileProvider = FutureProvider<HeartRateProfile>((ref) async {
  await ref.watch(recentWorkoutsProvider.future);
  ref.watch(dataVersionProvider);
  ref.watch(userProfileProvider);
  return ref.read(workoutRepositoryProvider).heartRateProfile();
});

/// How well the app recognises the wearer's own sessions.
final learningReportProvider = FutureProvider<LearningReport>((ref) async {
  await ref.watch(recentWorkoutsProvider.future);
  return ref.read(workoutRepositoryProvider).learningReport();
});

final cycleSummaryProvider = FutureProvider<CycleSummary>((ref) async {
  final history = await ref.watch(historyProvider(60).future);
  final baselines = await ref.watch(
    baselinesProvider(startOfDay(DateTime.now())).future,
  );
  return ref
      .watch(cycleInsightsProvider)
      .analyse(
        history: history,
        temperatureBaseline:
            baselines[BaselineMetric.skinTemperature] ??
            const MetricBaseline.none(BaselineMetric.skinTemperature),
      );
});

// ------------------------------------------------------------------- body

final strainWatchProvider = Provider<StrainWatch>((ref) => const StrainWatch());

final bodyWeekAnalysisProvider = Provider<BodyWeekAnalysis>(
  (ref) => const BodyWeekAnalysis(),
);

final illnessLearnerProvider = Provider<IllnessLearner>(
  (ref) => const IllnessLearner(),
);

/// Days marked "Feeling unwell" over the last year — what the illness
/// pattern learns from and what every body baseline leaves out.
final unwellDaysProvider = FutureProvider<Set<DateTime>>((ref) async {
  ref.watch(recoveryDocumentsProvider);
  ref.watch(dataVersionProvider);
  final today = ref.watch(todayDateProvider);
  final tagged = await ref
      .watch(appDatabaseProvider)
      .daysTagged(
        DayTagKind.unwell.id,
        DateTime(today.year - 1, today.month, today.day),
        endOfDay(today),
      );
  final entries = await RecoveryRepository(
    ref.watch(appDatabaseProvider),
  ).entries();
  return {
    ...tagged,
    for (final e in entries)
      if (e.unwell && !e.day.isAfter(today)) e.day,
  };
});

final recoveryDocumentsProvider = StreamProvider(
  (ref) => ref.watch(appDatabaseProvider).watchDocuments(),
);

/// Days the opt-in cycle view reads as the raised-temperature phase, whose
/// warmth the strain watch must not mistake for a fever. Empty unless the
/// wearer turned cycle insights on.
final raisedTemperatureDaysProvider = FutureProvider<Set<DateTime>>((
  ref,
) async {
  final prefs = await ref.watch(preferencesProvider.future);
  if (!prefs.cycleInsights) return const {};
  final summary = await ref.watch(cycleSummaryProvider.future);
  return {
    for (final signal in summary.signals)
      if (signal.phase == CyclePhaseGuess.luteal) startOfDay(signal.date),
  };
});

/// The wearer's own illness pattern.
///
/// Loads only the weeks around each marked episode rather than a year of
/// history, which for most people — with nothing marked — is no loading at
/// all.
final illnessSignatureProvider = FutureProvider<IllnessSignature>((ref) async {
  final unwell = await ref.watch(unwellDaysProvider.future);
  final learner = ref.watch(illnessLearnerProvider);
  final episodes = IllnessLearner.episodesFrom(unwell);
  if (episodes.length < IllnessLearner.minimumEpisodes) {
    return IllnessSignature.none(episodes.length);
  }

  final metrics = ref.watch(metricsRepositoryProvider);
  final today = ref.watch(todayDateProvider);
  final history = <DailyMetrics>[];
  for (final episode in episodes) {
    final span = learner.historyFor(episode, today: today);
    history.addAll(
      await metrics.history(days: span.days, endingAt: span.endingAt),
    );
  }
  return learner.learn(history: history, unwellDays: unwell);
});

final strainReportProvider = FutureProvider<StrainReport>((ref) async {
  final watch = ref.watch(strainWatchProvider);
  final history = await ref.watch(historyProvider(watch.historyDays).future);
  final unwell = await ref.watch(unwellDaysProvider.future);
  final raised = await ref.watch(raisedTemperatureDaysProvider.future);

  final tags = <DateTime, Set<DayTagKind>>{};
  if (history.isNotEmpty) {
    final rows = await ref
        .watch(appDatabaseProvider)
        .tagsBetween(history.last.date, endOfDay(history.first.date));
    for (final row in rows) {
      final kind = DayTagKind.byId(row.kind);
      if (kind == null) continue;
      tags.putIfAbsent(startOfDay(row.timestamp), () => {}).add(kind);
    }
  }

  return watch.assess(
    history: history,
    unwellDays: unwell,
    raisedTemperatureDays: raised,
    tags: tags,
    asOf: ref.watch(todayDateProvider),
  );
});

final bodyWeekProvider = FutureProvider<BodyWeek>((ref) async {
  final analysis = ref.watch(bodyWeekAnalysisProvider);
  final history = await ref.watch(historyProvider(analysis.historyDays).future);
  final unwell = await ref.watch(unwellDaysProvider.future);
  final raised = await ref.watch(raisedTemperatureDaysProvider.future);
  final strain = await ref.watch(strainReportProvider.future);
  return analysis.analyse(
    history: history,
    strain: strain,
    unwellDays: unwell,
    raisedTemperature: raised.contains(startOfDay(DateTime.now())),
  );
});
