import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/platform/background_link.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/ring_connection_banner.dart';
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
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class RingScreen extends ConsumerWidget {
  const RingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();

    return DetailScreen(
      title: 'Ring',
      onRefresh: () => ref.read(ringRepositoryProvider).syncNow(),
      children: [
        DashboardPanel(
          accent: context.colors.vitals,
          ambient: true,
          // Paired, the card ends in a row; unpaired, in a button.
          padding: status.isPaired
              ? AppTheme.cardListPadding
              : AppTheme.cardPadding,
          child: _Device(status: status),
        ),
        const Gap(12),
        DashboardPanel(
          accent: context.colors.readiness,
          padding: AppTheme.cardListPadding,
          child: _Sync(status: status),
        ),
        const Gap(12),
        DashboardPanel(
          accent: context.colors.alert,
          padding: AppTheme.cardListPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Live tools',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Gap(4),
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
                const Gap(4),
                const _KeepConnected(),
                const Gap(12),
                const Rule(),
                const Gap(12),
              ],
              Text(
                'Automatic readings',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const Gap(4),
              _SensorScheduling(status: status),
            ],
          ),
        ),
        const Gap(12),
        DashboardDisclosure(
          title: 'Device maintenance',
          icon: Icons.build_outlined,
          subtitle: 'Power off, reset or forget the ring',
          accent: context.colors.alert,
          child: _RingControls(status: status),
        ),
        const Gap(12),
        // Everything that is about the app rather than the ring.
        DashboardPanel(
          padding: AppTheme.cardRowsPadding,
          child: SettingRow(
            icon: Icons.settings_outlined,
            title: 'Settings',
            subtitle: 'Profile, appearance, reminders and your data',
            onTap: () => context.push(AppRoutes.settings),
          ),
        ),
      ],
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
    // Brings up the reconnect help while the page stays open.
    ref.watch(minuteClockProvider);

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
          const Gap(12),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: () => context.push(AppRoutes.pairing),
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
                  const Gap(4),
                  Text(
                    'Your saved readings are still here. The ring reconnects when it’s in range.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                TextButton.icon(
                  style: AppTheme.inlineAction,
                  onPressed: () => status.isConnected || status.isSearching
                      ? repository.disconnect()
                      : repository.reconnect(),
                  icon: Icon(
                    status.isConnected || status.isSearching
                        ? Icons.link_off_rounded
                        : Icons.bluetooth_searching_rounded,
                    size: 18,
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
                const SizedBox(width: 16),
                Expanded(child: details),
              ],
            );
          },
        ),
        if (status.isUnreachableAt(DateTime.now())) ...[
          const Gap(12),
          const Rule(),
          const Gap(12),
          const RingReconnectHelp(),
        ],
        const Gap(12),
        const Rule(),
        DisclosureRow(
          storageKey: 'ring-details',
          title: 'Ring details',
          subtitle: report.level == null
              ? 'Battery, firmware and finish'
              : 'Last reported battery · ${report.level}%',
          children: [
            const Rule(),
            // The number verbatim and what it has been doing, counted in readings
            // rather than in days. "Flat for 15 days" claimed a fortnight of
            // watching when the app had asked the ring eight times; the page
            // behind this row shows when those readings were taken.
            SettingRow(
              title: 'Battery',
              subtitle: switch (report.trend) {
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
            SettingRow(
              title: 'Firmware',
              subtitle: status.firmwareRevision ?? 'Unknown',
              // The version is also the way in to installing another one, which
              // is rare enough to live behind the number rather than beside it.
              onTap: () => context.push(AppRoutes.firmware),
            ),
            const Rule(),
            SettingRow(
              title: 'Sleep & temperature',
              subtitle: status.supportsBigData
                  ? 'Supported'
                  : 'Not available on this ring',
            ),
            const Rule(),
            // The one setting on this page that changes nothing about the ring.
            // It is here because the ring cannot be asked.
            Padding(
              padding: AppTheme.rowPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Finish',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This only changes the picture.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  RingFinishPicker(
                    selected: status.finish,
                    onSelected: repository.setFinish,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (status.errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            status.errorMessage!,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.alert),
          ),
          const Gap(12),
        ],
      ],
    );
  }
}

/// The live-measurement screens, reachable by name.
///
/// The spot check used to be findable only by guessing that the heart-rate tile
/// on Today was a link. It is a destination, so it is listed as one.
///
/// The gesture trainer is deliberately not listed: this ring sends motion about
/// once a second, too slowly to catch a flick or a twist.
class _MeasureRows extends StatelessWidget {
  const _MeasureRows();

  @override
  Widget build(BuildContext context) {
    return SettingRow(
      icon: Icons.favorite_outline,
      title: 'Spot check',
      subtitle: 'Measure heart rate or blood oxygen now',
      onTap: () => context.push(AppRoutes.spotCheck),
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
        padding: const EdgeInsets.symmetric(horizontal: 16),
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
          const Gap(12),
          Text(
            status.sync.currentStage?.label ?? 'Reading your ring…',
            style: theme.textTheme.bodySmall,
          ),
          const Gap(4),
          LinearProgressIndicator(
            value: status.sync.fraction,
            color: colors.readiness,
            backgroundColor: colors.lineStrong,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
        const Gap(12),
        const Rule(),
        DisclosureRow(
          storageKey: 'sync-history-readings',
          leading: Icon(
            running ? Icons.sensors_rounded : Icons.history_rounded,
            size: 20,
            color: colors.readiness,
          ),
          title: running ? 'Progress by reading' : 'Last sync by reading',
          children: [
            if (running)
              SyncStageList(progress: status.sync)
            else
              FactList(
                rows: [
                  for (final stream in MetricStream.values)
                    (stream.label, Format.relative(states[stream])),
                ],
              ),
          ],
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
          'Battery checks slow to every 15 minutes in the background. Force-closing the app stops the connection.',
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
          subtitle: 'Hiding it in Android settings won’t stop the connection.',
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
    if (confirmed ?? false) {
      Haptics.warn();
      await action();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(ringRepositoryProvider);
    final enabled = status.isConnected;

    return SettingGroup(
      showHeading: false,
      title: 'Ring controls',
      footer: enabled ? null : 'Connect the ring to power it off or reset it.',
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
                'This erases every reading still on the ring. What’s already synced to this phone stays. You can’t undo this.',
            confirmLabel: 'Reset ring',
            action: repository.factoryResetRing,
          ),
        ),
        if (status.isPaired)
          SettingRow(
            icon: Icons.link_off,
            title: 'Forget this ring',
            subtitle: 'Unpairs the device and stops syncing',
            destructive: true,
            onTap: () {
              Haptics.warn();
              repository.forgetRing();
            },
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
              'Turning a sensor off saves battery but leaves gaps in your history.',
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
        Text(
          'Heart rate every',
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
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
          'More frequent readings are more accurate but use more battery.',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.inkFaint),
        ),
      ],
    );
  }
}
