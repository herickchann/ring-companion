import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/repositories/ring_repository.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/services/insight_engine.dart';
import 'package:ring_companion/domain/services/sleep_schedule_service.dart';
import 'package:ring_companion/features/routine/insight_card.dart';
import 'package:ring_companion/features/routine/schedule_screen.dart';

final _now = DateTime(2026, 10, 20, 12);
DailyInsight recommendation({int? wake = 420, int? bedtime}) =>
    const InsightEngine().recommend(
      now: _now,
      metrics: DailyMetrics(
        date: _now,
        heartRateSamples: [HeartRateSample(timestamp: _now, bpm: 65)],
      ),
      schedule: const SleepScheduleService().analyze(
        [],
        now: _now,
        goalMinutes: 480,
        wakeMinutes: wake,
        bedtimeOverride: bedtime,
      ),
    )!;

Future<void> flushWrites(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await pumpContent(tester);
}

// Ambient decoration keeps painting after content transitions finish.
Future<void> pumpContent(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    for (final family in ['Geist', 'GeistMono']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family-Regular.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  test(
    'An unconfigured plan asks for a choice instead of prescribing defaults',
    () {
      final suggestion = recommendation(wake: null);
      expect(suggestion.title, 'Plan your sleep');
      expect(suggestion.action, 'Set sleep plan');
      expect(suggestion.detail, isNot(contains('11:00')));
    },
  );

  test(
    'Planned bedtime explains the goal and distinguishes a custom bedtime',
    () {
      final suggestion = recommendation();
      expect(suggestion.title, 'Your planned bedtime');
      expect(suggestion.detail.replaceAll('\u202f', ' '), contains('11:00 PM'));
      expect(suggestion.detail, contains('8h'));
      expect(suggestion.detail.replaceAll('\u202f', ' '), contains('7:00 AM'));
      expect(suggestion.explanation, contains('calculated'));
      final custom = recommendation(bedtime: 21 * 60);
      expect(custom.detail.replaceAll('\u202f', ' '), contains('9:00 PM'));
      expect(custom.detail, isNot(contains('to allow')));
      expect(custom.explanation, contains('custom bedtime'));
    },
  );

  testWidgets(
    'One action opens a sleep plan with editable goal and folded patterns',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      late AppDatabase db;
      late RingRepository repo;
      late ProviderContainer container;
      await tester.runAsync(() async {
        db = AppDatabase(NativeDatabase.memory());
        await db.getPreferences();
        repo = RingRepository(database: db);
        container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            ringRepositoryProvider.overrideWithValue(repo),
            dailyInsightProvider.overrideWith((ref) async => recommendation()),
            routineSettingsProvider.overrideWith(
              (ref) async => {'wakeMinutes': 420},
            ),
            historyProvider.overrideWith((ref, days) async => []),
            journalEntriesProvider.overrideWith((ref) async => []),
            minuteClockProvider.overrideWith((ref) => Stream.value(_now)),
          ],
        );
      });
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(
              body: SingleChildScrollView(child: InsightCard()),
            ),
          ),
          GoRoute(path: '/schedule', builder: (_, _) => const ScheduleScreen()),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.8)),
              child: child!,
            ),
          ),
        ),
      );
      await flushWrites(tester);
      expect(find.text('Adjust sleep plan'), findsOneWidget);
      expect(find.text('Why?'), findsNothing);
      expect(find.text('Later'), findsNothing);
      expect(find.text('Dismiss'), findsNothing);
      await tester.ensureVisible(find.text('Adjust sleep plan'));
      await tester.tap(find.text('Adjust sleep plan'));
      await flushWrites(tester);
      expect(find.text('Sleep plan'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sleep goal'),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Sleep goal'), findsOneWidget);
      expect(
        find.textContaining('Recorded sleep-goal shortfall'),
        findsNothing,
      );
      await tester.ensureVisible(find.text('Sleep goal'));
      await tester.tap(find.text('Sleep goal'));
      await pumpContent(tester);
      tester.widget<Slider>(find.byType(Slider)).onChanged!(450);
      await tester.pump();
      await tester.tap(find.text('Save'));
      await flushWrites(tester);
      await tester.runAsync(() async {
        expect((await db.getPreferences()).sleepGoalMinutes, 450);
      });
      await flushWrites(tester);
      final updated = container.read(sleepScheduleProvider).requireValue;
      expect(updated.bedtime.hour, 23);
      expect(updated.bedtime.minute, 30);
      expect(find.text('7h 30m'), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
        await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
        await pumpContent(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/sleep_plan_large_text.png'),
        );
      }
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        container.dispose();
        router.dispose();
        await repo.dispose();
        await db.close();
      });
    },
  );

  testWidgets('Options explain the suggestion and persist snooze and hide', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase(NativeDatabase.memory());
    final insight = recommendation();
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        dailyInsightProvider.overrideWith((ref) async => insight),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.symmetric(horizontal: 22),
              child: InsightCard(),
            ),
          ),
        ),
      ),
    );
    await pumpContent(tester);
    if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/suggestion_plan.png'),
      );
    }
    await tester.tap(find.byTooltip('Suggestion options'));
    await pumpContent(tester);
    await tester.tap(find.text('Why this suggestion'));
    await pumpContent(tester);
    expect(find.text(insight.explanation), findsOneWidget);
    expect(find.textContaining('ruleVersion'), findsNothing);
    await tester.tap(find.text('Close'));
    await pumpContent(tester);
    await tester.tap(find.byTooltip('Suggestion options'));
    await pumpContent(tester);
    await tester.tap(find.text('Hide for 2 hours'));
    await flushWrites(tester);
    await tester.runAsync(() async {
      final feedback = (await db.document('insight-feedback:${insight.id}'))!;
      final until = DateTime.parse(feedback['snoozeUntil'] as String);
      expect(
        until.difference(DateTime.now()).inMinutes,
        inInclusiveRange(119, 120),
      );
    });
    await tester.tap(find.byTooltip('Suggestion options'));
    await pumpContent(tester);
    await tester.tap(find.text('Hide for today'));
    await flushWrites(tester);
    await tester.runAsync(() async {
      expect(
        (await db.document('insight-feedback:${insight.id}'))!['dismissed'],
        true,
      );
    });
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      container.dispose();
      await db.close();
    });
  });
}
