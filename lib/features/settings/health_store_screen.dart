import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/services/health_sync_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HealthStoreScreen extends StatelessWidget {
  const HealthStoreScreen({super.key});

  @override
  Widget build(BuildContext context) => DetailScreen(
    title: HealthSyncService.storeName,
    children: const [
      DashboardPanel(
        // The group ends in its footer rather than in a row.
        padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: _HealthStore(),
      ),
    ],
  );
}

/// Mirroring into Health Connect or Apple Health.
///
/// Hidden entirely where there is no health store to write to — this project
/// also builds for macOS, and the plugin has nothing to say there.
class _HealthStore extends ConsumerWidget {
  const _HealthStore();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!HealthSyncService.isSupportedPlatform) {
      return const SizedBox.shrink();
    }

    final database = ref.watch(appDatabaseProvider);
    final service = ref.watch(healthSyncServiceProvider);
    final prefs = ref.watch(preferencesProvider).value;
    final availability = ref.watch(healthAvailabilityProvider).value;
    if (prefs == null || availability == null) {
      return const SizedBox.shrink();
    }

    final store = HealthSyncService.storeName;
    final ready = availability == HealthStoreAvailability.available;

    Future<void> setEnabled(bool value) async {
      final messenger = ScaffoldMessenger.of(context);
      if (value) {
        // Asked for at the moment it's needed, as the reminders above do.
        // The platform's own sheet is where per-type choices are made.
        final granted = await service.requestPermissions();
        if (!granted) {
          messenger.showSnackBar(
            SnackBar(content: Text('$store access was not granted.')),
          );
          return;
        }
      }
      await database.savePreferences(
        PreferencesCompanion(healthSyncEnabled: Value(value)),
      );
      if (value) await mirrorNow(messenger, service, store);
    }

    return SettingGroup(
      showHeading: false,
      title: store,
      footer:
          'Sharing sends your ring data to $store. Importing only brings in recent workouts.',
      children: [
        if (!ready)
          SettingRow(
            icon: Icons.download_outlined,
            title: availability == HealthStoreAvailability.needsUpdate
                ? 'Update $store'
                : 'Install $store',
            subtitle: 'Needed before your ring data can be shared',
            onTap: service.installStore,
          )
        else ...[
          SettingSwitch(
            icon: Icons.favorite_outline,
            title: 'Share with $store',
            subtitle: 'Sends new data after every ring sync',
            value: prefs.healthSyncEnabled,
            onChanged: setEnabled,
          ),
          SettingRow(
            icon: Icons.sync,
            title: 'Send now',
            subtitle: prefs.healthLastError,
            value: prefs.healthLastError != null
                ? null
                : Format.relative(prefs.healthLastMirroredAt),
            enabled: prefs.healthSyncEnabled,
            onTap: () =>
                mirrorNow(ScaffoldMessenger.of(context), service, store),
          ),
          SettingRow(
            icon: Icons.download_outlined,
            title: 'Import workouts',
            subtitle: 'Read the last 30 days from $store',
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                final added = await service.importWorkouts();
                if (!context.mounted) return;
                if (added > 0) {
                  ref.invalidate(dailyMetricsProvider);
                  ref.invalidate(historyProvider);
                }
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      added == 0
                          ? 'No new workouts found. Check workout access in $store.'
                          : 'Imported $added ${added == 1 ? 'workout' : 'workouts'}.',
                    ),
                  ),
                );
              } on Exception {
                if (!messenger.mounted) return;
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      'Could not import workouts. Check workout access in $store.',
                    ),
                  ),
                );
              } on StateError {
                if (!messenger.mounted) return;
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      'Allow RingBuddy to read workouts in $store.',
                    ),
                  ),
                );
              }
            },
          ),
          SettingRow(
            icon: Icons.layers_clear_outlined,
            title: 'Remove shared data',
            subtitle: 'Deletes what this app wrote to $store',
            destructive: true,
            enabled: prefs.healthSyncEnabled,
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              await service.removeMirroredData();
              messenger.showSnackBar(
                SnackBar(content: Text('Removed from $store.')),
              );
            },
          ),
        ],
      ],
    );
  }

  /// Runs a pass the user asked for, so it ignores the throttle that keeps
  /// automatic passes from piling up.
  static Future<void> mirrorNow(
    ScaffoldMessengerState messenger,
    HealthSyncService service,
    String store,
  ) async {
    final result = await service.mirror(force: true);
    final skipped = result.skippedTypes;
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          _ when !result.succeeded => result.error!,
          _ when skipped.isNotEmpty =>
            'Sent ${result.written} to $store. Not shared: '
                '${skipped.join(', ')}.',
          _ => 'Sent ${result.written} values to $store.',
        }),
      ),
    );
  }
}
