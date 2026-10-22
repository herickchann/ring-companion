import 'package:ring_companion/core/widgets/ring_connection_banner.dart';
import 'package:ring_companion/core/lifecycle/app_lifecycle.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/app_router.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/features/startup/startup_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RingBuddyApp extends ConsumerWidget {
  const RingBuddyApp({super.key, this.initialize});

  final Future<void> Function()? initialize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep the router alive across onboarding state changes so redirect sees
    // the latest value without rebuilding navigation.
    ref.watch(onboardingCompleteProvider);

    return MaterialApp.router(
      title: 'RingBuddy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        final content = AppLifecycleCoordinator(
          child: RingConnectionFrame(child: child ?? const SizedBox.shrink()),
        );
        final boot = initialize;
        return boot == null
            ? content
            : StartupGate(initialize: boot, child: content);
      },
    );
  }
}
