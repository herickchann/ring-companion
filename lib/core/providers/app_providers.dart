import 'package:colmi_portal/data/local/app_database.dart';
import 'package:colmi_portal/data/repositories/metrics_repository.dart';
import 'package:colmi_portal/data/repositories/ring_repository.dart';
import 'package:colmi_portal/domain/models/daily_metrics.dart';
import 'package:colmi_portal/domain/models/ring_status.dart';
import 'package:colmi_portal/domain/models/samples.dart';
import 'package:colmi_portal/domain/models/scores.dart';
import 'package:colmi_portal/domain/models/sleep.dart';
import 'package:colmi_portal/domain/models/user_profile.dart';
import 'package:colmi_portal/domain/services/correlation_engine.dart';
import 'package:colmi_portal/domain/services/cycle_insights.dart';
import 'package:colmi_portal/domain/services/export_service.dart';
import 'package:colmi_portal/domain/services/gesture_recognizer.dart';
import 'package:colmi_portal/domain/services/health_sync_service.dart';
import 'package:colmi_portal/domain/services/notification_service.dart';
import 'package:colmi_portal/domain/services/workout_detector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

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
final healthAvailabilityProvider =
    FutureProvider<HealthStoreAvailability>((ref) {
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

final notificationServiceProvider =
    Provider<NotificationService>((ref) => NotificationService());

final exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(ref.watch(appDatabaseProvider)),
);

final workoutDetectorProvider =
    Provider<WorkoutDetector>((ref) => const WorkoutDetector());

final gestureRecognizerProvider =
    Provider<GestureRecognizer>((ref) => GestureRecognizer());

final gestureTemplatesProvider = FutureProvider<List<GestureTemplate>>((ref) {
  return ref.watch(appDatabaseProvider).getGestureTemplates();
});

final correlationEngineProvider =
    Provider<CorrelationEngine>((ref) => const CorrelationEngine());

final cycleInsightsProvider =
    Provider<CycleInsights>((ref) => const CycleInsights());

/// Bumped whenever stored samples or scores change, so derived futures know
/// to recompute. Drift's own streams cover single tables; the daily rollups
/// span several, which is what this exists for.
final dataVersionProvider = StateProvider<int>((ref) => 0);

final ringStatusProvider = StreamProvider<RingStatus>((ref) {
  final repository = ref.watch(ringRepositoryProvider);
  return repository.status.map((status) {
    // A finished sync is the moment every derived view goes stale.
    if (!status.sync.isRunning && status.sync.finishedAt != null) {
      Future.microtask(
        () => ref.read(dataVersionProvider.notifier).state++,
      );
    }
    return status;
  });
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
final dailyMetricsProvider =
    FutureProvider.family<DailyMetrics, DateTime>((ref, date) {
  ref.watch(dataVersionProvider);
  return ref.watch(metricsRepositoryProvider).metricsFor(date);
});

final todayMetricsProvider = FutureProvider<DailyMetrics>(
  (ref) => ref.watch(dailyMetricsProvider(startOfDay(DateTime.now())).future),
);

/// History ending today, newest first.
final historyProvider =
    FutureProvider.family<List<DailyMetrics>, int>((ref, days) {
  ref.watch(dataVersionProvider);
  return ref.watch(metricsRepositoryProvider).history(days: days);
});

final scoresProvider =
    StreamProvider.family<List<DailyScore>, DateTime>((ref, date) {
  return ref.watch(appDatabaseProvider).watchScoresFor(date);
});

final todayScoresProvider = StreamProvider<Map<ScoreKind, DailyScore>>((ref) {
  final today = startOfDay(DateTime.now());
  return ref.watch(appDatabaseProvider).watchScoresFor(today).map(
        (scores) => {for (final score in scores) score.kind: score},
      );
});

final scoreHistoryProvider =
    FutureProvider.family<List<DailyScore>, ScoreKind>((ref, kind) {
  ref.watch(dataVersionProvider);
  final now = DateTime.now();
  return ref.watch(appDatabaseProvider).scoresBetween(
        kind,
        now.subtract(const Duration(days: 30)),
        endOfDay(now),
      );
});

/// Daytime sleep the ring staged, already stored and previously unread.
final napsProvider =
    FutureProvider.family<List<SleepSession>, DateTime>((ref, night) {
  ref.watch(dataVersionProvider);
  return ref.watch(appDatabaseProvider).napSessionsForNight(night);
});

final sleepSessionProvider =
    FutureProvider.family<SleepSession?, DateTime>((ref, night) {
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

final tagsProvider =
    StreamProvider.family<List<DayTagRow>, DateTime>((ref, date) {
  final day = startOfDay(date);
  return ref.watch(appDatabaseProvider).watchTagsBetween(day, endOfDay(day));
});

final alarmsProvider = StreamProvider<List<AlarmRow>>(
  (ref) => ref.watch(appDatabaseProvider).watchAlarms(),
);

/// Workouts for a day — persisted after sync, with on-the-fly fallback.
final detectedWorkoutsProvider =
    FutureProvider.family<List<DetectedWorkout>, DateTime>((ref, date) async {
  ref.watch(dataVersionProvider);
  final day = startOfDay(date);
  final stored = await ref.watch(appDatabaseProvider).workoutsForDay(day);
  if (stored.isNotEmpty) return stored;
  final metrics = await ref.watch(dailyMetricsProvider(day).future);
  return ref.watch(workoutDetectorProvider).detect(
        metrics.activityIntervals,
        heartRate: metrics.heartRateSamples,
      );
});

final cycleSummaryProvider = FutureProvider<CycleSummary>((ref) async {
  final history = await ref.watch(historyProvider(60).future);
  final baselines =
      await ref.watch(baselinesProvider(startOfDay(DateTime.now())).future);
  return ref.watch(cycleInsightsProvider).analyse(
        history: history,
        temperatureBaseline: baselines[BaselineMetric.skinTemperature] ??
            const MetricBaseline(
              metric: BaselineMetric.skinTemperature,
              mean: 0,
              standardDeviation: 0,
              sampleCount: 0,
            ),
      );
});
