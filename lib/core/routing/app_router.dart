import 'package:colmi_portal/core/motion/motion.dart';
import 'package:colmi_portal/core/providers/app_providers.dart';
import 'package:colmi_portal/domain/models/scores.dart';
import 'package:colmi_portal/features/gestures/gestures_screen.dart';
import 'package:colmi_portal/features/onboarding/onboarding_screen.dart';
import 'package:colmi_portal/features/pairing/pairing_screen.dart';
import 'package:colmi_portal/features/score/score_detail_screen.dart';
import 'package:colmi_portal/features/shell/main_shell.dart';
import 'package:colmi_portal/features/vitals/vitals_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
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
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/pairing',
        builder: (context, state) => const PairingScreen(),
      ),
      GoRoute(
        path: '/vitals',
        builder: (context, state) => const VitalsScreen(),
      ),
      GoRoute(
        path: '/gestures',
        builder: (context, state) => const GesturesScreen(),
      ),
      GoRoute(
        path: '/score/:kind',
        pageBuilder: (context, state) {
          final kind = ScoreKind.values.firstWhere(
            (value) => value.name == state.pathParameters['kind'],
            orElse: () => ScoreKind.readiness,
          );
          // The day views can be scrolled back through the month, so the day
          // being read travels with the route. Without it the breakdown
          // always reported today, whichever night you opened it from.
          final date = DateTime.tryParse(
            state.uri.queryParameters['date'] ?? '',
          );
          // Fade through: the score is set as type on the day views and as a
          // dial here, and cross-fading the page reads better than morphing
          // one into the other.
          return CustomTransitionPage(
            key: state.pageKey,
            transitionDuration: Motion.transition,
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
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: MainShellBranches.build(),
      ),
    ],
  );
});
