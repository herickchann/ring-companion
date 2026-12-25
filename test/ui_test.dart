import 'package:drift/drift.dart' show Value;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/floating_tab_bar.dart';
import 'package:ring_companion/core/widgets/day_bar_chart.dart';
import 'package:ring_companion/core/routing/app_router.dart';
import 'dart:async';
import 'package:ring_companion/core/providers/appearance_provider.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/app.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:ring_companion/data/repositories/ring_repository.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/features/onboarding/onboarding_screen.dart';
import 'package:ring_companion/features/home/readiness_card.dart';
import 'package:ring_companion/features/home/today_screen.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'support/preview_data.dart';
import 'package:ring_companion/core/platform/background_link.dart';

class PreviewBackgroundLink extends BackgroundLink {
  @override
  Future<void> stop() async {}
  @override
  Future<bool> start() async => false;
}

void main() {
  setUpAll(() async {
    PackageInfo.setMockInitialValues(
      appName: 'RingBuddy',
      packageName: 'com.anotherbyte.ring_companion',
      version: '0.2.0',
      buildNumber: '4',
      buildSignature: '',
    );
    for (final family in ['Geist', 'GeistMono']) {
      final loader = FontLoader(family)
        ..addFont(rootBundle.load('assets/fonts/$family-Regular.ttf'));
      await loader.load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final size in [
    const Size(390, 844),
    const Size(320, 568),
    const Size(844, 390),
  ]) {
    testWidgets(
      'Onboarding scrolls without overflow at $size with large text',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.light,
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.8),
                ),
                child: const OnboardingScreen(),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        expect(
          find.text('Your ring.\nYour data.\nYour buddy.'),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets('Readiness adapts to narrow screen and enlarged text', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: 280,
                child: ReadinessCard(
                  score: DailyScore.unavailable(
                    kind: ScoreKind.readiness,
                    date: DateTime(2026),
                    availability: ScoreAvailability.buildingBaseline,
                    nightsRecorded: 2,
                    nightsRequired: 7,
                    summary:
                        'Two nights recorded. Keep wearing your ring to build your baseline.',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  for (final scenario in [
    (name: 'dark', theme: ThemeMode.dark, width: 430.0, text: 1.0),
    (name: 'light', theme: ThemeMode.light, width: 390.0, text: 1.0),
    (name: 'large_text', theme: ThemeMode.light, width: 320.0, text: 1.8),
  ]) {
    testWidgets(
      'Dashboard, trends, and ring render with local data: ${scenario.name}',
      (tester) async {
        tester.view.physicalSize = Size(scenario.width, 932);
        tester.platformDispatcher.textScaleFactorTestValue = scenario.text;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        late AppDatabase db;
        late RingRepository repo;
        late ProviderContainer container;
        final statusUpdates = StreamController<RingStatus>();
        await tester.runAsync(() async {
          db = AppDatabase(NativeDatabase.memory());
          await seedPreview(db);
          repo = RingRepository(
            database: db,
            backgroundLink: PreviewBackgroundLink(),
          );
          await repo.recomputeScores();
          container = ProviderContainer(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              ringRepositoryProvider.overrideWithValue(repo),
              themeModeProvider.overrideWithValue(scenario.theme),
              ringStatusProvider.overrideWith((ref) => statusUpdates.stream),
            ],
          );
          statusUpdates.add(
            RingStatus(
              connection: RingConnectionState.connected,
              deviceId: 'preview',
              deviceName: 'COLMI R09 · Sample',
              battery: 82,
              batteryReadAt: DateTime.now(),
              firmwareRevision: 'RT09_3.10.22_260420',
              hardwareRevision: 'RT09_V3.1',
            ),
          );
          await container.read(onboardingCompleteProvider.future);
        });
        var disposed = false;
        Future<void> cleanup() async {
          if (disposed) return;
          disposed = true;
          container.dispose();
          await statusUpdates.close();
          await repo.dispose();
          await db.close();
        }

        addTearDown(cleanup);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const RingBuddyApp(),
          ),
        );
        for (var i = 0; i < 12; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);
        // Below the fold, and so not yet built, on the small large-text screen.
        if (scenario.text == 1.0) {
          expect(find.text('This week'), findsOneWidget);
        }
        expect(find.text('Sleep'), findsOneWidget);
        expect(
          tester.getBottomRight(find.byType(TodayScreen)).dy,
          greaterThan(tester.getTopLeft(find.byType(FloatingTabBar)).dy),
          reason: 'Main-tab content extends behind the floating dock',
        );
        if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/today_${scenario.name}.png'),
          );
        }
        if (const bool.fromEnvironment('CAPTURE_PREVIEWS') &&
            scenario.name != 'large_text') {
          Future<void> showPalette(AppPalette palette) async {
            await tester.runAsync(
              () => db.patchDocument('appearance', {
                'palette': palette.name,
              }, healthData: false),
            );
            for (var i = 0; i < 6; i++) {
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 20)),
              );
              await tester.pump(const Duration(milliseconds: 100));
            }
          }

          for (final palette in [
            AppPalette.classic,
            AppPalette.ocean,
            AppPalette.sand,
            AppPalette.rose,
          ]) {
            await showPalette(palette);
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile(
                'goldens/today_${palette.name}_${scenario.name}.png',
              ),
            );
          }
          await showPalette(AppPalette.navy);
        }
        if (scenario.name == 'dark') {
          Future<void> settlePage() async {
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)),
            );
            await tester.pump();
          }

          String location() =>
              container.read(routerProvider).state.matchedLocation;
          Future<void> swipeTab(bool forward) async {
            await tester.dragFrom(
              Offset(scenario.width * (forward ? 0.8 : 0.2), 140),
              Offset(scenario.width * (forward ? -0.7 : 0.7), 0),
            );
            await settlePage();
          }

          // Swipe through all four tabs, without wrapping at either end.
          await swipeTab(false);
          expect(location(), AppRoutes.today);
          for (final route in [
            AppRoutes.vitals,
            AppRoutes.trends,
            AppRoutes.guidance,
          ]) {
            await swipeTab(true);
            expect(location(), route);
          }
          await swipeTab(true);
          expect(location(), AppRoutes.guidance);
          for (final route in [
            AppRoutes.trends,
            AppRoutes.vitals,
            AppRoutes.today,
          ]) {
            await swipeTab(false);
            expect(location(), route);
          }

          // Keep the same scroll position when swiping away and returning.
          final todayScroll = find
              .descendant(
                of: find.byType(TodayScreen),
                matching: find.byType(Scrollable),
              )
              .first;
          final todayPosition = tester
              .state<ScrollableState>(todayScroll)
              .position;
          final savedOffset = todayPosition.maxScrollExtent / 2;
          expect(savedOffset, greaterThan(0));
          todayPosition.jumpTo(savedOffset);
          await tester.pump();
          await swipeTab(true);
          await swipeTab(false);
          expect(todayPosition.pixels, closeTo(savedOffset, 0.1));
          todayPosition.jumpTo(0);
          await tester.pump();

          // Retarget a dock animation before it reaches the next page.
          await tester.tap(find.text('Guidance').last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 40));
          final animatedPage = tester
              .widget<PageView>(find.byKey(const ValueKey('main-tab-pages')))
              .controller!
              .page!;
          expect(animatedPage, greaterThan(0));
          expect(animatedPage, lessThan(3));
          await tester.tap(find.text('Today').last);
          await settlePage();
          expect(location(), AppRoutes.today);
          final mainPages = tester.widget<PageView>(
            find.byKey(const ValueKey('main-tab-pages')),
          );
          expect(mainPages.controller!.page, closeTo(0, 0.01));

          final today = container.read(todayDateProvider);
          for (final route in [
            AppRoutes.activity(today),
            AppRoutes.heart(today),
            for (final signal in ['hrv', 'oxygen', 'temperature', 'stress'])
              AppRoutes.heart(today, signal: signal),
          ]) {
            unawaited(container.read(routerProvider).push(route));
            await settlePage();
            DateTime selectedDate() =>
                tester.widget<DayPager>(find.byType(DayPager)).date;
            expect(selectedDate(), today);
            final historyPages = find.byKey(
              const ValueKey('day-history-pages'),
            );
            final top = tester.getTopLeft(historyPages).dy + 45;
            await tester.dragFrom(
              Offset(scenario.width * 0.2, top),
              Offset(scenario.width * 0.7, 0),
            );
            await settlePage();
            expect(
              selectedDate(),
              DateTime(today.year, today.month, today.day - 1),
            );
            expect(
              location(),
              route.split('?').first,
              reason: 'Detail paging must never switch the main tab',
            );
            await tester.tap(
              find.byTooltip(
                route.startsWith('/sleep') ? 'Next night' : 'Next day',
              ),
            );
            await settlePage();
            expect(selectedDate(), today);
            if (route.startsWith('/activity')) {
              // Inspecting an activity chart must not navigate to another day.
              final chart = find.byType(DayBarChart).hitTestable();
              await tester.ensureVisible(chart);
              await tester.pump();
              await tester.drag(chart, const Offset(180, 0));
              await settlePage();
              expect(selectedDate(), today);
            }
            container.read(routerProvider).pop();
            await settlePage();
            expect(location(), AppRoutes.today);
          }
          expect(tester.takeException(), isNull);
        }
        await tester.tap(find.text('Trends').last);
        await tester.pump();
        for (var i = 0; i < 8; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);
        if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/trends_${scenario.name}.png'),
          );
        }
        await tester.tap(find.text('Today').last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byTooltip('Ring · Battery 82%'));
        await tester.pump();
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);
        if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ring_${scenario.name}.png'),
          );
        }
        await tester.pageBack();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byTooltip('Settings').hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          container.read(routerProvider).state.matchedLocation,
          AppRoutes.settings,
        );
        expect(tester.takeException(), isNull);
        if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/settings_${scenario.name}.png'),
          );
        }
        await tester.tap(find.text('Appearance'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.ensureVisible(find.text('Forest'));
        await tester.pump();
        await tester.tap(find.text('Forest'));
        for (var i = 0; i < 8; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(container.read(appPaletteProvider).value, AppPalette.forest);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Navy'));
        await tester.pump();
        await tester.tap(find.text('Navy'));
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(container.read(appPaletteProvider).value, AppPalette.navy);
        if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/appearance_${scenario.name}.png'),
          );
        }
        await tester.pageBack();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pageBack();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.ensureVisible(find.text('Sleep'));
        await tester.pump();
        await tester.tap(find.text('Sleep'));
        for (var i = 0; i < 8; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.text('Asleep'), findsWidgets);
        expect(tester.takeException(), isNull);
        if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/sleep_${scenario.name}.png'),
          );
        }
        statusUpdates.add(
          const RingStatus(
            connection: RingConnectionState.disconnected,
            deviceId: 'preview',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Ring not connected'), findsNothing);
        expect(find.text('Asleep'), findsWidgets);
        await tester.pageBack();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        // Today is still scrolled down to its Sleep card, past the heading.
        await tester.scrollUntilVisible(
          find.text('Ring paused').hitTestable(),
          -200,
          scrollable: find
              .descendant(
                of: find.byType(CustomScrollView).hitTestable().last,
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.text('Ring paused').hitTestable(), findsOneWidget);
        await tester.runAsync(
          () => db.savePreferences(
            const PreferencesCompanion(connectionPaused: Value(false)),
          ),
        );
        for (var i = 0; i < 4; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.text('Ring offline').hitTestable(), findsOneWidget);
        if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/connection_${scenario.name}.png'),
          );
        }
        await tester.tap(find.text('Ring offline').hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          container.read(routerProvider).state.matchedLocation,
          AppRoutes.ring,
        );
        statusUpdates.add(
          const RingStatus(
            connection: RingConnectionState.connected,
            deviceId: 'preview',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Ring not connected'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await tester.runAsync(cleanup);
      },
    );
  }
}
