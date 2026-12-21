import 'package:ring_companion/core/widgets/page_heading.dart';
import 'appearance_settings.dart';
import 'package:ring_companion/core/widgets/app_segmented_control.dart';
import 'package:ring_companion/features/home/home_layout.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/platform/background_link.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/ring_finish_picker.dart';
import 'package:ring_companion/core/widgets/ring_model.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/core/widgets/sync_sonar.dart';
import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/battery_report.dart';
import 'package:ring_companion/domain/models/ring_finish.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/export_service.dart';
import 'package:ring_companion/domain/services/health_sync_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();

    // Titled to match its tab. The screen used to call itself "Ring &
    // settings" while the tab said "Ring", so the destination renamed itself
    // on arrival.
    return AppScreen(
      title: 'Ring',
      showHeader: false,
      onRefresh: () => ref.read(ringRepositoryProvider).syncNow(),
      slivers: [
        ScreenContent(
          children: [
            const PageHeading('Ring', subtitle: 'Your device and preferences'),
            DashboardPanel(
              accent: context.colors.vitals,
              ambient: true,
              child: _Device(status: status),
            ),
            const Gap(12),
            DashboardPanel(
              accent: context.colors.readiness,
              child: _Sync(status: status),
            ),
            const Gap(12),
            DashboardPanel(
              accent: context.colors.alert,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Live tools',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Gap(6),
                  const _MeasureRows(),
                ],
              ),
            ),
            const Gap(12),
            DashboardDisclosure(
              title: 'Connection & sensors',
              icon: Icons.sensors_rounded,
              subtitle: 'Background link and automatic readings',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (BackgroundLink.isSupported) ...[
                    Text(
                      'Background connection',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Gap(8),
                    const _KeepConnected(),
                    const Gap(12),
                    const Rule(),
                    const Gap(12),
                  ],
                  Text(
                    'Automatic readings',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const Gap(8),
                  _SensorScheduling(status: status),
                ],
              ),
            ),
            const Gap(12),
            const DashboardDisclosure(
              title: 'Your profile',
              icon: Icons.person_outline_rounded,
              subtitle: 'Used for calorie and distance estimates',
              child: _Profile(),
            ),
            const Gap(12),
            const DashboardDisclosure(
              title: 'Appearance',
              icon: Icons.palette_outlined,
              subtitle: 'Colors, light and dark mode',
              child: AppearanceSettings(showHeading: false),
            ),
            const Gap(12),
            const DashboardDisclosure(
              title: 'App preferences',
              icon: Icons.tune_rounded,
              subtitle: 'Dashboard and reminders',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Notifications(),
                  Gap(12),
                  Rule(),
                  Gap(12),
                  _TodayLayoutSetting(),
                ],
              ),
            ),
            if (HealthSyncService.isSupportedPlatform) ...[
              const Gap(12),
              DashboardDisclosure(
                title: HealthSyncService.storeName,
                icon: Icons.health_and_safety_outlined,
                subtitle: 'Share ring data and import workouts',
                child: const _HealthStore(),
              ),
            ],
            const Gap(12),
            DashboardDisclosure(
              title: 'Data & diagnostics',
              icon: Icons.storage_outlined,
              subtitle: 'Exports, validation captures and stored data',
              child: Column(
                children: [
                  SettingRow(
                    icon: Icons.bug_report_outlined,
                    title: 'Ring diagnostics',
                    subtitle: 'Record a private validation capture',
                    onTap: () => context.push(AppRoutes.diagnostics),
                  ),
                  const Rule(),
                  const _Data(),
                ],
              ),
            ),
            const Gap(12),
            DashboardDisclosure(
              title: 'Device maintenance',
              icon: Icons.build_outlined,
              subtitle: 'Power and factory reset controls',
              accent: context.colors.alert,
              child: _RingControls(status: status),
            ),
            const Gap(12),
            SettingRow(
              icon: Icons.explore_outlined,
              title: 'Guidance and routines',
              subtitle: 'Readiness, sleep plan, habits and experiments',
              onTap: () => context.go(AppRoutes.guidance),
            ),
            const Gap(12),
            const _VersionFooter(),
          ],
        ),
      ],
    );
  }
}

class _TodayLayoutSetting extends ConsumerWidget {
  const _TodayLayoutSetting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SettingRow(
      icon: Icons.dashboard_customize_outlined,
      title: 'Customize Today',
      subtitle: 'Reorder readings and choose what to show',
      onTap: () => showHomeLayoutSheet(
        context,
        ref.read(homeLayoutProvider).value ?? const HomeLayout(),
      ),
    );
  }
}

class _VersionFooter extends ConsumerWidget {
  const _VersionFooter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(packageInfoProvider).value;
    if (info == null) return const SizedBox.shrink();

    return Center(
      child: Text(
        'RingBuddy ${info.version} (${info.buildNumber})',
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: context.colors.inkFaint),
      ),
    );
  }
}

class _Device extends ConsumerWidget {
  const _Device({required this.status});

  final RingStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final repository = ref.watch(ringRepositoryProvider);
    final report =
        ref.watch(batteryReportProvider).value ?? const BatteryReport();

    if (!status.isPaired) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No ring paired', style: theme.textTheme.titleMedium),
          const Gap(4),
          Text(
            'Pair your Colmi ring to begin.',
            style: theme.textTheme.bodySmall,
          ),
          const Gap(8),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: () => context.push('/pairing'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Pair a ring'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final model = RingModel(
              state: ringModelStateFor(status),
              finish: status.finish ?? RingFinish.silver,
              size: 72,
            );
            final details = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status.deviceName ?? 'COLMI ring',
                  style: theme.textTheme.titleMedium,
                ),
                const Gap(2),
                Text(
                  switch (status.connection) {
                    RingConnectionState.connected => 'Connected',
                    RingConnectionState.reconnecting => 'Waiting for your ring',
                    RingConnectionState.connecting => 'Connecting…',
                    _ => 'Not connected',
                  },
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: status.isConnected ? colors.deep : colors.inkMuted,
                  ),
                ),
                if (!status.isConnected) ...[
                  const Gap(6),
                  Text(
                    'Your saved readings are available. The ring reconnects when it is reachable; you can pause the connection while it is off.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: () => status.isConnected || status.isSearching
                      ? repository.disconnect()
                      : repository.reconnect(),
                  icon: Icon(
                    status.isConnected || status.isSearching
                        ? Icons.link_off_rounded
                        : Icons.bluetooth_searching_rounded,
                    size: 17,
                  ),
                  label: Text(
                    status.isSearching
                        ? 'Pause connection'
                        : status.isConnected
                        ? 'Disconnect'
                        : 'Connect',
                  ),
                ),
              ],
            );
            if (constraints.maxWidth < 220 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.3) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: model),
                  const Gap(8),
                  details,
                ],
              );
            }
            return Row(
              children: [
                model,
                const SizedBox(width: 12),
                Expanded(child: details),
              ],
            );
          },
        ),
        const Gap(8),
        const Rule(),
        Theme(
          data: theme.copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: const PageStorageKey('ring-details'),
            tilePadding: EdgeInsets.zero,
            minTileHeight: 48,
            dense: true,
            visualDensity: VisualDensity.standard,
            title: Text('Ring details', style: theme.textTheme.titleSmall),
            subtitle: Text(
              report.level == null
                  ? 'Battery, firmware and finish'
                  : 'Last reported battery · ${report.level}%',
              style: theme.textTheme.bodySmall,
            ),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Rule(),
                  // The number verbatim and what it has been doing, counted in readings
                  // rather than in days. "Flat for 15 days" claimed a fortnight of
                  // watching when the app had asked the ring eight times; the page
                  // behind this row shows when those readings were taken.
                  _InfoRow(
                    label: 'Battery',
                    value: switch (report.trend) {
                      BatteryTrend.unknown => 'Unknown',
                      BatteryTrend.charging =>
                        'Charging · ${Format.relative(report.readAt)}',
                      BatteryTrend.holding when report.steadyReadings > 1 =>
                        '${report.level}% · unchanged in ${report.steadyReadings} readings',
                      BatteryTrend.holding =>
                        '${report.level}% · read ${Format.relative(report.readAt)}',
                      BatteryTrend.falling =>
                        '${report.level}% · falling for ${Format.elapsed(report.steadySince)}',
                    },
                    onTap: () => context.push(AppRoutes.battery),
                  ),
                  const Rule(),
                  _InfoRow(
                    label: 'Firmware',
                    value: status.firmwareRevision ?? 'Unknown',
                    // The version is also the way in to installing another one, which
                    // is rare enough to live behind the number rather than beside it.
                    onTap: () => context.push(AppRoutes.firmware),
                  ),
                  const Rule(),
                  _InfoRow(
                    label: 'Sleep & temperature',
                    value: status.supportsBigData
                        ? 'Bluetooth channel available'
                        : 'Not available on this ring',
                  ),
                  const Rule(),
                  // The one setting on this page that changes nothing about the ring.
                  // It is here because the ring cannot be asked.
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Finish', style: theme.textTheme.bodyLarge),
                        const SizedBox(height: 3),
                        Text(
                          'Your ring cannot report its own colour, so this only '
                          'changes the picture.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.inkFaint,
                          ),
                        ),
                        const SizedBox(height: 10),
                        RingFinishPicker(
                          selected: status.finish,
                          onSelected: repository.setFinish,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (status.errorMessage != null) ...[
          const SizedBox(height: 14),
          Text(
            status.errorMessage!,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.alert),
          ),
        ],
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3;
          final labelText = Text(label, style: theme.textTheme.bodyLarge);
          final valueText = Text(
            value,
            style: AppTheme.numeral(theme.textTheme.bodySmall),
          );
          return Row(
            children: [
              Expanded(
                child: stacked
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          labelText,
                          const SizedBox(height: 4),
                          valueText,
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(child: labelText),
                          const SizedBox(width: 12),
                          Flexible(child: valueText),
                        ],
                      ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: context.colors.inkFaint,
                ),
              ],
            ],
          );
        },
      ),
    );

    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}

/// The live-measurement screens, reachable by name.
///
/// Live vitals used to be findable only by guessing that the heart-rate tile
/// on Today was a link, and the gesture trainer only by reading to the bottom
/// of a settings group called "Ring controls". Both are destinations, so both
/// are listed as destinations.
class _MeasureRows extends StatelessWidget {
  const _MeasureRows();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SettingRow(
          icon: Icons.favorite_outline,
          title: 'Live vitals',
          subtitle: 'Spot-check heart rate and blood oxygen',
          onTap: () => context.push('/vitals'),
        ),
        const Rule(),
        SettingRow(
          icon: Icons.gesture_outlined,
          title: 'Gesture trainer',
          subtitle: 'Record and match ring motions',
          onTap: () => context.push(AppRoutes.gestures),
        ),
      ],
    );
  }
}

class _Sync extends ConsumerWidget {
  const _Sync({required this.status});

  final RingStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final repository = ref.watch(ringRepositoryProvider);
    final states = ref.watch(syncStatesProvider).value ?? {};
    final running = status.sync.isRunning;
    final highContrast = MediaQuery.highContrastOf(context);
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sync & history', style: theme.textTheme.titleMedium),
        Text('Saved on this phone', style: theme.textTheme.bodySmall),
      ],
    );
    final syncButton = FilledButton.tonalIcon(
      onPressed: running ? null : () => repository.syncNow(),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        backgroundColor: highContrast
            ? theme.colorScheme.primary
            : theme.colorScheme.secondaryContainer,
        foregroundColor: highContrast
            ? theme.colorScheme.onPrimary
            : colors.ink,
        side: BorderSide(
          color: highContrast
              ? colors.ink
              : colors.readiness.withValues(alpha: 0.3),
        ),
        elevation: 0,
        textStyle: theme.textTheme.labelLarge,
      ),
      icon: const Icon(Icons.sync_rounded, size: 18),
      label: Text(running ? 'Syncing…' : 'Sync now'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 280 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.3) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [heading, const Gap(8), syncButton],
              );
            }
            return Row(
              children: [
                Expanded(child: heading),
                const SizedBox(width: 12),
                syncButton,
              ],
            );
          },
        ),
        if (running) ...[
          const Gap(10),
          Text(
            status.sync.currentStage?.label ?? 'Reading your ring…',
            style: theme.textTheme.bodySmall,
          ),
          const Gap(6),
          LinearProgressIndicator(
            value: status.sync.fraction,
            color: colors.readiness,
            backgroundColor: colors.lineStrong,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
        const Gap(8),
        const Rule(),
        Theme(
          data: theme.copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: const PageStorageKey('sync-history-readings'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 4),
            minTileHeight: 48,
            dense: true,
            visualDensity: VisualDensity.standard,
            iconColor: colors.readiness,
            collapsedIconColor: colors.inkMuted,
            leading: Icon(
              running ? Icons.sensors_rounded : Icons.history_rounded,
              size: 20,
              color: colors.readiness,
            ),
            title: Text(
              running ? 'Progress by reading' : 'Last sync by reading',
              style: theme.textTheme.titleSmall,
            ),
            children: [
              if (running)
                SyncStageList(progress: status.sync)
              else
                Column(
                  children: [
                    for (var i = 0; i < MetricStream.values.length; i++) ...[
                      if (i > 0) const Rule(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                MetricStream.values[i].label,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Text(
                                Format.relative(states[MetricStream.values[i]]),
                                textAlign: TextAlign.end,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The one switch for the foreground service that holds the ring's link while
/// the app is closed. Android only: Apple platforms need nothing of the kind.
class _KeepConnected extends ConsumerWidget {
  const _KeepConnected();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final database = ref.watch(appDatabaseProvider);
    final notifications = ref.watch(notificationServiceProvider);
    final prefs = ref.watch(preferencesProvider).value;
    if (prefs == null) return const SizedBox.shrink();

    return SettingGroup(
      showHeading: false,
      title: 'Connection',
      footer:
          'Battery checks slow to every 15 minutes in the background and may '
          'wait while your phone sleeps. Connection changes update as Android '
          'reports them. Force-closing the app stops the link.',
      children: [
        SettingSwitch(
          title: 'Stay connected in the background',
          subtitle:
              'Keep the ring linked with a silent battery and connection '
              'notification.',
          value: prefs.keepConnectedInBackground,
          onChanged: (value) async {
            // Without the permission the notification is hidden, though the
            // service still runs — asked for at the moment it matters.
            if (value) await notifications.requestPermission();
            await database.savePreferences(
              PreferencesCompanion(keepConnectedInBackground: Value(value)),
            );
          },
        ),
        SettingRow(
          icon: Icons.notifications_none,
          title: 'Show or hide ring notification',
          subtitle:
              'Choose visibility in Android settings. Hiding it leaves the '
              'background connection enabled.',
          onTap: () async {
            await notifications.requestPermission();
            final opened = await const BackgroundLink()
                .openNotificationSettings();
            if (!opened && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Could not open notification settings.'),
                ),
              );
            }
          },
        ),
      ],
    );
  }
}

class _RingControls extends ConsumerWidget {
  const _RingControls({required this.status});

  final RingStatus status;

  Future<void> _confirm(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    required String message,
    required String confirmLabel,
    required Future<void> Function() action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await action();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(ringRepositoryProvider);
    final enabled = status.isConnected;

    return SettingGroup(
      showHeading: false,
      title: 'Ring controls',
      footer: enabled ? null : 'Connect the ring to use these.',
      children: [
        SettingRow(
          icon: Icons.power_settings_new,
          title: 'Power off ring',
          subtitle: 'It restarts when placed on the charger',
          enabled: enabled,
          onTap: () => _confirm(
            context,
            ref,
            title: 'Power off the ring?',
            message:
                'It will stop recording until you put it on the '
                'charger.',
            confirmLabel: 'Power off',
            action: repository.powerOffRing,
          ),
        ),
        SettingRow(
          icon: Icons.restart_alt,
          title: 'Factory reset ring',
          subtitle: 'Erases everything stored on the ring',
          destructive: true,
          enabled: enabled,
          onTap: () => _confirm(
            context,
            ref,
            title: 'Factory reset the ring?',
            message:
                'Every reading still on the ring is erased. Data '
                'already synced to this phone is kept. This cannot be '
                'undone.',
            confirmLabel: 'Reset ring',
            action: repository.factoryResetRing,
          ),
        ),
      ],
    );
  }
}

class _SensorScheduling extends ConsumerWidget {
  const _SensorScheduling({required this.status});

  final RingStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final repository = ref.watch(ringRepositoryProvider);
    final sensors = status.sensors;
    final enabled = status.isConnected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingGroup(
          showHeading: false,
          title: 'Sensor scheduling',
          footer:
              'Read from the ring, not assumed. Turning a sensor off '
              'saves battery but leaves gaps in your history.',
          children: [
            SettingSwitch(
              title: 'Blood oxygen overnight',
              value: sensors.spO2Enabled ?? false,
              enabled: enabled,
              onChanged: repository.setAutoSpO2,
            ),
            SettingSwitch(
              title: 'Stress tracking',
              value: sensors.stressEnabled ?? false,
              enabled: enabled,
              onChanged: repository.setAutoStress,
            ),
            SettingSwitch(
              title: 'HRV tracking',
              value: sensors.hrvEnabled ?? false,
              enabled: enabled,
              onChanged: repository.setAutoHrv,
            ),
            SettingSwitch(
              title: 'Skin temperature',
              value: sensors.temperatureEnabled ?? false,
              enabled: enabled,
              onChanged: repository.setAutoTemperature,
            ),
          ],
        ),
        const Gap(16),
        Text('Heart rate every', style: theme.textTheme.bodyLarge),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final minutes in [0, 5, 10, 15, 30, 60])
              ChoiceChip(
                label: Text(minutes == 0 ? 'Off' : '$minutes min'),
                selected: (sensors.heartRateIntervalMinutes ?? -1) == minutes,
                showCheckmark: false,
                onSelected: enabled
                    ? (_) {
                        Haptics.tap();
                        repository.setHeartRateInterval(minutes);
                      }
                    : null,
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'A shorter interval gives a sharper resting heart rate and '
          'recovery index, at the cost of battery life.',
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 11.5,
            color: colors.inkFaint,
          ),
        ),
      ],
    );
  }
}

class _Profile extends ConsumerWidget {
  const _Profile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final database = ref.watch(appDatabaseProvider);
    final repository = ref.watch(ringRepositoryProvider);
    final profile = ref.watch(userProfileProvider).value;
    if (profile == null) return const SizedBox.shrink();

    Future<void> save(PreferencesCompanion companion) async {
      await database.savePreferences(companion);
      // The ring's own calorie maths depends on these, so push them across.
      await repository.pushProfileToRing();
      await repository.recomputeScores();
      ref.read(dataVersionProvider.notifier).state++;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _NumberRow(
          label: 'Height',
          value: profile.heightCm,
          unit: 'cm',
          min: 120,
          max: 220,
          onChanged: (value) =>
              save(PreferencesCompanion(heightCm: Value(value))),
        ),
        const Rule(),
        _NumberRow(
          label: 'Weight',
          value: profile.weightKg,
          unit: 'kg',
          min: 35,
          max: 200,
          onChanged: (value) =>
              save(PreferencesCompanion(weightKg: Value(value))),
        ),
        const Rule(),
        _NumberRow(
          label: 'Age',
          value: profile.age,
          unit: 'years',
          min: 12,
          max: 100,
          onChanged: (value) => save(PreferencesCompanion(age: Value(value))),
        ),
        const Gap(16),
        Text('Goals', style: theme.textTheme.titleMedium),
        const SizedBox(height: 14),
        _NumberRow(
          label: 'Steps',
          value: profile.stepGoal,
          unit: 'steps',
          min: 2000,
          max: 25000,
          step: 500,
          onChanged: (value) =>
              save(PreferencesCompanion(stepGoal: Value(value))),
        ),
        const Rule(),
        _NumberRow(
          label: 'Sleep',
          value: profile.sleepGoalMinutes,
          unit: 'min',
          min: 300,
          max: 660,
          step: 15,
          onChanged: (value) =>
              save(PreferencesCompanion(sleepGoalMinutes: Value(value))),
        ),
        const Rule(),
        _NumberRow(
          label: 'Active calories',
          value: profile.calorieGoal,
          unit: 'kcal',
          min: 100,
          max: 1500,
          step: 50,
          onChanged: (value) =>
              save(PreferencesCompanion(calorieGoal: Value(value))),
        ),
        const Gap(16),
        Row(
          children: [
            Expanded(child: Text('Sex', style: theme.textTheme.bodyLarge)),
            AppSegmentedControl<BiologicalSex>(
              segments: const [
                ButtonSegment(
                  value: BiologicalSex.female,
                  label: Text('Female'),
                ),
                ButtonSegment(value: BiologicalSex.male, label: Text('Male')),
              ],
              selected: {profile.sex},

              onSelectionChanged: (selection) =>
                  save(PreferencesCompanion(sex: Value(selection.first.index))),
            ),
          ],
        ),
      ],
    );
  }
}

class _NumberRow extends StatelessWidget {
  const _NumberRow({
    required this.label,
    required this.value,
    required this.unit,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1,
  });

  final String label;
  final int value;
  final String unit;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: value - step >= min
                ? () => onChanged(value - step)
                : null,
          ),
          SizedBox(
            width: 82,
            child: Text(
              '$value $unit',
              textAlign: TextAlign.center,
              style: AppTheme.numeral(
                theme.textTheme.bodyMedium,
              )?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: value + step <= max
                ? () => onChanged(value + step)
                : null,
          ),
        ],
      ),
    );
  }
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
          subtitle: 'Unavailable until movement coverage is verified',
          value: false,
          enabled: false,
          onChanged: null,
        ),
        SettingSwitch(
          title: 'Low battery alert',
          subtitle: 'With a fresh reported level of 20% or less',
          value: prefs.lowBatteryAlert,
          onChanged: (value) => toggle(
            value,
            (v) => PreferencesCompanion(lowBatteryAlert: Value(v)),
          ),
        ),
        SettingSwitch(
          title: 'Cycle journal',
          subtitle:
              'Descriptive skin-temperature trends and manually logged periods.',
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
          'Sharing sends ring data to $store. Importing reads only recent '
          'workouts and keeps them in RingBuddy.',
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

class _Data extends ConsumerWidget {
  const _Data();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    Future<void> export(ExportFormat format) async {
      final messenger = ScaffoldMessenger.of(context);
      final box = context.findRenderObject() as RenderBox?;
      final origin = box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size;
      try {
        final history = await ref.read(historyProvider(365).future);
        final withData = history.where((day) => day.hasAnyData).toList();
        // The charge log is exported too, and is worth having on its own: a
        // ring that has reported nothing but battery still has something to
        // say about what it has been claiming.
        final battery = await ref
            .read(appDatabaseProvider)
            .recentBatteryReadings(limit: 1);
        final documents = await ref
            .read(appDatabaseProvider)
            .documentsWithPrefix('journal:');
        final experiments = await ref
            .read(appDatabaseProvider)
            .documentsWithPrefix('experiment:');
        if (withData.isEmpty &&
            battery.isEmpty &&
            documents.isEmpty &&
            experiments.isEmpty &&
            (await ref.read(recentWorkoutsProvider.future)).isEmpty) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Nothing to export yet.')),
          );
          return;
        }
        await ref
            .read(exportServiceProvider)
            .shareDailyMetrics(
              withData,
              format: format,
              sharePositionOrigin: origin,
            );
      } catch (error) {
        if (messenger.mounted) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text("Could not share the export. Please try again."),
            ),
          );
        }
      }
    }

    return SettingGroup(
      showHeading: false,
      title: 'Your data',
      children: [
        SettingRow(
          icon: Icons.table_chart_outlined,
          title: 'Export as CSV',
          subtitle: 'Daily rows, charge/workout logs and a context file',
          onTap: () => export(ExportFormat.csv),
        ),
        SettingRow(
          icon: Icons.data_object,
          title: 'Export as JSON',
          subtitle: 'Health history, journals, experiments and provenance',
          onTap: () => export(ExportFormat.json),
        ),
        SettingRow(
          icon: Icons.delete_forever_outlined,
          title: 'Delete all health data',
          subtitle: 'Keeps the ring paired',
          destructive: true,
          onTap: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Delete all health data?'),
                content: Text(
                  'Every sample, night, journal, experiment, score, diagnostic capture and generated export stored on this device is '
                  'removed. Data still on the ring can be synced again. '
                  'This cannot be undone.',
                  style: theme.textTheme.bodyMedium,
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            );
            if (confirmed ?? false) {
              await ref.read(exportServiceProvider).deleteAllHealthData();
              ref.read(dataVersionProvider.notifier).state++;
            }
          },
        ),
        SettingRow(
          icon: Icons.link_off,
          title: 'Forget this ring',
          subtitle: 'Unpairs the device and stops syncing',
          destructive: true,
          onTap: () => ref.read(ringRepositoryProvider).forgetRing(),
        ),
      ],
    );
  }
}
