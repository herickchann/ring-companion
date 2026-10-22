import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/data/colmi/debug_trace.dart';
import 'package:ring_companion/data/colmi/colmi_sync_engine.dart';
import 'package:share_plus/share_plus.dart';

final diagnosticEvidenceProvider = FutureProvider((ref) async {
  ref.watch(dataVersionProvider);
  final now = DateTime.now();
  return ref
      .watch(appDatabaseProvider)
      .evidenceBetween(now.subtract(const Duration(days: 7)), now);
});

class DiagnosticsScreen extends ConsumerWidget {
  const DiagnosticsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(ringStatusProvider).value;
    final evidenceState = ref.watch(diagnosticEvidenceProvider);
    final evidence = evidenceState.value ?? [];
    return StreamBuilder<void>(
      stream: DebugTrace.changed.stream,
      builder: (context, _) => DetailScreen(
        title: 'Ring diagnostics',
        children: [
          Text(
            'Hardware: ${status?.hardwareRevision ?? 'Unknown'}\nFirmware: ${status?.firmwareRevision ?? 'Unknown'}',
          ),
          const SizedBox(height: 16),
          const Text(
            'A capture records health packets and timestamps locally for up to 15 minutes or 1 MB. Device addresses and outgoing profile details are removed. Only share with someone you trust.',
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () async {
              if (DebugTrace.enabled) {
                await DebugTrace.close();
                return;
              }
              try {
                await DebugTrace.start(
                  metadata: {
                    'hardware': status?.hardwareRevision,
                    'firmware': status?.firmwareRevision,
                    'os': Platform.operatingSystem,
                    'utcOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
                    'hrInterval': status?.sensors.heartRateIntervalMinutes,
                    'temperatureEnabled': status?.sensors.temperatureEnabled,
                    'hrvEnabled': status?.sensors.hrvEnabled,
                    'spO2Enabled': status?.sensors.spO2Enabled,
                    'stressEnabled': status?.sensors.stressEnabled,
                  },
                );
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not start capture.')),
                  );
                }
              }
            },
            child: Text(
              DebugTrace.enabled ? 'Stop recording' : 'Start recording',
            ),
          ),
          if (DebugTrace.path != null) ...[
            OutlinedButton(
              onPressed: () async {
                final box = context.findRenderObject() as RenderBox?;
                final origin = box == null
                    ? null
                    : box.localToGlobal(Offset.zero) & box.size;
                await DebugTrace.close();
                await SharePlus.instance.share(
                  ShareParams(
                    files: [XFile(DebugTrace.path!)],
                    sharePositionOrigin: origin,
                  ),
                );
              },
              child: const Text('Share capture'),
            ),
            TextButton(
              onPressed: DebugTrace.deleteCapture,
              child: const Text('Delete capture'),
            ),
          ],
          const Divider(height: 32),
          const Text('Latest sync outcomes — not sensor accuracy validation'),
          for (final stage in SyncStage.values)
            ListTile(
              title: Text(stage.stream.label),
              subtitle: Text(
                status?.sync.statusOf(stage).name ?? 'Not observed',
              ),
            ),
          const Divider(),
          const Text('Decoded observations in the past 7 days'),
          DataStatus(
            value: evidenceState,
            label: 'observations',
            onRetry: () => ref.invalidate(diagnosticEvidenceProvider),
          ),
          for (final stream in MetricStream.values)
            ListTile(
              title: Text(stream.label),
              subtitle: Text(
                '${evidence.where((e) => e.stream == stream.name).length} timestamped observations. Transfer completion does not prove wear or sensor accuracy.',
              ),
            ),
          const Text(
            'Eligibility currently assumes 30-minute HR, 60-minute Ring HRV and 30-minute temperature cadence. These are conservative defaults pending exact-firmware capture. Publication delay and unsupported streams remain explicit unknowns.',
          ),
          const Divider(),
          const Text(
            'Validation diary\n\nCompare QRing sequentially, with only one app connected. Record bed/wake times, naps, fit, charging and workouts for at least three nights. A matching QRing value verifies decoding, not physiological accuracy.\n\nCadence, temperature publication delay, energy units, retention and raw PPG support remain unverified until captures establish them. No unsupported commands are probed automatically.',
          ),
        ],
      ),
    );
  }
}
