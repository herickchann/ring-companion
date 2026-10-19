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
  await FlutterBluePlus.setOptions(restoreState: true);
  await DebugTrace.init();

  final container = ProviderContainer();

  // Restore the paired ring and start listening before the first frame, so
  // Today has real state to render rather than a flash of empty.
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

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const RingBuddyApp(),
    ),
  );
}
