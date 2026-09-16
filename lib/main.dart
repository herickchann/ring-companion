import 'package:colmi_portal/app.dart';
import 'package:colmi_portal/data/colmi/debug_trace.dart';
import 'package:colmi_portal/core/providers/app_providers.dart';
import 'package:colmi_portal/domain/services/reminder_scheduler.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DebugTrace.init();

  final container = ProviderContainer();

  // Restore the paired ring and start listening before the first frame, so
  // Today has real state to render rather than a flash of empty.
  final repository = container.read(ringRepositoryProvider);
  await repository.initialize();
  await container.read(notificationServiceProvider).initialize();

  ReminderScheduler(
    database: container.read(appDatabaseProvider),
    notifications: container.read(notificationServiceProvider),
    repository: repository,
  ).start();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const ColmiPortalApp(),
    ),
  );
}
