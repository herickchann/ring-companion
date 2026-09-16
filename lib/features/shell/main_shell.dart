import 'package:colmi_portal/core/feedback/haptics.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/core/widgets/ring_glyph.dart';
import 'package:colmi_portal/features/activity/activity_screen.dart';
import 'package:colmi_portal/features/home/today_screen.dart';
import 'package:colmi_portal/features/settings/settings_screen.dart';
import 'package:colmi_portal/features/sleep/sleep_screen.dart';
import 'package:colmi_portal/features/trends/trends_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      // The bar takes the page's own colour, so a hairline is what separates
      // it from the content scrolling underneath. A filled tray would be a
      // band of furniture every screen has to end above.
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.line)),
        ),
        child: NavigationBar(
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
          destinations: const [
            NavigationDestination(
              icon: RingGlyph(RingGlyphKind.today),
              selectedIcon: RingGlyph(RingGlyphKind.today, selected: true),
              label: 'Today',
            ),
            NavigationDestination(
              icon: RingGlyph(RingGlyphKind.sleep),
              selectedIcon: RingGlyph(RingGlyphKind.sleep, selected: true),
              label: 'Sleep',
            ),
            NavigationDestination(
              icon: RingGlyph(RingGlyphKind.activity),
              selectedIcon: RingGlyph(RingGlyphKind.activity, selected: true),
              label: 'Activity',
            ),
            NavigationDestination(
              icon: RingGlyph(RingGlyphKind.trends),
              selectedIcon: RingGlyph(RingGlyphKind.trends, selected: true),
              label: 'Trends',
            ),
            NavigationDestination(
              icon: RingGlyph(RingGlyphKind.ring),
              selectedIcon: RingGlyph(RingGlyphKind.ring, selected: true),
              label: 'Ring',
            ),
          ],
        ),
      ),
    );
  }
}

class MainShellBranches {
  MainShellBranches._();

  static List<StatefulShellBranch> build() => [
    _branch('/', const TodayScreen()),
    _branch('/sleep', const SleepScreen()),
    _branch('/activity', const ActivityScreen()),
    _branch('/trends', const TrendsScreen()),
    _branch('/settings', const SettingsScreen()),
  ];

  static StatefulShellBranch _branch(String path, Widget screen) {
    return StatefulShellBranch(
      routes: [GoRoute(path: path, builder: (context, state) => screen)],
    );
  }
}
