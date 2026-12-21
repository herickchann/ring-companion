import 'dart:async';

import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:ring_companion/data/colmi/colmi_ota_engine.dart';
import 'package:ring_companion/domain/models/firmware_image.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/domain/models/battery_report.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Writes a firmware image the user supplies to the ring.
///
/// Deliberately not an updater. The app cannot tell whether a newer firmware
/// exists: the vendor app asks a signed API for the download URL, and the
/// files themselves are published under a path named for the ring's hardware
/// revision with no index. So this screen does the one half that can be done
/// honestly — it takes a file the user found and installs it — and says
/// plainly that finding the file is theirs to do.
class FirmwareScreen extends ConsumerStatefulWidget {
  const FirmwareScreen({super.key});

  @override
  ConsumerState<FirmwareScreen> createState() => _FirmwareScreenState();
}

class _FirmwareScreenState extends ConsumerState<FirmwareScreen> {
  FirmwareImage? _image;
  OtaProgress _progress = const OtaProgress.idle();
  StreamSubscription<OtaProgress>? _progressSubscription;

  /// A probe or an install is in flight.
  bool _busy = false;

  /// The last thing that happened, in one line, for anything that is not the
  /// upload's own progress.
  String? _outcome;
  bool _outcomeIsBad = false;

  @override
  void initState() {
    super.initState();
    final repository = ref.read(ringRepositoryProvider);
    _progress = repository.firmwareUpdates.current;
    _progressSubscription = repository.firmwareUpdates.progress.listen((
      progress,
    ) {
      if (mounted) setState(() => _progress = progress);
    });
  }

  @override
  void dispose() {
    _progressSubscription?.cancel();
    super.dispose();
  }

  void _say(String message, {bool bad = false}) {
    if (!mounted) return;
    setState(() {
      _outcome = message;
      _outcomeIsBad = bad;
    });
  }

  Future<void> _pickFile() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Choose a firmware file',
    );
    if (picked == null) return;

    try {
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _image = FirmwareImage(name: picked.name, bytes: bytes);
        _outcome = null;
      });
    } on Exception catch (error) {
      _say("Couldn't read that file: $error", bad: true);
    }
  }

  Future<void> _probe() async {
    setState(() => _busy = true);
    try {
      final supported = await ref
          .read(ringRepositoryProvider)
          .probeFirmwareSupport();
      _say(
        supported
            ? 'Your ring responds to updates. Nothing was written to it.'
            : 'The ring did not answer. It may not accept firmware from '
                  'this app.',
        bad: !supported,
      );
    } on RingException catch (error) {
      _say(error.message, bad: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _install(RingStatus status) async {
    final image = _image;
    if (image == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _ConfirmDialog(
        image: image,
        status: status,
        battery: ref.read(batteryReportProvider).value ?? const BatteryReport(),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _outcome = null;
    });
    try {
      await ref.read(ringRepositoryProvider).installFirmware(image.bytes);
      Haptics.success();
      _say(
        'Firmware written. The ring is restarting and will reconnect on '
        'its own.',
      );
    } on RingException catch (error) {
      Haptics.warn();
      _say(error.message, bad: true);
    } on Exception catch (error) {
      Haptics.warn();
      _say('The update failed: $error', bad: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    if (!const bool.fromEnvironment('ENABLE_EXPERIMENTAL_OTA')) {
      return DetailScreen(
        title: 'Firmware',
        children: [
          SettingGroup(
            title: 'Your ring',
            children: [
              SettingRow(
                title: 'Installed firmware',
                value: status.firmwareRevision ?? 'Connect to read',
              ),
              SettingRow(
                title: 'Hardware',
                value: status.hardwareRevision ?? 'Connect to read',
              ),
            ],
          ),
          const Gap.section(),
          const Text(
            'Firmware updates are done in the manufacturer’s app, not here.',
          ),
        ],
      );
    }
    final image = _image;
    final verdict = image?.verdictFor(status.hardwareRevision);
    final running = _progress.isRunning;

    return DetailScreen(
      title: 'Firmware',
      children: [
        SettingGroup(
          title: 'On the ring',
          footer:
              'Your hardware version tells you which firmware files fit this ring.',
          children: [
            SettingRow(
              title: 'Installed',
              value: status.firmwareRevision ?? 'Unknown',
            ),
            SettingRow(
              title: 'Hardware',
              value: status.hardwareRevision ?? 'Unknown',
            ),
          ],
        ),
        const Gap.section(),
        Notice(
          accent: colors.alert,
          icon: Icons.warning_amber_rounded,
          emphasis: true,
          message:
              'The ring can’t tell whether a file is meant for it. Installing the wrong one will permanently break it.',
        ),
        const Gap(16),
        Text(
          'RingBuddy can’t check for new versions. It only installs a file you already have.',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.inkFaint),
        ),
        const Gap.section(),
        const SectionHeader(
          'Check first',
          subtitle:
              'Checks whether the ring responds to updates. Nothing is written.',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonal(
            onPressed: status.isConnected && !_busy && !running ? _probe : null,
            child: const Text('Check the ring accepts updates'),
          ),
        ),
        const Gap.section(),
        const SectionHeader('Install a file'),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: _busy || running ? null : _pickFile,
            child: Text(image == null ? 'Choose a file…' : 'Choose another'),
          ),
        ),
        if (image != null) ...[
          const Gap(16),
          _FileSummary(image: image, verdict: verdict!),
        ],
        const Gap(16),
        if (running) ...[
          LinearProgressIndicator(
            value: _progress.phase == OtaPhase.sending
                ? _progress.fraction
                : null,
            minHeight: 3,
            backgroundColor: colors.line,
            color: colors.deep,
          ),
          const Gap(12),
          Text(
            _progress.label,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.inkMuted),
          ),
          const Gap(4),
          Text(
            'Keep the ring still and close to this device. Do not close '
            'the app.',
            style: theme.textTheme.bodySmall?.copyWith(color: colors.inkFaint),
          ),
        ] else
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed:
                  image != null &&
                      !verdict!.isRefusal &&
                      status.isConnected &&
                      !_busy
                  ? () => _install(status)
                  : null,
              child: const Text('Install on the ring'),
            ),
          ),
        if (!status.isConnected) ...[
          const Gap(12),
          Text(
            'Connect your ring before installing firmware.',
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (_outcome != null) ...[
          const Gap(20),
          Notice(
            accent: _outcomeIsBad ? colors.alert : colors.deep,
            message: _outcome!,
          ),
        ],
      ],
    );
  }
}

/// What the chosen file is, and whether it belongs to this ring.
class _FileSummary extends StatelessWidget {
  const _FileSummary({required this.image, required this.verdict});

  final FirmwareImage image;
  final FirmwareVerdict verdict;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final kilobytes = (image.length / 1024).toStringAsFixed(0);

    final (message, accent) = switch (verdict) {
      FirmwareVerdict.matches => (
        'Built for this ring, going by its name.',
        colors.deep,
      ),
      FirmwareVerdict.wrongModel => (
        'This file is for a different ring model. Installing it would permanently break your ring, so it won’t be sent.',
        colors.alert,
      ),
      FirmwareVerdict.unknownRing => (
        'We don’t know your ring’s hardware version, so we can’t check this file. Connect the ring, or be certain yourself.',
        colors.awake,
      ),
      FirmwareVerdict.unnamed => (
        'The filename doesn’t say which model it’s for. Only go on if you trust where it came from.',
        colors.awake,
      ),
      FirmwareVerdict.implausibleSize => (
        'At $kilobytes KB this is not a ring firmware image.',
        colors.alert,
      ),
      FirmwareVerdict.empty => ('That file is empty.', colors.alert),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(image.name, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 4),
        Text(
          '$kilobytes KB',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.inkFaint),
        ),
        const SizedBox(height: 12),
        Notice(accent: accent, message: message),
      ],
    );
  }
}

/// The last thing between a chosen file and a rewritten ring.
class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({
    required this.image,
    required this.status,
    required this.battery,
  });

  final FirmwareImage image;
  final RingStatus status;
  final BatteryReport battery;

  @override
  Widget build(BuildContext context) {
    // Still a sentence rather than a gate — an upload that runs out of power
    // part-way through is the other way to lose a ring, but this firmware's
    // level is not trustworthy enough to refuse on. It warns once the charge
    // has actually started moving, which is the only thing the gauge says
    // that is worth anything: a level reading 100 an hour before the ring
    // dies would have passed the old check.
    final lowPower = !status.charging && battery.trend == BatteryTrend.falling;

    return AlertDialog(
      title: const Text('Install this firmware?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This writes ${image.name} to your ring and restarts it. The wrong file will permanently break the ring.',
          ),
          const SizedBox(height: 12),
          Text(
            'Ring: ${status.deviceName ?? 'Colmi ring'} · '
            '${status.hardwareRevision ?? 'unknown hardware'}\n'
            'Installed now: ${status.firmwareRevision ?? 'unknown'}',
          ),
          if (lowPower) ...[
            const SizedBox(height: 12),
            Text(
              'Your ring is at ${battery.level}% and dropping. Charge it '
              'first. If it dies partway through, it can’t be recovered.',
              style: TextStyle(color: context.colors.alert),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Install'),
        ),
      ],
    );
  }
}
