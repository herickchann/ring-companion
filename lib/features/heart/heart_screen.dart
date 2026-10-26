import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/widgets/day_history_screen.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/core/widgets/more_details.dart';
import 'package:ring_companion/core/widgets/series_chart.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/services/day_brief.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The heart: last night's resting rate, the day's trace, and the other
/// readings that come off the same sensor.
///
/// These were spread across four places — a tile on Today, the overnight
/// vitals at the bottom of Sleep, the stress curve on Activity and a live
/// screen reachable from Settings. They are one subject, so they are one page,
/// and the live measurement is the button on it.
const _signalTitles = {
  'hrv': 'Ring HRV',
  'oxygen': 'Oxygen ranges',
  'temperature': 'Skin temperature',
  'stress': 'Ring stress',
};

class HeartScreen extends StatelessWidget {
  const HeartScreen({super.key, required this.date, this.signal});
  final DateTime date;
  final String? signal;

  @override
  Widget build(BuildContext context) => DayHistoryScreen(
    title: _signalTitles[signal] ?? 'Heart rate',
    initialDate: date,
    dayBuilder: (context, date, _) => _HeartDay(date: date, signal: signal),
  );
}

class _HeartDay extends ConsumerWidget {
  const _HeartDay({required this.date, this.signal});
  final DateTime date;
  final String? signal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final metricsState = ref.watch(dailyMetricsProvider(date));
    final metrics = metricsState.value;
    final baselines = ref.watch(baselinesProvider(date)).value ?? const {};
    final scores = ref.watch(scoresProvider(date)).value ?? const [];
    final readiness = scores
        .where((s) => s.kind == ScoreKind.readiness)
        .firstOrNull;
    final isToday = date == startOfDay(DateTime.now());
    final resting = metrics?.restingHeartRate?.round();

    final selectedSignal = _signalTitles.containsKey(signal) ? signal : null;
    if (selectedSignal != null) {
      return DayHistoryContent(
        date: date,
        children: [
          DataStatus(
            value: metricsState,
            label: _signalTitles[selectedSignal]!.toLowerCase(),
            onRetry: () => ref.invalidate(dailyMetricsProvider(date)),
          ),
          if (metrics != null)
            _BodySignals(metrics: metrics, only: selectedSignal),
        ],
      );
    }

    return DayHistoryContent(
      date: date,
      children: [
        DataStatus(
          value: metricsState,
          onRetry: () => ref.invalidate(dailyMetricsProvider(date)),
          label: 'heart readings',
        ),
        if (metricsState.hasValue) ...[
          DetailHeadline(
            eyebrow: 'Overnight resting heart rate',
            color: colors.alert,
            figure: HeroFigure.value(
              resting?.toString(),
              unit: 'bpm',
              size: HeroFigure.pageSize,
            ),
            sentence: DayBrief.heartSentence(
              resting,
              baseline: baselines[BaselineMetric.restingHeartRate],
              nightSamples: metrics?.nightHeartRateSamples ?? 0,
              unavailableReason: metrics?.restingHeartRateUnavailableReason,
            ),
          ),
          if (metrics?.nightHeartRateSummary != null) ...[
            const Gap(12),
            Text(
              metrics!.nightHeartRateSummary!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const Gap(28),
          SeriesChart(
            points: [
              for (final sample in metrics?.heartRateSamples ?? const [])
                SeriesPoint(
                  time: sample.timestamp,
                  value: sample.bpm.toDouble(),
                ),
            ],
            color: colors.alert,
            unit: ' bpm',
            height: 140,
            referenceLine: metrics?.restingHeartRate,
            referenceLabel: metrics?.restingHeartRate == null
                ? null
                : 'Dashed line is your resting rate',
          ),
          const Gap(22),
          FactRow(
            facts: [
              _currentReading(status, metrics, isToday: isToday),
              Fact(
                label: 'Ring HRV',
                value: metrics?.averageHrv?.round().toString(),
                unit: 'units',
              ),
              Fact(
                label: 'Oxygen midpoint',
                value: metrics?.averageSpO2?.round().toString(),
                unit: '%',
              ),
            ],
          ),
          if (isToday && status.isPaired) ...[
            const Gap(20),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.alert,
                foregroundColor: colors.ground,
              ),
              onPressed: () => context.push(AppRoutes.vitals),
              child: const Text('Take a reading'),
            ),
          ],
          const Gap(8),
          MoreDetails(
            summary: 'Readiness, HRV, blood oxygen, temperature and stress',
            children: [
              ScoreRow(
                kind: ScoreKind.readiness,
                score: readiness,
                color: colors.readiness,
                onTap: () =>
                    context.push(AppRoutes.score(ScoreKind.readiness, date)),
              ),
              if (metrics != null) _BodySignals(metrics: metrics),
            ],
          ),
        ],
      ],
    );
  }

  /// Today, the most recent reading: the live one while a session runs, and
  /// otherwise the last the ring logged. On any other day, the day's average,
  /// since "latest" says nothing about a day that is over.
  Fact _currentReading(
    RingStatus status,
    DailyMetrics? metrics, {
    required bool isToday,
  }) {
    if (!isToday) {
      return Fact(
        label: 'Average',
        value: metrics?.averageHeartRate?.round().toString(),
        unit: 'bpm',
      );
    }
    final live = status.liveHeartRateActive ? status.live?.heartRate : null;
    if (live != null) return Fact(label: 'Now', value: '$live', unit: 'bpm');

    // Stored oldest first.
    final latest = metrics?.heartRateSamples.lastOrNull;
    if (latest == null) return const Fact(label: 'Latest', value: null);
    return Fact(
      label: 'At ${Format.time(latest.timestamp)}',
      value: '${latest.bpm}',
      unit: 'bpm',
    );
  }
}

/// The other readings from the heart sensor, each drawn out.
///
/// HRV, blood oxygen and temperature are overnight readings; stress runs
/// through the whole day.
class _BodySignals extends StatelessWidget {
  const _BodySignals({required this.metrics, this.only});

  final DailyMetrics metrics;
  final String? only;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    final hrv = [
      for (final sample in metrics.hrvSamples)
        SeriesPoint(
          time: sample.timestamp,
          value: sample.milliseconds.toDouble(),
        ),
    ];

    final spO2 = [
      for (final sample in metrics.spO2Samples)
        SeriesPoint(
          time: sample.timestamp,
          value: sample.average,
          low: sample.min.toDouble(),
          high: sample.max.toDouble(),
        ),
    ];

    final temperature = [
      for (final sample in metrics.temperatureSamples)
        SeriesPoint(time: sample.timestamp, value: sample.celsius),
    ];

    final stress = [
      for (final sample in metrics.stressSamples)
        SeriesPoint(time: sample.timestamp, value: sample.value.toDouble()),
    ];

    final selectedPoints = switch (only) {
      'hrv' => hrv,
      'oxygen' => spO2,
      'temperature' => temperature,
      'stress' => stress,
      _ => null,
    };
    if (selectedPoints != null && selectedPoints.isEmpty) {
      return const EmptyState(
        icon: Icons.monitor_heart_outlined,
        title: 'No readings for this day',
        message:
            'Choose another day or sync your ring to check for stored readings.',
      );
    }
    if ([hrv, spO2, temperature, stress].every((series) => series.isEmpty)) {
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Text(
          'No HRV, blood oxygen, temperature or stress readings on this day.',
          style: theme.textTheme.bodySmall,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (only != null) ...[
          HeroFigure.value(
            switch (only) {
              'hrv' => metrics.averageHrv?.round().toString(),
              'oxygen' =>
                '${metrics.spO2Samples.map((s) => s.min).reduce((a, b) => a < b ? a : b)}–'
                    '${metrics.spO2Samples.map((s) => s.max).reduce((a, b) => a > b ? a : b)}',
              'temperature' => metrics.skinTemperature?.toStringAsFixed(1),
              'stress' => metrics.averageStress?.round().toString(),
              _ => null,
            },
            unit: switch (only) {
              'oxygen' => '%',
              'temperature' => '°C',
              _ => 'units',
            },
            size: HeroFigure.pageSize,
          ),
          const Gap(12),
          Text(switch (only) {
            'oxygen' =>
              'The range across hourly records, not a continuous oxygen measurement.',
            'temperature' =>
              'Overnight skin temperature. Compare changes with your own usual range.',
            _ =>
              'An index reported by your ring. Compare it with your own usual range.',
          }, style: theme.textTheme.bodyMedium),
        ],
        if ((only == null || only == 'hrv') && hrv.isNotEmpty) ...[
          const Gap(28),
          _ChartBlock(
            title: 'Ring HRV · vendor units',
            color: colors.readiness,
            child: SeriesChart(
              points: hrv,
              color: colors.readiness,
              unit: ' units',
            ),
          ),
        ],
        if ((only == null || only == 'oxygen') && spO2.isNotEmpty) ...[
          const Gap(28),
          _ChartBlock(
            title: 'Hourly oxygen ranges',
            color: colors.light,
            child: SeriesChart(
              points: spO2,
              color: colors.light,
              unit: '%',
              referenceLine: 90,
              referenceLabel:
                  'Band shows the hourly range. '
                  'Dashed line marks 90%.',
            ),
          ),
          const Gap(10),
          FactList(
            rows: [
              if (metrics.lowestSpO2 != null)
                ('Lowest', '${metrics.lowestSpO2}%'),
              // Counted, not judged. The number of hours whose floor fell
              // under 90% is a direct read of stored data; what it means is a
              // question for a clinician, and the app does not pretend
              // otherwise.
              (
                'Ranges with a minimum below 90%',
                '${metrics.spO2Samples.where((s) => s.min < 90).length}',
              ),
            ],
          ),
        ],
        if ((only == null || only == 'temperature') &&
            temperature.isNotEmpty) ...[
          const Gap(28),
          _ChartBlock(
            title: 'Overnight skin temperature',
            color: colors.awake,
            child: SeriesChart(
              points: temperature,
              color: colors.awake,
              unit: ' °C',
              decimals: 1,
              referenceLabel:
                  'Only the shape matters — finger temperature '
                  'is meaningful as a change, not a value.',
            ),
          ),
        ],
        // The ring logs stress every 30 minutes. The shape is the answer to
        // the only question worth asking of it: which part of the day cost
        // you.
        if ((only == null || only == 'stress') && stress.isNotEmpty) ...[
          const Gap(28),
          _ChartBlock(
            title: 'Ring-reported stress',
            color: colors.sleep,
            child: SeriesChart(
              points: stress,
              color: colors.sleep,
              // The ring reports stress on its own 0-100 index, no unit.
              unit: '',
              height: 120,
              referenceLabel:
                  'Average '
                  '${(metrics.averageStress ?? _mean(stress)).round()}',
            ),
          ),
        ],
      ],
    );
  }

  static double _mean(List<SeriesPoint> points) =>
      points.fold<double>(0, (sum, point) => sum + point.value) / points.length;
}

/// A chart under a marked label, with no box around either.
class _ChartBlock extends StatelessWidget {
  const _ChartBlock({
    required this.title,
    required this.color,
    required this.child,
  });

  final String title;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        child,
      ],
    );
  }
}
