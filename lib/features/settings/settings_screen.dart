import 'package:colmi_portal/core/feedback/haptics.dart';
import 'package:colmi_portal/core/format/formatters.dart';
import 'package:colmi_portal/core/platform/background_link.dart';
import 'package:colmi_portal/core/providers/app_providers.dart';
import 'package:colmi_portal/core/routing/routes.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/core/theme/app_theme.dart';
import 'package:colmi_portal/core/widgets/app_screen.dart';
import 'package:colmi_portal/core/widgets/section.dart';
import 'package:colmi_portal/core/widgets/ring_finish_picker.dart';
import 'package:colmi_portal/core/widgets/ring_model.dart';
import 'package:colmi_portal/core/widgets/setting_row.dart';
import 'package:colmi_portal/core/widgets/sync_sonar.dart';
import 'package:colmi_portal/data/colmi/colmi_ble_client.dart';
import 'package:colmi_portal/data/local/app_database.dart';
import 'package:colmi_portal/domain/models/ring_alarm.dart';
import 'package:colmi_portal/domain/models/battery_report.dart';
import 'package:colmi_portal/domain/models/ring_finish.dart';
import 'package:colmi_portal/domain/models/ring_status.dart';
import 'package:colmi_portal/domain/models/samples.dart';
import 'package:colmi_portal/domain/models/user_profile.dart';
import 'package:colmi_portal/domain/services/export_service.dart';
import 'package:colmi_portal/domain/services/health_sync_service.dart';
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
      onRefresh: () => ref.read(ringRepositoryProvider).syncNow(),
      slivers: [
        ScreenContent(
          children: [
            _Device(status: status),
            const Gap.section(),
            const SectionHeader('Measure'),
            const _MeasureRows(),
            const Gap.section(),
            SectionHeader(
              'Sync',
              trailing: status.sync.isRunning
                  ? const Text('Running')
                  : null,
            ),
            _Sync(status: status),
            const Gap.section(),
            if (BackgroundLink.isSupported) ...[
              const _KeepConnected(),
              const Gap.section(),
            ],
            _RingControls(status: status),
            const Gap.section(),
            _SensorScheduling(status: status),
            const Gap.section(),
            const SectionHeader('Alarms'),
            const _Alarms(),
            const Gap.section(),
            const SectionHeader(
              'You',
              subtitle: 'The ring uses these for its own calorie and '
                  'distance figures.',
            ),
            const _Profile(),
            const Gap.section(),
            const _Notifications(),
            const Gap.section(),
            const _Appearance(),
            const Gap.section(),
            // Gated here as well as inside, so devices with no health store
            // don't carry the section's spacing either.
            if (HealthSyncService.isSupportedPlatform) ...[
              const _HealthStore(),
              const Gap.section(),
            ],
            const _Data(),
            const Gap.section(),
            const _VersionFooter(),
          ],
        ),
      ],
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
        'Colmi Portal ${info.version} (${info.buildNumber})',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.colors.inkFaint,
            ),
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
      return EmptyState(
        icon: Icons.radio_button_unchecked,
        title: 'No ring paired',
        message: 'Pair your Colmi ring to begin.',
        action: FilledButton(
          onPressed: () => context.push('/pairing'),
          child: const Text('Pair a ring'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The one drawn object on the page, and the only thing here that is
        // a thing rather than a setting.
        Center(
          child: RingModel(
            state: ringModelStateFor(status),
            finish: status.finish ?? RingFinish.silver,
            size: 168,
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.deviceName ?? 'Colmi ring',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    switch (status.connection) {
                      RingConnectionState.connected => 'Connected',
                      RingConnectionState.reconnecting =>
                        'Looking for your ring…',
                      RingConnectionState.connecting => 'Connecting…',
                      _ => 'Not connected',
                    },
                    style: theme.textTheme.bodySmall?.copyWith(
                      color:
                          status.isConnected ? colors.deep : colors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            // Connecting is automatic. The button only exists to stop it, or
            // to resume after it was stopped — so while the app is looking
            // for the ring it offers the stop, not a Connect that would do
            // nothing the app is not already doing.
            FilledButton.tonal(
              onPressed: () => status.isConnected || status.isSearching
                  ? repository.disconnect()
                  : repository.reconnect(),
              child: Text(
                status.isConnected || status.isSearching
                    ? 'Disconnect'
                    : 'Connect',
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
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
              ? 'Supported'
              : 'Not available on this ring',
        ),
        const Rule(),
        // The one setting on this page that changes nothing about the ring.
        // It is here because the ring cannot be asked.
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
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
              const SizedBox(height: 14),
              RingFinishPicker(
                selected: status.finish,
                onSelected: repository.setFinish,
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
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
          Text(
            value,
            style: AppTheme.numeral(theme.textTheme.bodySmall),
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
          onTap: () => context.push('/gestures'),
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
    final repository = ref.watch(ringRepositoryProvider);
    final states = ref.watch(syncStatesProvider).value ?? {};

    if (status.sync.isRunning) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SyncSonar(progress: status.sync, size: 78),
          const SizedBox(height: 20),
          SyncStageList(progress: status.sync),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < MetricStream.values.length; i++) ...[
          if (i > 0) const Rule(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    MetricStream.values[i].label,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
                Text(
                  Format.relative(states[MetricStream.values[i]]),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => repository.syncNow(),
          child: const Text('Sync now'),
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
      title: 'Connection',
      footer: 'Android can still stop the app overnight to save power. For '
          'the most reliable link, set this app\'s battery usage to '
          'Unrestricted in the system settings.',
      children: [
        SettingSwitch(
          title: 'Stay connected in the background',
          subtitle: 'Shows a quiet notification so Android keeps reading the '
              'ring while the app is closed',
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
      title: 'Ring controls',
      footer: enabled ? null : 'Connect the ring to use these.',
      children: [
        SettingRow(
          icon: Icons.vibration,
          title: 'Find my ring',
          subtitle: 'Buzzes the ring so you can hear it',
          enabled: enabled,
          onTap: repository.findRing,
        ),
        SettingRow(
          icon: Icons.notifications_active_outlined,
          title: 'Test notification',
          subtitle: 'Sends a message to the ring display',
          enabled: enabled,
          onTap: () => repository.pushNotification(
            'Colmi Portal',
            'Connected',
          ),
        ),
        SettingRow(
          icon: Icons.power_settings_new,
          title: 'Power off ring',
          subtitle: 'It restarts when placed on the charger',
          enabled: enabled,
          onTap: () => _confirm(
            context,
            ref,
            title: 'Power off the ring?',
            message: 'It will stop recording until you put it on the '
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
            message: 'Every reading still on the ring is erased. Data '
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
          title: 'Sensor scheduling',
          footer: 'Read from the ring, not assumed. Turning a sensor off '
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
        const Gap(28),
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

class _Alarms extends ConsumerWidget {
  const _Alarms();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final repository = ref.watch(ringRepositoryProvider);
    final alarms = ref.watch(alarmsProvider).value ?? [];

    Future<void> addAlarm() async {
      final time = await showTimePicker(
        context: context,
        initialTime: const TimeOfDay(hour: 7, minute: 0),
      );
      if (time == null) return;
      final existing = alarms
          .map(
            (row) => RingAlarm(
              hour: row.hour,
              minute: row.minute,
              enabled: row.enabled,
              weekdayMask: row.weekdayMask,
              label: row.label,
            ),
          )
          .toList();
      await repository.saveAlarmsToRing([
        ...existing,
        RingAlarm(hour: time.hour, minute: time.minute),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (alarms.isEmpty)
          Text(
            'No alarms set. The ring vibrates rather than making a sound.',
            style: theme.textTheme.bodySmall,
          )
        else
          for (var i = 0; i < alarms.length; i++) ...[
            if (i > 0) const Rule(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Text(
                    '${alarms[i].hour.toString().padLeft(2, '0')}:'
                    '${alarms[i].minute.toString().padLeft(2, '0')}',
                    style: AppTheme.numeral(theme.textTheme.headlineSmall),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      alarms[i].weekdayMask == 0x7f
                          ? 'Every day'
                          : 'Selected days',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final remaining = alarms
                          .where((row) => row.id != alarms[i].id)
                          .map(
                            (row) => RingAlarm(
                              hour: row.hour,
                              minute: row.minute,
                              enabled: row.enabled,
                              weekdayMask: row.weekdayMask,
                            ),
                          )
                          .toList();
                      await repository.saveAlarmsToRing(remaining);
                    },
                  ),
                ],
              ),
            ),
          ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: addAlarm,
          icon: const Icon(Icons.add),
          label: const Text('Add alarm'),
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
        const Gap(26),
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
        const Gap(26),
        Row(
          children: [
            Expanded(child: Text('Sex', style: theme.textTheme.bodyLarge)),
            SegmentedButton<BiologicalSex>(
              segments: const [
                ButtonSegment(
                  value: BiologicalSex.female,
                  label: Text('Female'),
                ),
                ButtonSegment(
                  value: BiologicalSex.male,
                  label: Text('Male'),
                ),
              ],
              selected: {profile.sex},
              showSelectedIcon: false,
              onSelectionChanged: (selection) => save(
                PreferencesCompanion(sex: Value(selection.first.index)),
              ),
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
            onPressed:
                value - step >= min ? () => onChanged(value - step) : null,
          ),
          SizedBox(
            width: 82,
            child: Text(
              '$value $unit',
              textAlign: TextAlign.center,
              style: AppTheme.numeral(theme.textTheme.bodyMedium)
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed:
                value + step <= max ? () => onChanged(value + step) : null,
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
          subtitle: 'After an hour of sitting still',
          value: prefs.moveReminders,
          onChanged: (value) => toggle(
            value,
            (v) => PreferencesCompanion(moveReminders: Value(v)),
          ),
        ),
        SettingSwitch(
          title: 'Low battery alert',
          subtitle: 'So the ring never dies overnight',
          value: prefs.lowBatteryAlert,
          onChanged: (value) => toggle(
            value,
            (v) => PreferencesCompanion(lowBatteryAlert: Value(v)),
          ),
        ),
        SettingSwitch(
          title: 'Cycle insights',
          subtitle: 'Reads the temperature shift in your own record. Not a '
              'medical assessment.',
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

class _Appearance extends ConsumerWidget {
  const _Appearance();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final database = ref.watch(appDatabaseProvider);
    final prefs = ref.watch(preferencesProvider).value;
    if (prefs == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Appearance'),
        // Full width rather than squeezed against a label: three options of
        // equal standing should get equal room.
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Auto')),
            ButtonSegment(value: 1, label: Text('Light')),
            ButtonSegment(value: 2, label: Text('Dark')),
          ],
          selected: {prefs.themeMode},
          showSelectedIcon: false,
          onSelectionChanged: (selection) {
            Haptics.tap();
            database.savePreferences(
              PreferencesCompanion(themeMode: Value(selection.first)),
            );
          },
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
      title: store,
      footer: ready
          ? 'Sent one way: nothing is ever read back. Samsung Health has '
              'refused step data from other apps since 2020, so expect steps '
              'to reach $store but stop there — sleep, heart rate and '
              'workouts carry through.'
          : '$store is where Samsung Health and other apps pick up your '
              'ring data.',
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
            onTap: () => mirrorNow(
              ScaffoldMessenger.of(context),
              service,
              store,
            ),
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
        content: Text(
          switch (result) {
            _ when !result.succeeded => result.error!,
            _ when skipped.isNotEmpty =>
              'Sent ${result.written} to $store. Not shared: '
                  '${skipped.join(', ')}.',
            _ => 'Sent ${result.written} values to $store.',
          },
        ),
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
      final history = await ref.read(historyProvider(365).future);
      final withData = history.where((day) => day.hasAnyData).toList();
      // The charge log is exported too, and is worth having on its own: a
      // ring that has reported nothing but battery still has something to
      // say about what it has been claiming.
      final battery = await ref
          .read(appDatabaseProvider)
          .recentBatteryReadings(limit: 1);
      if (withData.isEmpty && battery.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Nothing to export yet.')),
        );
        return;
      }
      await ref
          .read(exportServiceProvider)
          .shareDailyMetrics(withData, format: format);
    }

    return SettingGroup(
      title: 'Your data',
      children: [
        SettingRow(
          icon: Icons.table_chart_outlined,
          title: 'Export as CSV',
          subtitle: 'One row per day, plus the charge log',
          onTap: () => export(ExportFormat.csv),
        ),
        SettingRow(
          icon: Icons.data_object,
          title: 'Export as JSON',
          subtitle: 'Every sleep stage segment and the charge log',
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
                  'Every sample, night and score stored on this device is '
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
