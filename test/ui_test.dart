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
              ringStatusProvider.overrideWith(
                (ref) => Stream.value(
                  RingStatus(
                    connection: RingConnectionState.connected,
                    deviceId: 'preview',
                    deviceName: 'COLMI R09 · Sample',
                    battery: 82,
                    batteryReadAt: DateTime.now(),
                    firmwareRevision: 'RT09_3.10.22_260420',
                    hardwareRevision: 'RT09_V3.1',
                  ),
                ),
              ),
            ],
          );
          await container.read(onboardingCompleteProvider.future);
        });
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
        expect(find.text('YOUR DAILY READINESS'), findsOneWidget);
        if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/today_${scenario.name}.png'),
          );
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
        await tester.tap(find.text('Ring').last);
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
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await tester.runAsync(() async {
          container.dispose();
          await repo.dispose();
          await db.close();
        });
      },
    );
  }
}
