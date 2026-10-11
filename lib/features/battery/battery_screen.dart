import 'package:colmi_portal/core/format/formatters.dart';
import 'package:colmi_portal/core/providers/app_providers.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/core/widgets/app_screen.dart';
import 'package:colmi_portal/core/widgets/battery_timeline.dart';
import 'package:colmi_portal/core/widgets/detail_screen.dart';
import 'package:colmi_portal/core/widgets/fact_row.dart';
import 'package:colmi_portal/core/widgets/hero_figure.dart';
import 'package:colmi_portal/core/widgets/more_details.dart';
import 'package:colmi_portal/core/widgets/section.dart';
import 'package:colmi_portal/data/colmi/colmi_ble_client.dart';
import 'package:colmi_portal/domain/models/battery_report.dart';
import 'package:colmi_portal/domain/models/ring_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the ring has said about its charge, and how much of the time anyone
/// was listening.
///
/// The ring's own figure has only ever been seen at 100, and the readings
/// behind it are few and far apart: the charge can be asked for only while the
/// app is connected. So this page leads with the record itself — each reading
/// where it falls on the calendar, the stretches with none shaded — rather than
/// with a verdict the record cannot support, and carries the tools to check
/// the ring's answer against the vendor app.
class BatteryScreen extends ConsumerWidget {
  const BatteryScreen({super.key});

  /// A silence this long is worth a paragraph of its own.
  static const _notableSilence = Duration(days: 2);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final report =
        ref.watch(batteryReportProvider).value ?? const BatteryReport();
    final history = ref.watch(batteryHistoryProvider).value ?? const [];
    final coverage = BatteryCoverage.of(history);
    final fraction = report.runFraction();
    final decoded = _decode(status.batteryReply);

    return DetailScreen(
      title: 'Battery',
      children: [
        DetailHeadline(
          eyebrow: 'Ring battery',
          color: colors.vitals,
          figure: HeroFigure.value(
            report.level?.toString(),
            unit: '%',
            size: HeroFigure.pageSize,
          ),
          sentence: _sentence(report, coverage),
        ),
        const Gap(28),
        BatteryTimeline(
          readings: history,
          color: colors.vitals,
          chargeColor: colors.deep,
          semanticLabel:
              '${coverage.readings} battery readings on '
              '${coverage.daysSeen} days.',
        ),
        const Gap(10),
        Text(
          'Each dot is a reading. Hollow ones were taken on the charger, and '
          'shaded stretches are days with no reading at all.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const Gap(22),
        FactRow(
          facts: [
            Fact(
              label: 'Readings',
              value: coverage.readings == 0 ? null : '${coverage.readings}',
            ),
            Fact(
              label: 'Days seen',
              value: coverage.daysSeen == 0 ? null : '${coverage.daysSeen}',
              unit: 'of ${coverage.spanDays}',
            ),
            _lastCharged(report),
          ],
        ),
        if (coverage.longestSilence >= _notableSilence) ...[
          const Gap(22),
          Notice(
            accent: colors.awake,
            message:
                'No reading for ${Format.span(coverage.longestSilence)} '
                '(${Format.dayMonth(coverage.silenceFrom!)} – '
                '${Format.dayMonth(coverage.silenceTo!)}). The charge can '
                'only be read while the app is connected to the ring, so '
                'nothing is known about that stretch — including whether the '
                'ring ran flat in it.',
          ),
        ],
        const Gap.section(),
        SectionHeader(
          'Since the last charge',
          subtitle:
              'The ring\'s figure does not say how much is left, so '
              'this counts time instead.',
        ),
        FactList(
          rows: [
            (
              'Last seen charging',
              report.lastChargeAt == null
                  ? 'Not yet'
                  : Format.relative(report.lastChargeAt),
            ),
            (
              'Longest run between charges',
              report.longestRun == null
                  ? 'Still learning'
                  : '${Format.span(report.longestRun!)} '
                        '(${report.runsWatched} watched)',
            ),
            (
              'Through that run',
              fraction == null ? '—' : Format.percent(fraction),
            ),
          ],
        ),
        const Gap(10),
        Text(
          'A run counts once the app has watched the ring from one charge to '
          'the next without losing it for more than two days. The longest is '
          'kept, because a charge topped up early would otherwise shorten '
          'what the ring is known to last.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const Gap.section(),
        SectionHeader(
          'Check it against the vendor app',
          subtitle:
              'Open the vendor app, tap below, and compare its figure '
              'with the one here. If they differ, there is another way to '
              'read the charge that this app is not using.',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonal(
            onPressed: status.isConnected ? () => _read(context, ref) : null,
            child: const Text('Read the ring now'),
          ),
        ),
        if (!status.isConnected) ...[
          const Gap(12),
          Text(
            'Your ring is not connected.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: colors.inkFaint),
          ),
        ],
        const Gap(14),
        FactList(
          rows: [
            ('Last reply', status.batteryReply ?? 'None yet'),
            (
              'Reads as',
              decoded == null
                  ? '—'
                  : 'level ${decoded.level} · charging ${decoded.charging}',
            ),
            ('Taken', Format.relative(status.batteryReadAt)),
          ],
        ),
        const Gap(8),
        MoreDetails(
          summary: 'What the ring offers over Bluetooth',
          children: [
            Text(
              'A ring that carried the standard battery service would give a '
              'second opinion on the vendor command. This one is checked '
              'each time it connects.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Gap(12),
            if (status.gattServices.isEmpty)
              Text(
                'Not connected since the app started, so nothing to list yet.',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              FactList(
                rows: [
                  (
                    'Standard battery service',
                    status.gattServices.contains(_batteryService)
                        ? 'Offered'
                        : 'Not offered',
                  ),
                  for (final uuid in status.gattServices)
                    (_serviceName(uuid), _shorten(uuid)),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Fact _lastCharged(BatteryReport report) {
    if (report.trend == BatteryTrend.charging) {
      return const Fact(label: 'Last charged', value: 'Now');
    }
    final charged = report.lastChargeAt;
    return Fact(
      label: 'Last charged',
      value: charged == null ? null : Format.elapsed(charged),
      unit: 'ago',
    );
  }

  /// One or two sentences on what the record supports, and no more.
  String _sentence(BatteryReport report, BatteryCoverage coverage) {
    final level = report.level;
    final since = report.steadySince;
    // "Since the 23rd" says a fortnight; only the days actually seen say how
    // much of it was watched.
    final sparse = coverage.daysSeen < coverage.spanDays
        ? ' They were taken on ${coverage.daysSeen} of ${coverage.spanDays} '
              'days, so the days between are unknown.'
        : '';

    return switch (report.trend) {
      BatteryTrend.unknown =>
        'The ring has not reported its charge yet. The '
            'app asks as soon as it is connected.',
      BatteryTrend.charging => 'On the charger.',
      BatteryTrend.falling =>
        'The ring is reporting less than it was. Charge '
            'it soon.',
      BatteryTrend.holding when report.steadyReadings > 1 && since != null =>
        'The ring says $level%, and has said so in all '
            '${report.steadyReadings} readings since '
            '${Format.dayMonth(since)}.$sparse',
      BatteryTrend.holding =>
        'The ring says $level%. That is the only '
            'reading so far.',
    };
  }

  Future<void> _read(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(ringRepositoryProvider).requestBattery();
    } on RingException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  /// The two figures in a `03 <level> <charging> …` reply, or null for
  /// anything that is not one.
  static ({int level, int charging})? _decode(String? reply) {
    final bytes = reply?.split(' ');
    if (bytes == null || bytes.length < 3) return null;
    final level = int.tryParse(bytes[1], radix: 16);
    final charging = int.tryParse(bytes[2], radix: 16);
    if (level == null || charging == null) return null;
    return (level: level, charging: charging);
  }

  static const _batteryService = '180f';

  static String _serviceName(String uuid) => switch (uuid.toLowerCase()) {
    '1800' => 'Generic Access',
    '1801' => 'Generic Attribute',
    '180a' => 'Device Information',
    '1812' => 'Human Interface Device',
    '6e40fff0-b5a3-f393-e0a9-e50e24dcca9e' => 'Ring commands',
    'de5bf728-d711-4e47-af26-65e3012a5dc7' => 'Ring big data',
    _ => 'Other',
  };

  /// The long vendor UUIDs are identifiable from their first group.
  static String _shorten(String uuid) =>
      uuid.length > 8 ? '${uuid.substring(0, 8)}…' : uuid;
}
