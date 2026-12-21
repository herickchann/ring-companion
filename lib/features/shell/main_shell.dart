import 'package:flutter/services.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/widgets/floating_tab_bar.dart';
import 'package:ring_companion/core/widgets/ring_glyph.dart';
import 'package:ring_companion/features/home/today_screen.dart';
import 'package:ring_companion/features/routine/guidance_screen.dart';
import 'package:ring_companion/features/trends/trends_screen.dart';
import 'package:ring_companion/features/vitals/vitals_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
          ),
      child: Scaffold(
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: FloatingTabBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            // Only on a real move — a haptic for re-tapping the tab you are
            // already on is feedback for nothing.
            if (index != navigationShell.currentIndex) Haptics.tap();
            navigationShell.goBranch(
              index,
              // Tapping the current tab returns it to its root.
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          destinations: [
            NavigationDestination(
              icon: RingGlyph(RingGlyphKind.today),
              selectedIcon: RingGlyph(RingGlyphKind.today, selected: true),
              label: 'Today',
            ),
            NavigationDestination(
              icon: RingGlyph(RingGlyphKind.heart),
              selectedIcon: RingGlyph(RingGlyphKind.heart, selected: true),
              label: 'Vitals',
            ),
            NavigationDestination(
              icon: RingGlyph(RingGlyphKind.trends),
              selectedIcon: RingGlyph(RingGlyphKind.trends, selected: true),
              label: 'Trends',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Guidance',
            ),
          ],
        ),
      ),
    );
  }
}

/// The day, its readings, trends and guidance each have a stable home. Device
/// controls are visited far less, and open over the tabs from Today.
class MainShellBranches {
  MainShellBranches._();

  static List<StatefulShellBranch> build() => [
    _branch(AppRoutes.today, const TodayScreen()),
    _branch(AppRoutes.vitals, const VitalsScreen()),
    _branch(AppRoutes.trends, const TrendsScreen()),
    _branch(AppRoutes.guidance, const GuidanceScreen()),
  ];

  static StatefulShellBranch _branch(String path, Widget screen) {
    return StatefulShellBranch(
      preload: true,
      routes: [GoRoute(path: path, builder: (context, state) => screen)],
    );
  }
}
