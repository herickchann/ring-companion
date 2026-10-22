import 'package:ring_companion/app.dart';
import 'package:ring_companion/data/colmi/debug_trace.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'dart:async';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: RingBuddyApp(initialize: () => _initialize(container)),
    ),
  );
}

Future<void> _initialize(ProviderContainer container) async {
  await FlutterBluePlus.setOptions(restoreState: true);
  await DebugTrace.init();

  // Restore local state behind the splash. Bluetooth reconnect and history
  // sync continue independently, so opening the app never waits for the ring.
  final repository = container.read(ringRepositoryProvider);
  await repository.initialize();
  await container.read(onboardingCompleteProvider.future);
  await container.read(notificationServiceProvider).initialize();

  final reminders = container.read(reminderSchedulerProvider);
  reminders.start();
  container.listen(
    preferencesProvider,
    (_, _) => unawaited(reminders.runNow()),
  );
  container.listen(
    localDocumentsProvider,
    (_, _) => unawaited(reminders.runNow()),
  );
}
