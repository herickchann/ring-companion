import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/domain/models/samples.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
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
            'Records what your ring sends for up to 45 minutes. Device addresses and your profile are removed, but it’s still health data, so only share it with someone you trust.',
          ),
          const SizedBox(height: 16),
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
            const SizedBox(height: 12),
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
          const Gap.section(),
          const SectionHeader(
            'Latest sync outcomes',
            subtitle: 'What came through in the last sync.',
          ),
          FactList(
            rows: [
              for (final stage in SyncStage.values)
                (
                  stage.stream.label,
                  status?.sync.statusOf(stage).name ?? 'Not observed',
                ),
            ],
          ),
          const Gap.section(),
          const SectionHeader(
            'Decoded observations',
            subtitle: 'Readings from the past 7 days.',
          ),
          DataStatus(
            value: evidenceState,
            label: 'observations',
            onRetry: () => ref.invalidate(diagnosticEvidenceProvider),
          ),
          FactList(
            rows: [
              for (final stream in MetricStream.values)
                (
                  stream.label,
                  '${evidence.where((e) => e.stream == stream.name).length}',
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Coverage assumes a reading every 30 minutes for heart rate and temperature, and every hour for HRV. Your ring’s real timing isn’t confirmed.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const Gap.section(),
          const SectionHeader('Validation diary'),
          const Text(
            'To compare with QRing, connect one app at a time and note your sleep, naps, charging and workouts for at least three nights.\n\nA match means the data is read correctly, not that the sensor is accurate.',
          ),
        ],
      ),
    );
  }
}
