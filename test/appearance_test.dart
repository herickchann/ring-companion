import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/appearance_provider.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_segmented_control.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/features/settings/appearance_settings.dart';

Future<void> waitForPalette(
  ProviderContainer container,
  AppPalette palette,
) async {
  final ready = Completer<void>();
  final subscription = container.listen(appPaletteProvider, (_, next) {
    if (next.value == palette && !ready.isCompleted) ready.complete();
  }, fireImmediately: true);
  try {
    await ready.future.timeout(const Duration(seconds: 5));
  } finally {
    subscription.close();
  }
}

void main() {
  test(
    'Navy default, palette persists across database reopening; invalid choice falls back',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'ringbuddy-appearance-',
      );
      final file = File('${directory.path}/settings.sqlite');
      var database = AppDatabase(NativeDatabase(file));
      var container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
      );
      try {
        expect(
          await container.read(appPaletteProvider.future),
          AppPalette.navy,
        );
        await database.patchDocument('appearance', {
          'palette': 'plum',
        }, healthData: false);
        await waitForPalette(container, AppPalette.plum);
        final rows = await database.documentsWithPrefix('appearance');
        expect(rows.single.healthData, isFalse);
        container.dispose();
        await database.close();
        database = AppDatabase(NativeDatabase(file));
        container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(database)],
        );
        expect(
          await container.read(appPaletteProvider.future),
          AppPalette.plum,
        );
        await database.patchDocument('appearance', {
          'palette': 'unknown',
        }, healthData: false);
        await waitForPalette(container, AppPalette.navy);
      } finally {
        container.dispose();
        await database.close();
        await directory.delete(recursive: true);
      }
    },
  );

  test('All palettes preserve health colors and readable text contrast', () {
    double contrast(Color a, Color b) {
      final first = a.computeLuminance();
      final second = b.computeLuminance();
      return first > second
          ? (first + .05) / (second + .05)
          : (second + .05) / (first + .05);
    }

    for (final brightness in Brightness.values) {
      final reference = AppColors.forPalette(AppPalette.navy, brightness);
      for (final palette in AppPalette.values) {
        final colors = AppColors.forPalette(palette, brightness);
        expect(
          [colors.deep, colors.rem, colors.light, colors.awake, colors.alert],
          [
            reference.deep,
            reference.rem,
            reference.light,
            reference.awake,
            reference.alert,
          ],
        );
        for (final surface in [
          colors.ground,
          colors.surface,
          colors.surfaceRaised,
        ]) {
          for (final ink in [
            colors.ink,
            colors.inkMuted,
            colors.inkFaint,
            colors.accent,
          ]) {
            expect(
              contrast(surface, ink),
              greaterThanOrEqualTo(4.5),
              reason: '${palette.name} $brightness text contrast',
            );
          }
        }
        expect(
          contrast(colors.accent, colors.onAccent),
          greaterThanOrEqualTo(4.5),
        );
      }
    }
  });

  for (final largeText in [false, true]) {
    testWidgets(
      'Appearance picker saves palette and adapts to large text: $largeText',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        late AppDatabase database;
        late ProviderContainer container;
        await tester.runAsync(() async {
          database = AppDatabase(NativeDatabase.memory());
          container = ProviderContainer(
            overrides: [appDatabaseProvider.overrideWithValue(database)],
          );
          await container.read(preferencesProvider.future);
          await container.read(appPaletteProvider.future);
        });
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: Consumer(
              builder: (context, ref, child) {
                final palette =
                    ref.watch(appPaletteProvider).value ?? AppPalette.navy;
                return MaterialApp(
                  theme: AppTheme.forPalette(palette, Brightness.dark),
                  home: MediaQuery(
                    data: MediaQueryData(
                      textScaler: TextScaler.linear(largeText ? 2 : 1),
                      disableAnimations: true,
                    ),
                    child: const Scaffold(
                      body: SingleChildScrollView(
                        padding: EdgeInsets.all(20),
                        child: AppearanceSettings(),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final choice in [
          AppPalette.classic,
          AppPalette.ocean,
          AppPalette.sand,
          AppPalette.rose,
        ]) {
          await tester.ensureVisible(find.text(choice.label));
          await tester.tap(find.text(choice.label));
          await tester.runAsync(() => waitForPalette(container, choice));
          await tester.pumpAndSettle();
          expect(container.read(appPaletteProvider).value, choice);
        }
        await tester.ensureVisible(find.text('Forest'));
        await tester.tap(find.text('Forest'));
        await tester.runAsync(
          () => waitForPalette(container, AppPalette.forest),
        );
        await tester.pumpAndSettle();
        expect(container.read(appPaletteProvider).value, AppPalette.forest);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Dark'));
        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          final prefs = await database.watchPreferences().firstWhere(
            (prefs) => prefs.themeMode == 2,
          );
          expect(prefs.themeMode, 2);
          expect((await database.document('appearance'))?['palette'], 'forest');
        });
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(() async {
          container.dispose();
          await database.close();
        });
      },
    );
  }

  testWidgets('Segmented control supports RTL, large text and disabled input', (
    tester,
  ) async {
    int selection = 7;
    bool enabled = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: const MediaQueryData(
                textScaler: TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: StatefulBuilder(
                builder: (context, setState) => SizedBox(
                  width: 240,
                  child: AppSegmentedControl<int>(
                    segments: const [
                      ButtonSegment(value: 7, label: Text('7 days')),
                      ButtonSegment(value: 30, label: Text('30 days')),
                    ],
                    selected: {selection},
                    onSelectionChanged: enabled
                        ? (values) => setState(() {
                            selection = values.first;
                            enabled = false;
                          })
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('30 days'));
    await tester.pumpAndSettle();
    expect(selection, 30);
    await tester.tap(find.text('7 days'));
    await tester.pumpAndSettle();
    expect(selection, 30);
    expect(tester.takeException(), isNull);
  });
}
