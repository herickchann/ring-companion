import 'package:ring_companion/features/routine/experiments_screen.dart';
import 'package:ring_companion/features/routine/habits_screen.dart';
import 'package:ring_companion/features/routine/schedule_screen.dart';
import 'package:ring_companion/features/diagnostics/diagnostics_screen.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/features/activity/activity_screen.dart';
import 'package:ring_companion/features/activity/training_screen.dart';
import 'package:ring_companion/features/activity/workout_session_screen.dart';
import 'package:ring_companion/features/battery/battery_screen.dart';
import 'package:ring_companion/features/body/body_screen.dart';
import 'package:ring_companion/features/firmware/firmware_screen.dart';
import 'package:ring_companion/features/gestures/gestures_screen.dart';
import 'package:ring_companion/features/heart/heart_screen.dart';
import 'package:ring_companion/features/onboarding/onboarding_screen.dart';
import 'package:ring_companion/features/pairing/pairing_screen.dart';
import 'package:ring_companion/features/score/score_detail_screen.dart';
import 'package:ring_companion/features/ring/ring_screen.dart';
import 'package:ring_companion/features/settings/appearance_settings.dart';
import 'package:ring_companion/features/settings/data_screen.dart';
import 'package:ring_companion/features/settings/health_store_screen.dart';
import 'package:ring_companion/features/settings/profile_screen.dart';
import 'package:ring_companion/features/settings/reminders_screen.dart';
import 'package:ring_companion/features/settings/settings_screen.dart';
import 'package:ring_companion/features/shell/main_shell.dart';
import 'package:ring_companion/features/shell/swipeable_tab_container.dart';
import 'package:ring_companion/features/sleep/sleep_debt_screen.dart';
import 'package:ring_companion/features/sleep/sleep_screen.dart';
import 'package:ring_companion/features/vitals/spot_check_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(onboardingCompleteProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    refreshListenable: refresh,
    initialLocation: '/',
    redirect: (context, state) {
      final onboarding = ref.read(onboardingCompleteProvider);
      // Hold the current route until we know, rather than flashing onboarding.
      if (!onboarding.hasValue) return null;

      final complete = onboarding.value ?? false;
      final atOnboarding = state.matchedLocation.startsWith('/onboarding');

      if (!complete && !atOnboarding) return '/onboarding';
      if (complete && atOnboarding) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.experiments,
        builder: (context, state) => const ExperimentsScreen(),
      ),
      GoRoute(
        path: AppRoutes.habits,
        builder: (context, state) => HabitsScreen(
          initialTab: switch (state.uri.queryParameters['tab']) {
            'caffeine' => 1,
            'breathe' => 2,
            _ => 0,
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.schedule,
        builder: (context, state) => const ScheduleScreen(),
      ),
      GoRoute(
        path: AppRoutes.sleepDebt,
        builder: (context, state) => const SleepDebtScreen(),
      ),
      GoRoute(
        path: AppRoutes.diagnostics,
        builder: (context, state) => const DiagnosticsScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/pairing',
        builder: (context, state) => const PairingScreen(),
      ),
      GoRoute(
        path: AppRoutes.ring,
        builder: (context, state) => const RingScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.appearance,
        builder: (context, state) => const AppearanceScreen(),
      ),
      GoRoute(
        path: AppRoutes.reminders,
        builder: (context, state) => const RemindersScreen(),
      ),
      GoRoute(
        path: AppRoutes.healthStore,
        builder: (context, state) => const HealthStoreScreen(),
      ),
      GoRoute(
        path: AppRoutes.data,
        builder: (context, state) => const DataScreen(),
      ),
      GoRoute(
        path: AppRoutes.spotCheck,
        builder: (context, state) => const SpotCheckScreen(),
      ),
      // The three pillars, pushed over the tabs from Today's cards. The route
      // only sets the day a page opens on; paging from there is the page's
      // own state, so an open "More details" stays open from day to day.
      GoRoute(
        path: '/sleep',
        builder: (context, state) =>
            SleepScreen(date: AppRoutes.dayFrom(state.uri)),
      ),
      GoRoute(
        path: '/heart',
        builder: (context, state) => HeartScreen(
          date: AppRoutes.dayFrom(state.uri),
          signal: state.uri.queryParameters['signal'],
        ),
      ),
      GoRoute(
        path: '/activity',
        builder: (context, state) =>
            ActivityScreen(date: AppRoutes.dayFrom(state.uri)),
      ),
      GoRoute(
        path: AppRoutes.workout,
        builder: (context, state) => const WorkoutSessionScreen(),
      ),
      GoRoute(
        path: AppRoutes.training,
        builder: (context, state) => const TrainingScreen(),
      ),
      GoRoute(
        path: AppRoutes.body,
        builder: (context, state) => const BodyScreen(),
      ),
      GoRoute(
        path: AppRoutes.gestures,
        builder: (context, state) => const GesturesScreen(),
      ),
      GoRoute(
        path: AppRoutes.firmware,
        builder: (context, state) => const FirmwareScreen(),
      ),
      GoRoute(
        path: AppRoutes.battery,
        builder: (context, state) => const BatteryScreen(),
      ),
      GoRoute(
        path: '/score/:kind',
        pageBuilder: (context, state) {
          final kind = ScoreKind.values.firstWhere(
            (value) => value.name == state.pathParameters['kind'],
            orElse: () => ScoreKind.readiness,
          );
          // The day views can be paged back through the record, so the day
          // being read travels with the route. Without it the breakdown
          // always reported today, whichever night you opened it from.
          final date = AppRoutes.dayFrom(state.uri);
          // Fade through: the score is set as type on the day views and as a
          // dial here, and cross-fading the page reads better than morphing
          // one into the other.
          return CustomTransitionPage(
            key: state.pageKey,
            transitionDuration: Motion.scaled(context, Motion.transition),
            child: ScoreDetailScreen(kind: kind, date: date),
            transitionsBuilder: (context, animation, secondary, child) =>
                FadeTransition(
                  opacity: CurvedAnimation(
                    parent: animation,
                    curve: Motion.transitionCurve,
                  ),
                  child: child,
                ),
          );
        },
      ),
      StatefulShellRoute(
        navigatorContainerBuilder: (context, shell, children) =>
            SwipeableTabContainer(navigationShell: shell, children: children),
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: MainShellBranches.build(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
