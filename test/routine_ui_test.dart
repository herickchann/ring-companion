import 'package:ring_companion/features/diagnostics/diagnostics_screen.dart';
import 'package:ring_companion/features/routine/experiments_screen.dart';
import 'package:ring_companion/domain/models/experiment_run.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/services/experiment_service.dart';
import 'package:ring_companion/domain/services/movement_goal_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/journal_repository.dart';
import 'package:ring_companion/domain/models/journal_entry.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/sleep_debt_service.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';
import 'package:ring_companion/features/routine/habits_screen.dart';
import 'package:ring_companion/features/routine/schedule_screen.dart';

class MemoryJournal extends JournalRepository {
  MemoryJournal(super.database);
  final saved = <JournalEntry>[];
  @override
  Future<void> save(JournalEntry entry) async {
    saved.add(entry);
  }
}

// Ambient decoration keeps painting after content transitions finish.
Future<void> pumpContent(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  for (final screen in [
    const HabitsScreen(),
    const ScheduleScreen(),
    const DiagnosticsScreen(),
    const ExperimentsScreen(),
  ]) {
    testWidgets(
      '${screen.runtimeType} renders with large text on a narrow phone',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ringStatusProvider.overrideWith(
                (ref) => Stream.value(const RingStatus()),
              ),
              diagnosticEvidenceProvider.overrideWith((ref) async => []),
              experimentRunsProvider.overrideWith(
                (ref) async => [
                  ExperimentRun(
                    id: 'fixture',
                    habit: 'Regular wake time',
                    metric: BaselineMetric.sleepDuration,
                    start: DateTime.now(),
                  ),
                ],
              ),
              experimentResultProvider.overrideWith(
                (ref, id) async => const ExperimentResult(
                  baselineCount: 7,
                  habitCount: 0,
                  adherentCount: 0,
                  canCompare: false,
                  message: 'In progress. Missing days remain unknown.',
                ),
              ),
              movementGoalProvider.overrideWith(
                (ref) async => const MovementGoal(8000, 'Your chosen goal'),
              ),
              historyProvider.overrideWith((ref, days) async => []),
              routineSettingsProvider.overrideWith((ref) async => {}),
              journalEntriesProvider.overrideWith((ref) async => []),
              userProfileProvider.overrideWith(
                (ref) async => const UserProfile(),
              ),
              minuteClockProvider.overrideWith(
                (ref) => Stream.value(DateTime(2026, 10, 1, 12)),
              ),
              sleepScheduleProvider.overrideWith(
                (ref) async => SleepSchedule(
                  bedtime: DateTime(2026, 10, 1, 23),
                  recordedDays: 4,
                  debt: const SleepDebt(minutes: 90, goalMinutes: 480),
                ),
              ),
            ],
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.8)),
                child: child!,
              ),
              home: screen,
            ),
          ),
        );
        await pumpContent(tester);
        expect(tester.takeException(), isNull);
        if (screen is HabitsScreen) {
          await tester.tap(find.text('Caffeine').first);
          await pumpContent(tester);
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets('Journal save closes its form and records the dose', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final journal = MemoryJournal(db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          journalRepositoryProvider.overrideWithValue(journal),
          movementGoalProvider.overrideWith(
            (ref) async => const MovementGoal(8000, 'Your chosen goal'),
          ),
          historyProvider.overrideWith((ref, days) async => []),
          routineSettingsProvider.overrideWith((ref) async => {}),
          journalEntriesProvider.overrideWith((ref) async => []),
          minuteClockProvider.overrideWith(
            (ref) => Stream.value(DateTime.now()),
          ),
          sleepScheduleProvider.overrideWith(
            (ref) async => SleepSchedule(
              bedtime: DateTime.now().add(const Duration(hours: 8)),
              recordedDays: 0,
              debt: const SleepDebt(minutes: 0, goalMinutes: 480),
            ),
          ),
        ],
        child: const MaterialApp(home: HabitsScreen()),
      ),
    );
    await pumpContent(tester);
    await tester.tap(find.text('Log an event'));
    await pumpContent(tester);
    await tester.tap(find.text('Save'));
    await pumpContent(tester);
    expect(journal.saved.single.amount, 100);
    expect(find.text('Log event'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });
}
