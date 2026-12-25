import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) => const DetailScreen(
    title: 'Reminders',
    children: [
      DashboardPanel(
        padding: AppTheme.cardRowsPadding,
        child: _Notifications(),
      ),
    ],
  );
}

class _Notifications extends ConsumerWidget {
  const _Notifications();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final database = ref.watch(appDatabaseProvider);
    final notifications = ref.watch(notificationServiceProvider);
    final prefs = ref.watch(preferencesProvider).value;
    if (prefs == null) return const SizedBox.shrink();

    Future<void> toggle(
      bool value,
      PreferencesCompanion Function(bool) build,
    ) async {
      // Ask for permission at the moment it's needed, not on first launch.
      if (value) await notifications.requestPermission();
      await database.savePreferences(build(value));
    }

    return SettingGroup(
      showHeading: false,
      title: 'Reminders',
      children: [
        SettingSwitch(
          title: 'Bedtime reminder',
          subtitle: 'A nudge before your usual bedtime',
          value: prefs.bedtimeReminder,
          onChanged: (value) => toggle(
            value,
            (v) => PreferencesCompanion(bedtimeReminder: Value(v)),
          ),
        ),
        SettingSwitch(
          title: 'Morning summary',
          subtitle: 'Readiness and sleep when you wake',
          value: prefs.morningSummary,
          onChanged: (value) => toggle(
            value,
            (v) => PreferencesCompanion(morningSummary: Value(v)),
          ),
        ),
        SettingSwitch(
          title: 'Move reminders',
          subtitle: 'Not available yet',
          value: false,
          enabled: false,
          onChanged: null,
        ),
        SettingSwitch(
          title: 'Low battery alert',
          subtitle: 'When the battery drops to 20%',
          value: prefs.lowBatteryAlert,
          onChanged: (value) => toggle(
            value,
            (v) => PreferencesCompanion(lowBatteryAlert: Value(v)),
          ),
        ),
        SettingSwitch(
          title: 'Cycle journal',
          subtitle: 'Temperature trends and the periods you log',
          value: prefs.cycleInsights,
          onChanged: (value) => toggle(
            value,
            (v) => PreferencesCompanion(cycleInsights: Value(v)),
          ),
        ),
      ],
    );
  }
}
