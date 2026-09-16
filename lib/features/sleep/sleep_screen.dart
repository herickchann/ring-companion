import 'package:colmi_portal/core/format/formatters.dart';
import 'package:colmi_portal/core/providers/app_providers.dart';
import 'package:colmi_portal/core/theme/app_colors.dart';
import 'package:colmi_portal/core/theme/app_theme.dart';
import 'package:colmi_portal/core/widgets/app_screen.dart';
import 'package:colmi_portal/core/widgets/contributor_list.dart';
import 'package:colmi_portal/core/widgets/day_strip.dart';
import 'package:colmi_portal/core/widgets/hypnogram.dart';
import 'package:colmi_portal/core/widgets/metric_tile.dart';
import 'package:colmi_portal/core/widgets/section.dart';
import 'package:colmi_portal/core/widgets/score_figure.dart';
import 'package:colmi_portal/core/widgets/series_chart.dart';
import 'package:colmi_portal/data/local/app_database.dart';
import 'package:colmi_portal/domain/models/daily_metrics.dart';
import 'package:colmi_portal/domain/models/scores.dart';
import 'package:colmi_portal/domain/models/sleep.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SleepScreen extends ConsumerStatefulWidget {
  const SleepScreen({super.key});

  @override
  ConsumerState<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends ConsumerState<SleepScreen> {
  late DateTime _night = startOfDay(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final metrics = ref.watch(dailyMetricsProvider(_night)).value;
    final session = metrics?.sleep;
    final scores = ref.watch(scoresProvider(_night)).value ?? [];
    final score = scores.where((s) => s.kind == ScoreKind.sleep).firstOrNull;
    final isToday = _night == startOfDay(DateTime.now());

    return AppScreen(
      title: 'Sleep',
      slivers: [
        ScreenContent(
          children: [
            // The chevron pair this replaced could only step one night at a
            // time and gave no sense of where in the record you were. A strip
            // shows the month around the night you are reading and reaches
            // any of it in one tap.
            FullBleed(
              child: DayStrip(
                selected: _night,
                accent: colors.sleep,
                onSelected: (date) => setState(() => _night = date),
              ),
            ),
            const Gap(22),
            Text(
              isToday ? 'Last night' : Format.longDate(_night),
              style: theme.textTheme.bodySmall,
            ),
            const Gap(24),

            if (session == null)
              const EmptyState(
                icon: Icons.bedtime_outlined,
                title: 'No sleep recorded for this night',
                message: 'The ring stages sleep on-device. Wear it '
                    'overnight, then sync to pull the night across.',
              )
            else ...[
              _Headline(session: session, score: score),
              const Gap(26),
              _KeyStats(session: session),

              const Gap.section(),
              const SectionHeader('Through the night'),
              Hypnogram(session: session),

              const Gap.section(),
              const SectionHeader('Stages'),
              _StageBreakdown(session: session),

              const Gap.section(),
              const SectionHeader('Overnight vitals'),
              _OvernightVitals(metrics: metrics!),

              if (score != null && score.contributors.isNotEmpty) ...[
                const Gap.section(),
                const SectionHeader('What made this score'),
                ContributorList(
                  contributors: score.contributors,
                  color: colors.sleep,
                ),
              ],
            ],

            _Naps(night: _night),

            const Gap.section(),
            const SectionHeader(
              'Bedtime regularity',
              subtitle: 'Each bar spans 18:00 to noon the next day.',
            ),
            const _BedtimeRegularity(),
          ],
        ),
      ],
    );
  }
}

/// The night's one figure, with its score set beside it across a rule.
class _Headline extends StatelessWidget {
  const _Headline({required this.session, required this.score});

  final SleepSession session;
  final DailyScore? score;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    final duration = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('ASLEEP', style: theme.textTheme.labelSmall),
        const SizedBox(height: 12),
        Text(
          Format.duration(session.asleepMinutes),
          style: AppTheme.numeral(theme.textTheme.displaySmall),
        ),
        const SizedBox(height: 14),
        Text(
          'of ${Format.duration(session.inBedMinutes)} in bed',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );

    if (score == null || !score!.isReady) return duration;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 3, child: duration),
          VerticalDivider(width: 33, thickness: 1, color: colors.line),
          Expanded(
            flex: 2,
            child: ScoreFigure(
              score: score!,
              color: colors.sleep,
              compact: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyStats extends StatelessWidget {
  const _KeyStats({required this.session});

  final SleepSession session;

  @override
  Widget build(BuildContext context) {
    return StatGrid(
      children: [
        MetricTile(
          label: 'Efficiency',
          value: Format.percent(session.efficiency),
          detail: 'Asleep as a share of time in bed',
        ),
        MetricTile(
          label: 'Fell asleep in',
          value: '${session.latencyMinutes}',
          unit: 'min',
          detail: 'From lights out',
        ),
        MetricTile(
          label: 'Wake-ups',
          value: '${session.wakeEpisodes}',
          detail: 'Episodes staged as awake',
        ),
        MetricTile(
          label: 'In bed',
          value: Format.duration(session.inBedMinutes),
          detail: '${Format.time(session.start)} – '
              '${Format.time(session.end)}',
        ),
      ],
    );
  }
}

class _StageBreakdown extends ConsumerWidget {
  const _StageBreakdown({required this.session});

  final SleepSession session;

  static const _order = [
    SleepStage.deep,
    SleepStage.rem,
    SleepStage.light,
    SleepStage.awake,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final baselines = ref.watch(baselinesProvider(session.night)).value ?? {};

    Color colorFor(SleepStage stage) => switch (stage) {
          SleepStage.deep => colors.deep,
          SleepStage.light => colors.light,
          SleepStage.rem => colors.rem,
          SleepStage.awake => colors.awake,
        };

    String? baselineNote(SleepStage stage) {
      final key = switch (stage) {
        SleepStage.rem => BaselineMetric.remShare,
        SleepStage.deep => BaselineMetric.deepShare,
        _ => null,
      };
      if (key == null) return null;
      final baseline = baselines[key];
      if (baseline == null || !baseline.isUsable) return null;
      final share = session.stageShare(stage) * 100;
      final delta = share - baseline.mean;
      return '${Format.signed(delta, unit: '%')} vs your usual '
          '${baseline.mean.round()}%';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The proportional bar carries no labels of its own, so it is the one
        // mark on this page that can safely run to the screen edge.
        EdgeToEdge(
          height: 12,
          child: StageBar(
            segments: [
              for (final stage in _order)
                (color: colorFor(stage), minutes: session.minutesIn(stage)),
            ],
          ),
        ),
        const SizedBox(height: 22),
        for (var i = 0; i < _order.length; i++) ...[
          if (i > 0) const Rule(indent: 22),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: colorFor(_order[i]),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _order[i].label,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (baselineNote(_order[i]) != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          baselineNote(_order[i])!,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(fontSize: 11.5),
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  Format.duration(session.minutesIn(_order[i])),
                  style: AppTheme.numeral(theme.textTheme.bodyLarge)
                      ?.copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 40,
                  child: Text(
                    Format.percent(session.stageShare(_order[i])),
                    textAlign: TextAlign.right,
                    style: AppTheme.numeral(theme.textTheme.bodySmall),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _OvernightVitals extends StatelessWidget {
  const _OvernightVitals({required this.metrics});

  final DailyMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final heartRate = metrics.heartRateSamples
        .where(
          (sample) =>
              metrics.sleep == null ||
              (!sample.timestamp.isBefore(metrics.sleep!.start) &&
                  sample.timestamp.isBefore(metrics.sleep!.end)),
        )
        .map(
          (sample) => SeriesPoint(
            time: sample.timestamp,
            value: sample.bpm.toDouble(),
          ),
        )
        .toList();

    final hrv = metrics.hrvSamples
        .map(
          (sample) => SeriesPoint(
            time: sample.timestamp,
            value: sample.milliseconds.toDouble(),
          ),
        )
        .toList();

    final spO2 = metrics.spO2Samples
        .map(
          (sample) => SeriesPoint(
            time: sample.timestamp,
            value: sample.average,
            low: sample.min.toDouble(),
            high: sample.max.toDouble(),
          ),
        )
        .toList();

    final temperature = metrics.temperatureSamples
        .map(
          (sample) => SeriesPoint(
            time: sample.timestamp,
            value: sample.celsius,
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatGrid(
          children: [
            MetricTile(
              label: 'Resting HR',
              value: metrics.restingHeartRate?.round().toString(),
              unit: 'bpm',
              accent: colors.alert,
              detail: 'Tenth percentile overnight',
            ),
            MetricTile(
              label: 'HRV',
              value: metrics.averageHrv?.round().toString(),
              unit: 'ms',
              accent: colors.readiness,
              detail: 'Average through the night',
            ),
            if (metrics.spO2Samples.isNotEmpty) ...[
              MetricTile(
                label: 'Lowest SpO₂',
                value: metrics.lowestSpO2?.toString(),
                unit: '%',
                accent: colors.light,
                detail: 'Floor of the overnight range',
              ),
              MetricTile(
                // Counted, not judged. The number of hours whose floor fell
                // under 90% is a direct read of stored data; what it means
                // is a question for a clinician, and the app does not
                // pretend otherwise.
                label: 'Dips below 90%',
                value: metrics.spO2Samples
                    .where((sample) => sample.min < 90)
                    .length
                    .toString(),
                unit: 'hrs',
                accent: colors.awake,
                detail: 'Hours the range dropped under 90%',
              ),
            ],
          ],
        ),
        if (heartRate.length >= 2) ...[
          const Gap(30),
          _ChartBlock(
            title: 'Heart rate',
            color: colors.alert,
            child: SeriesChart(
              points: heartRate,
              color: colors.alert,
              unit: ' bpm',
              referenceLine: metrics.restingHeartRate,
              referenceLabel: metrics.restingHeartRate == null
                  ? null
                  : 'Dashed line is your resting rate '
                      '(${metrics.restingHeartRate!.round()} bpm)',
            ),
          ),
        ],
        if (hrv.length >= 2) ...[
          const Gap(30),
          _ChartBlock(
            title: 'HRV',
            color: colors.readiness,
            child: SeriesChart(
              points: hrv,
              color: colors.readiness,
              unit: ' ms',
            ),
          ),
        ],
        if (spO2.length >= 2) ...[
          const Gap(30),
          _ChartBlock(
            title: 'Blood oxygen',
            color: colors.light,
            child: SeriesChart(
              points: spO2,
              color: colors.light,
              unit: '%',
              referenceLine: 90,
              referenceLabel: 'Band shows the hourly range. '
                  'Dashed line marks 90%.',
            ),
          ),
        ],
        if (temperature.length >= 2) ...[
          const Gap(30),
          _ChartBlock(
            title: 'Skin temperature',
            color: colors.awake,
            child: SeriesChart(
              points: temperature,
              color: colors.awake,
              unit: ' °C',
              decimals: 1,
              referenceLabel: 'Only the shape matters — finger temperature '
                  'is meaningful as a change, not a value.',
            ),
          ),
        ],
      ],
    );
  }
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
            Text(
              title.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        const SizedBox(height: 16),
        child,
      ],
    );
  }
}

/// Daytime sleep the ring staged.
///
/// These rows have been written since the first sync; the night view simply
/// asked for the longest session and never looked at the others. Renders
/// nothing at all on a day without one, rather than an empty-state card for
/// something most days do not have.
class _Naps extends ConsumerWidget {
  const _Naps({required this.night});

  final DateTime night;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final naps = ref.watch(napsProvider(night)).value ?? const [];
    if (naps.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Gap.section(),
        SectionHeader(naps.length == 1 ? 'Nap' : 'Naps'),
        for (var i = 0; i < naps.length; i++) ...[
          if (i > 0) const Rule(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Format.duration(naps[i].asleepMinutes),
                        style: AppTheme.numeral(theme.textTheme.titleMedium),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${Format.time(naps[i].start)} – '
                        '${Format.time(naps[i].end)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 104,
                  child: Hypnogram(
                    session: naps[i],
                    height: 30,
                    interactive: false,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BedtimeRegularity extends ConsumerWidget {
  const _BedtimeRegularity();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final history = ref.watch(historyProvider(14)).value ?? [];
    final nights = history.where((day) => day.hasSleep).toList().reversed;

    if (nights.length < 3) {
      return const EmptyState(
        icon: Icons.schedule,
        title: 'Not enough nights yet',
        message: 'Once a few nights are recorded, your bedtime pattern '
            'shows up here.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final night in nights)
          Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Text(
                    Format.weekday(night.date),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  child: _NightBar(
                    start: night.sleep!.start,
                    end: night.sleep!.end,
                    color: colors.sleep,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  Format.shortDuration(night.sleep!.asleepMinutes),
                  style: AppTheme.numeral(theme.textTheme.bodySmall),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NightBar extends StatelessWidget {
  const _NightBar({
    required this.start,
    required this.end,
    required this.color,
  });

  final DateTime start;
  final DateTime end;
  final Color color;

  /// The window every bar is drawn against: 18:00 through noon, 18 hours.
  static const _windowStartHour = 18;
  static const _windowHours = 18;

  double _positionOf(DateTime time) {
    final minutes = time.hour * 60 + time.minute;
    var offset = minutes - _windowStartHour * 60;
    if (offset < 0) offset += 24 * 60;
    return (offset / (_windowHours * 60)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final left = _positionOf(start);
    final right = _positionOf(end);
    final width = (right - left).clamp(0.02, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: 10,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            Positioned(
              left: left * constraints.maxWidth,
              width: width * constraints.maxWidth,
              top: 0,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
