import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/floating_tab_bar.dart';

double contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return first > second
      ? (first + 0.05) / (second + 0.05)
      : (second + 0.05) / (first + 0.05);
}

void main() {
  testWidgets(
    'Dock floats, labels contrast and final content clears it in every theme',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final palette in AppPalette.values) {
        for (final brightness in Brightness.values) {
          for (final scale in [1.0, 1.8]) {
            final colors = AppColors.forPalette(palette, brightness);
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.forPalette(palette, brightness),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    padding: const EdgeInsets.only(bottom: 34),
                    textScaler: TextScaler.linear(scale),
                    disableAnimations: true,
                  ),
                  child: child!,
                ),
                home: Scaffold(
                  key: ValueKey((palette, brightness, scale)),
                  extendBody: true,
                  body: AppScreen(
                    title: 'Today',
                    showHeader: false,
                    slivers: [
                      ScreenContent(
                        children: [
                          for (var i = 0; i < 30; i++)
                            SizedBox(height: 80, child: Text('Reading $i')),
                          const Text(
                            'Final setting',
                            key: ValueKey('last-row'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  bottomNavigationBar: FloatingTabBar(
                    selectedIndex: 0,
                    onDestinationSelected: (_) {},
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.today),
                        label: 'Today',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.show_chart),
                        label: 'Trends',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.explore),
                        label: 'Guidance',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.circle_outlined),
                        label: 'Ring',
                      ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pump();
            final dock = find.byType(FloatingTabBar);
            final dockTop = tester.getTopLeft(dock).dy;
            expect(
              tester.getBottomRight(find.byType(AppScreen)).dy,
              greaterThan(dockTop),
            );
            final scroll = tester
                .state<ScrollableState>(find.byType(Scrollable).first)
                .position;
            scroll.jumpTo(scroll.maxScrollExtent);
            await tester.pump();
            expect(
              tester.getBottomRight(find.byKey(const ValueKey('last-row'))).dy,
              lessThan(dockTop),
              reason: '$palette $brightness at $scale',
            );

            final material = tester.widget<Material>(
              find.descendant(of: dock, matching: find.byType(Material)).first,
            );
            final fill =
                (tester
                            .widget<DecoratedBox>(
                              find
                                  .descendant(
                                    of: find.byType(AnimatedAlign),
                                    matching: find.byType(DecoratedBox),
                                  )
                                  .first,
                            )
                            .decoration
                        as BoxDecoration)
                    .color!;
            for (final label in ['Today', 'Trends', 'Guidance', 'Ring']) {
              final text = tester.widget<AnimatedDefaultTextStyle>(
                find
                    .ancestor(
                      of: find.text(label),
                      matching: find.byType(AnimatedDefaultTextStyle),
                    )
                    .first,
              );
              expect(
                contrast(
                  text.style.color!,
                  label == 'Today' ? fill : material.color!,
                ),
                greaterThanOrEqualTo(4.5),
                reason: '$palette $brightness $label',
              );
            }
            final outline =
                (material.shape! as RoundedRectangleBorder).side.color;
            expect(contrast(outline, colors.ground), greaterThan(1.3));
            expect(tester.takeException(), isNull);
          }
        }
      }
      await tester.pumpWidget(const SizedBox());
    },
  );
}
