import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/widgets/floating_tab_bar.dart';
import 'package:ring_companion/core/widgets/ring_connection_banner.dart';
import 'package:ring_companion/core/widgets/ring_glyph.dart';
import 'package:ring_companion/features/home/today_screen.dart';
import 'package:ring_companion/features/routine/guidance_screen.dart';
import 'package:ring_companion/features/settings/settings_screen.dart';
import 'package:ring_companion/features/trends/trends_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(ringStatusProvider).value;
    final paused =
        ref.watch(preferencesProvider).value?.connectionPaused ?? false;
    final connectionHint =
        status != null && status.isPaired && !status.isConnected
        ? ringConnectionLabel(status, paused)
        : null;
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
              icon: RingGlyph(RingGlyphKind.trends),
              selectedIcon: RingGlyph(RingGlyphKind.trends, selected: true),
              label: 'Trends',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Guidance',
            ),
            NavigationDestination(
              icon: RingConnectionGlyph(),
              selectedIcon: RingConnectionGlyph(selected: true),
              label: 'Ring',
              tooltip: connectionHint,
            ),
          ],
        ),
      ),
    );
  }
}

/// Readings, trends, guidance and device controls each have a stable home.
class MainShellBranches {
  MainShellBranches._();

  static List<StatefulShellBranch> build() => [
    _branch(AppRoutes.today, const TodayScreen()),
    _branch(AppRoutes.trends, const TrendsScreen()),
    _branch(AppRoutes.guidance, const GuidanceScreen()),
    _branch(AppRoutes.ring, const SettingsScreen()),
  ];

  static StatefulShellBranch _branch(String path, Widget screen) {
    return StatefulShellBranch(
      preload: true,
      routes: [GoRoute(path: path, builder: (context, state) => screen)],
    );
  }
}
