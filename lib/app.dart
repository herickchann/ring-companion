import 'package:ring_companion/core/lifecycle/app_lifecycle.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/app_router.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RingCompanionApp extends ConsumerWidget {
  const RingCompanionApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep the router alive across onboarding state changes so redirect sees
    // the latest value without rebuilding navigation.
    ref.watch(onboardingCompleteProvider);

    return AppLifecycleCoordinator(
      child: MaterialApp.router(
        title: 'Ring Rhythm',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ref.watch(themeModeProvider),
        routerConfig: ref.watch(routerProvider),
      ),
    );
  }
}
