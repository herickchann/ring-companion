import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/ambient_particles.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';

void main() {
  testWidgets('Ambient motion paints without rebuilding or blocking content', (
    tester,
  ) async {
    var builds = 0;
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: FrostedBackdrop(
          child: Center(
            child: GlassSurface(
              child: Builder(
                builder: (context) {
                  builds++;
                  return TextButton(
                    onPressed: () => taps++,
                    child: const Text('Open'),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    final initialBuilds = builds;
    await tester.pump(const Duration(seconds: 2));
    expect(builds, initialBuilds);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.tap(find.text('Open'));
    expect(taps, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  for (final highContrast in [false, true]) {
    testWidgets('Reduced motion stays still; high contrast: $highContrast', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: MediaQuery(
            data: MediaQueryData(
              disableAnimations: true,
              highContrast: highContrast,
            ),
            child: const FrostedBackdrop(
              child: Center(child: GlassSurface(child: Text('Saved readings'))),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(
        find.byType(AmbientParticles),
        highContrast ? findsNothing : findsOneWidget,
      );
      final filter = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
      expect(filter.enabled, !highContrast);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
