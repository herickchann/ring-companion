import 'dart:async';

import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reconnects and syncs when the app returns to the foreground.
class AppLifecycleCoordinator extends ConsumerStatefulWidget {
  const AppLifecycleCoordinator({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLifecycleCoordinator> createState() =>
      _AppLifecycleCoordinatorState();
}

class _AppLifecycleCoordinatorState
    extends ConsumerState<AppLifecycleCoordinator>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // A launch behind the lock screen can already be paused before this
    // observer exists. Apply its power policy without waiting for a change.
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(ref.read(ringRepositoryProvider).onAppPaused());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final repository = ref.read(ringRepositoryProvider);
    if (state == AppLifecycleState.resumed) {
      ref.read(dataVersionProvider.notifier).state++;
      unawaited(repository.onAppResumed());
      unawaited(ref.read(reminderSchedulerProvider).runNow());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(repository.onAppPaused());
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
