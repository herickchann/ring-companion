import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/battery_timeline.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/core/widgets/more_details.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/domain/models/battery_report.dart';
import 'package:ring_companion/domain/models/ring_status.dart';

class BatteryScreen extends ConsumerWidget {
  const BatteryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final report =
        ref.watch(batteryReportProvider).value ?? const BatteryReport();
    final history = ref.watch(batteryHistoryProvider).value ?? const [];
    final colors = context.colors;
    final stale = !status.isConnected || report.isStale();
    final caption = report.level == null
        ? 'Connect your ring to read its battery.'
        : stale
        ? 'Last known level · read ${Format.relative(report.readAt)}. Reconnect to update.'
        : report.trend == BatteryTrend.charging
        ? 'Charging · read ${Format.relative(report.readAt)}'
        : report.needsAttention
        ? 'Battery is low. Charge before your next night of sleep.'
        : 'Reported by your ring · read ${Format.relative(report.readAt)}';
    return DetailScreen(
      title: 'Battery',
      children: [
        DetailHeadline(
          eyebrow: stale ? 'Last reported charge' : 'Ring battery',
          color: report.needsAttention ? colors.awake : colors.readiness,
          figure: HeroFigure.value(
            report.level?.toString(),
            unit: '%',
            size: HeroFigure.pageSize,
          ),
          sentence: caption,
        ),
        const Gap(24),
        FilledButton.tonalIcon(
          onPressed: status.isConnected && !status.sync.isRunning
              ? () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await ref.read(ringRepositoryProvider).requestBattery();
                  } catch (_) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Could not refresh battery. Check your connection and try again.',
                        ),
                      ),
                    );
                  }
                }
              : null,
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh battery'),
        ),
        const Gap.section(),
        const SectionHeader(
          'Charge history',
          subtitle:
              'Actual readings from your ring. Gaps mean no reading was received.',
        ),
        if (history.isEmpty)
          const EmptyState(
            icon: Icons.battery_unknown,
            title: 'Waiting for a battery reading',
            message:
                'The app checks after connecting, after a sync, and every five minutes while it can run.',
          )
        else
          BatteryTimeline(
            readings: history,
            color: colors.readiness,
            chargeColor: colors.awake,
            semanticLabel: '${history.length} recorded battery readings',
          ),
        const Gap(24),
        Notice(
          accent: colors.vitals,
          message:
              'Some R09 firmware reports the same percentage for long stretches. We show the ring’s reading without inventing a remaining-time estimate.',
        ),
        const Gap.section(),
        const SectionHeader('A reliable connection'),
        Text(
          'Your ring records supported measurements on its own. Open Ring Rhythm regularly to save that history before the ring’s limited storage rolls over. Force-closing the app can stop reconnection until you open it again.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const Gap(24),
        MoreDetails(
          summary: 'Device details',
          children: [
            Text(
              'Firmware: ${status.firmwareRevision ?? 'Read on connection'}\nHardware: ${status.hardwareRevision ?? 'Read on connection'}\nBattery reply: ${status.batteryReply ?? 'None this session'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}
