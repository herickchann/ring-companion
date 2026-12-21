import 'package:ring_companion/data/repositories/recovery_repository.dart';
import 'package:ring_companion/domain/models/recovery_check_in.dart';
import 'package:ring_companion/domain/services/movement_goal_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/data/repositories/journal_repository.dart';
import 'package:ring_companion/domain/models/journal_entry.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/services/insight_engine.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';

final localDocumentsProvider = StreamProvider(
  (ref) => ref.watch(appDatabaseProvider).watchDocuments(),
);
final routineSettingsProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  ref.watch(localDocumentsProvider);
  return await ref.watch(appDatabaseProvider).document('routine-settings') ??
      {};
});
final journalRepositoryProvider = Provider(
  (ref) => JournalRepository(ref.watch(appDatabaseProvider)),
);
final journalEntriesProvider = FutureProvider<List<JournalEntry>>((ref) {
  ref.watch(localDocumentsProvider);
  return ref.watch(journalRepositoryProvider).entries();
});
final sleepScheduleProvider = FutureProvider<SleepSchedule>((ref) async {
  final now = ref.watch(minuteClockProvider).value ?? DateTime.now();
  final history = await ref.watch(historyProvider(14).future);
  final profile = await ref.watch(userProfileProvider.future);
  final settings = await ref.watch(routineSettingsProvider.future);
  return const SleepScheduleService().analyze(
    history,
    now: now,
    goalMinutes: profile.sleepGoalMinutes,
    wakeMinutes: settings['wakeMinutes'] as int?,
    bedtimeOverride: settings['bedtimeMinutes'] as int?,
  );
});
final dailyInsightProvider = FutureProvider<DailyInsight?>((ref) async {
  final now = ref.watch(minuteClockProvider).value ?? DateTime.now();
  final metrics = await ref.watch(todayMetricsProvider.future);
  final settings = await ref.watch(routineSettingsProvider.future);
  final schedule = await ref.watch(sleepScheduleProvider.future);
  final strain = await ref.watch(strainReportProvider.future);
  final scores = await ref.watch(todayScoresProvider.future);
  final journal = await ref.watch(journalEntriesProvider.future);
  final insight = const InsightEngine().recommend(
    now: now,
    metrics: metrics,
    readiness: scores[ScoreKind.readiness],
    schedule: schedule,
    strain: strain,
    restMode: settings['restMode'] == true,
    journal: journal,
    caffeineHalfLife: (settings['caffeineHalfLife'] as num?)?.toDouble() ?? 5,
    caffeineLeadHours: (settings['caffeineLeadHours'] as num?)?.toDouble() ?? 9,
  );
  if (insight == null) return null;
  final feedback = await ref
      .watch(appDatabaseProvider)
      .document('insight-feedback:${insight.id}');
  final snoozed = DateTime.tryParse(feedback?['snoozeUntil'] as String? ?? '');
  if (feedback?['dismissed'] == true ||
      snoozed?.isAfter(now) == true ||
      !insight.expiresAt.isAfter(now)) {
    return null;
  }
  return insight;
});

final movementGoalProvider = FutureProvider((ref) async {
  final now = ref.watch(minuteClockProvider).value ?? DateTime.now();
  final settings = await ref.watch(routineSettingsProvider.future);
  final profile = await ref.watch(userProfileProvider.future);
  final scores = await ref.watch(todayScoresProvider.future);
  return const MovementGoalService().suggest(
    chosenGoal: profile.stepGoal,
    now: now,
    readiness: scores[ScoreKind.readiness],
    restMode: settings['restMode'] == true,
    overrideSteps:
        settings['goalOverrideDate'] ==
            DateTime(now.year, now.month, now.day).toIso8601String()
        ? settings['goalOverrideSteps'] as int?
        : null,
  );
});

final recoveryRepositoryProvider = Provider(
  (ref) => RecoveryRepository(ref.watch(appDatabaseProvider)),
);
final recoveryCheckInsProvider = FutureProvider<List<RecoveryCheckIn>>((ref) {
  ref.watch(localDocumentsProvider);
  return ref.watch(recoveryRepositoryProvider).entries();
});
