import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/recovery_repository.dart';
import 'package:ring_companion/domain/models/recovery_check_in.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';
import 'package:ring_companion/features/home/recovery_check_in_card.dart';

class MemoryRecovery extends RecoveryRepository {
  MemoryRecovery(super.database);
  final saved = <RecoveryCheckIn>[];
  @override
  Future<void> save(RecoveryCheckIn entry) async {
    saved.add(entry);
  }

  @override
  Future<List<RecoveryCheckIn>> entries() async => saved;
}

void main() {
  testWidgets(
    'Check-in precedes readiness, validates answers and saves before revealing score',
    (tester) async {
      final now = DateTime.now(), day = startOfDay(DateTime.now());
      final db = AppDatabase(NativeDatabase.memory());
      final repo = MemoryRecovery(db);
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todayDateProvider.overrideWithValue(day),
            recoveryRepositoryProvider.overrideWithValue(repo),
            localDocumentsProvider.overrideWith((ref) => Stream.value([])),
            todayScoresProvider.overrideWith(
              (ref) => Stream.value({
                ScoreKind.readiness: DailyScore(
                  kind: ScoreKind.readiness,
                  date: day,
                  value: 72,
                  contributors: [],
                  availability: ScoreAvailability.ready,
                  algorithm: 'readiness-v4',
                  calculatedAt: now,
                ),
              }),
            ),
            dailyMetricsProvider.overrideWith(
              (ref, date) async => DailyMetrics(date: date),
            ),
            baselinesProvider.overrideWith((ref, date) async => {}),
            userProfileProvider.overrideWith(
              (ref) async => const UserProfile(),
            ),
            strainReportProvider.overrideWith(
              (ref) async => const StrainReport(
                level: StrainLevel.unknown,
                nights: [],
                streak: 0,
                headline: '',
                caption: '',
                sentence: '',
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MediaQuery(
                  data: const MediaQueryData(
                    textScaler: TextScaler.linear(1.5),
                  ),
                  child: const RecoveryCheckInCard(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Daily readiness'), findsNothing);
      await tester.tap(find.text('Check in'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Daily check-in'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save check-in'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Moderate'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Medium'));
      final no = find.widgetWithText(ChoiceChip, 'No');
      await tester.ensureVisible(no.first);
      await tester.tap(no.first);
      await tester.ensureVisible(no.last);
      await tester.tap(no.last);
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save check-in'),
            )
            .onPressed,
        isNotNull,
      );
      final save = find.text('Save check-in');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(repo.saved.single.fatigue, 2);
      expect(repo.saved.single.stress, 1);
      expect(repo.saved.single.unwell, isFalse);
      expect(repo.saved.single.viewedScore, isFalse);
      expect(repo.saved.single.assessment['readiness'], 72);
      expect(find.text('Daily check-in'), findsNothing);
      expect(find.text('Daily readiness'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
    },
  );
}
