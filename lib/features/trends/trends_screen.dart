import 'dart:math' as math;

import 'package:ring_companion/core/widgets/page_heading.dart';
import 'package:ring_companion/core/widgets/app_segmented_control.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/sparkline.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/core/widgets/workout_icon.dart';
import 'package:ring_companion/domain/models/day_tag.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/body_week.dart';
import 'package:ring_companion/domain/services/correlation_engine.dart';
import 'package:ring_companion/domain/services/trend_engine.dart';
import 'package:ring_companion/features/tags/tag_sheet.dart';
import 'package:ring_companion/features/trends/night_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// How far back relationships are looked for, whatever period is charted: a
/// week of days could never hold enough pairs.
const _patternDays = 90;

/// Sleep scores that could be given over the last [days] days, by day.
final _sleepScoresProvider = FutureProvider.family<Map<DateTime, int>, int>((
  ref,
  days,
) async {
  ref.watch(dataVersionProvider);
  final today = ref.watch(todayDateProvider);
  final scores = await ref
      .watch(appDatabaseProvider)
      .scoresBetween(
        ScoreKind.sleep,
        DateTime(today.year, today.month, today.day - days + 1),
        endOfDay(today),
      );
  return {
    for (final score in scores)
      if (score.availability == ScoreAvailability.ready)
        startOfDay(score.date): score.value,
  };
});

class TrendsScreen extends ConsumerStatefulWidget {
  const TrendsScreen({super.key});

  @override
  ConsumerState<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends ConsumerState<TrendsScreen> {
  TrendPeriod _period = TrendPeriod.month;
  int _category = 0;

  /// Eight metrics in one flat column gave every one of them the same
  /// weight, which is false: resting heart rate and step count do not answer
  /// the same question. Grouping them by what they are evidence *of* lets a
  /// reader go to the part they came for instead of reading all eight.
  static const _groups = <({String title, List<String> metrics})>[
    (
      title: 'Recovery',
      metrics: [
        BaselineMetric.hrv,
        BaselineMetric.restingHeartRate,
        BaselineMetric.heartRateDip,
      ],
    ),
    (
      title: 'Sleep',
      metrics: [
        BaselineMetric.sleepDuration,
        BaselineMetric.sleepEfficiency,
        BaselineMetric.bedtimeMinutes,
      ],
    ),
    (
      title: 'Body',
      metrics: [
        BaselineMetric.skinTemperature,
        BaselineMetric.temperatureRange,
        BaselineMetric.spO2,
        BaselineMetric.spO2Dips,
        BaselineMetric.stress,
      ],
    ),
    (
      title: 'Activity',
      metrics: [BaselineMetric.steps, BaselineMetric.activeMinutes],
    ),
  ];

  static const _activityCategory = 3;

  /// Each group takes the colour of what it is evidence of, as on Home.
  static Color _accentFor(int category, AppColors colors) => switch (category) {
    0 => colors.readiness,
    1 => colors.sleep,
    2 => colors.vitals,
    _ => colors.activity,
  };

  /// The biggest change and at most this many more, or it stops being a
  /// summary.
  static const _maximumOtherChanges = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final historyState = ref.watch(historyProvider(_period.historyDays));
    final history = historyState.value ?? [];
    final today = ref.watch(todayDateProvider);
    final unwellDays = ref.watch(unwellDaysProvider).value ?? const {};
    final engine = ref.watch(trendEngineProvider);
    final prefs = ref.watch(preferencesProvider).value;
    final sleepScores =
        ref.watch(_sleepScoresProvider(_period.historyDays)).value ?? const {};

    final group = _groups[_category];
    final trends = [
      for (final group in _groups)
        [
          for (final metric in group.metrics)
            ?engine.read(
              metric,
              history,
              period: _period,
              today: today,
              unwellDays: unwellDays,
            ),
        ],
    ];
    final shown = trends[_category];
    final readings = trends.expand((group) => group).toList();
    final changes = readings.where((trend) => trend.isClear).toList()
      ..sort((a, b) => b.separation.abs().compareTo(a.separation.abs()));
    final accent = _accentFor(_category, colors);
    final firstCharted = DateTime(
      today.year,
      today.month,
      today.day - _period.days + 1,
    );
    return AppScreen(
      slivers: [
        ScreenContent(
          children: [
            PageHeading(
              'Trends',
              subtitle:
                  '${Format.dayMonth(firstCharted)} – ${Format.dayMonth(today)}',
            ),
            AppSegmentedControl<TrendPeriod>(
              minimumSegmentWidth: 64,
              segments: [
                for (final period in TrendPeriod.values)
                  ButtonSegment(value: period, label: Text(period.label)),
              ],
              selected: {_period},
              onSelectionChanged: (selection) =>
                  setState(() => _period = selection.first),
            ),
            const Gap(20),
            if (readings.isNotEmpty) ...[
              _Story(
                changes: changes.take(_maximumOtherChanges + 1).toList(),
                canCompare: readings.any((trend) => trend.usual != null),
                period: _period,
                onSelected: (metric) => setState(
                  () => _category = _groups.indexWhere(
                    (group) => group.metrics.contains(metric),
                  ),
                ),
              ),
              const Gap(12),
            ],
            if (historyState.hasValue) ...[
              NightMap(
                history: history,
                sleepScores: sleepScores,
                period: _period,
                today: today,
              ),
              const Gap(12),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _groups.length; i++)
                  _CategoryPill(
                    label: _groups[i].title,
                    color: _accentFor(i, colors),
                    selected: _category == i,
                    onTap: () {
                      Haptics.tap();
                      setState(() => _category = i);
                    },
                  ),
              ],
            ),
            const Gap(12),
            DataStatus(
              value: historyState,
              label: 'trends',
              onRetry: () =>
                  ref.invalidate(historyProvider(_period.historyDays)),
            ),
            if (historyState.hasValue) ...[
              DashboardPanel(
                key: ValueKey('$_category-${_period.name}'),
                accent: accent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Gap(4),
                    Text(
                      _category == _activityCategory
                          ? 'Days the ring was off for long stretches are '
                                'left out'
                          : 'Your latest reading against ${_period.referenceLabel}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (shown.isEmpty) ...[
                      const Gap(12),
                      Icon(Icons.show_chart_rounded, color: accent),
                      const Gap(12),
                      Text(
                        'A little more history needed',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const Gap(4),
                      Text(
                        'Sync at least three days of ${group.title.toLowerCase()} readings to see a trend.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ] else
                      for (var i = 0; i < shown.length; i++)
                        _MetricRow(
                          trend: shown[i],
                          period: _period,
                          today: today,
                          color: _colorFor(colors, shown[i].metric),
                          first: i == 0,
                        ),
                  ],
                ),
              ),
              const Gap(12),
              DashboardDisclosure(
                title: 'Your weekly review',
                icon: Icons.calendar_view_week_outlined,
                subtitle: 'Recent nights compared with your usual range',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _WeekReview(),
                    TextButton.icon(
                      style: AppTheme.inlineAction,
                      onPressed: () => context.push(AppRoutes.body),
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: const Text('Recovery details'),
                    ),
                  ],
                ),
              ),
              const Gap(12),
              DashboardDisclosure(
                title: 'Day context',
                icon: Icons.edit_note_rounded,
                subtitle: 'Add tags to help explain changes',
                child: DayTagBar(date: today),
              ),
              const Gap(12),
              DashboardDisclosure(
                title: 'Patterns & comparisons',
                icon: Icons.insights_outlined,
                subtitle: 'Relationships across your last $_patternDays days',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Patterns in your data',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Gap(4),
                    Text(
                      'Things that tend to move together, not proof that one causes the other. Needs at least ${MetricPair.minimumDays} days.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Gap(12),
                    const _Correlations(),
                    const Gap(12),
                    const Rule(),
                    const Gap(12),
                    Text(
                      'Journal comparisons',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Gap(4),
                    Text(
                      'Nights after a tagged day against your other nights. Needs at least ${TagImpact.minimumDays} of each.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Gap(12),
                    const _TagImpact(),
                    TextButton.icon(
                      style: AppTheme.inlineAction,
                      onPressed: () => context.push(AppRoutes.experiments),
                      icon: const Icon(Icons.science_outlined, size: 18),
                      label: const Text('Personal experiments'),
                    ),
                  ],
                ),
              ),
              if (prefs?.cycleInsights ?? false) ...[
                const Gap(12),
                const DashboardDisclosure(
                  title: 'Cycle insights',
                  icon: Icons.calendar_month_outlined,
                  subtitle: 'Descriptive skin-temperature history',
                  child: _CycleCard(),
                ),
              ],
            ],
          ],
        ),
      ],
    );
  }

  Color _colorFor(AppColors colors, String metric) => switch (metric) {
    BaselineMetric.restingHeartRate ||
    BaselineMetric.heartRateDip => colors.alert,
    BaselineMetric.hrv => colors.readiness,
    BaselineMetric.skinTemperature ||
    BaselineMetric.temperatureRange => colors.awake,
    BaselineMetric.sleepDuration ||
    BaselineMetric.sleepEfficiency ||
    BaselineMetric.bedtimeMinutes => colors.sleep,
    BaselineMetric.steps || BaselineMetric.activeMinutes => colors.activity,
    _ => colors.light,
  };
}

String _formatMetric(String metric, double value) => switch (metric) {
  BaselineMetric.sleepDuration => Format.duration(value.round()),
  // Stored as minutes from 18:00, so it can be averaged across midnight.
  BaselineMetric.bedtimeMinutes => Format.clockTime(
    BaselineMetric.bedtimeClockMinutes(value),
  ),
  BaselineMetric.sleepEfficiency ||
  BaselineMetric.spO2 ||
  BaselineMetric.heartRateDip => '${value.round()}%',
  BaselineMetric.skinTemperature ||
  BaselineMetric.temperatureRange => '${value.toStringAsFixed(2)} °C',
  BaselineMetric.spO2Dips => '${value.round()} h',
  BaselineMetric.hrv => '${value.round()} units',
  BaselineMetric.restingHeartRate => '${value.round()} bpm',
  BaselineMetric.activeMinutes => '${value.round()} min',
  _ => Format.count(value.round()),
};

/// "3 bpm higher", "25m later": the size of a change, then its direction.
String _formatChange(String metric, double change) {
  final size = switch (metric) {
    BaselineMetric.bedtimeMinutes => Format.duration(change.abs().round()),
    BaselineMetric.sleepEfficiency ||
    BaselineMetric.heartRateDip => '${change.abs().round()} points',
    BaselineMetric.spO2 => '${change.abs().toStringAsFixed(1)} points',
    _ => _formatMetric(metric, change.abs()),
  };
  final direction = switch (metric) {
    BaselineMetric.bedtimeMinutes => change > 0 ? 'later' : 'earlier',
    BaselineMetric.sleepDuration => change > 0 ? 'longer' : 'shorter',
    _ => change > 0 ? 'higher' : 'lower',
  };
  return '$size $direction';
}

/// A small mark for whether a finding is welcome. The words carry the meaning.
class _ToneDot extends StatelessWidget {
  const _ToneDot(this.tone);

  final ReviewTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 7,
      height: 7,
      margin: const EdgeInsets.only(top: 8, right: 12),
      decoration: BoxDecoration(
        color: switch (tone) {
          ReviewTone.good => colors.deep,
          ReviewTone.attention => colors.awake,
          ReviewTone.neutral => colors.inkFaint,
        },
        shape: BoxShape.circle,
      ),
    );
  }
}

/// "You’re going to bed 3h 54m later": the change, said as a sentence about
/// the person rather than about a metric.
String _headlineOf(MetricTrend trend) {
  final change = trend.change!;
  final size = Format.duration(change.abs().round());
  final more = change > 0;
  return switch (trend.metric) {
    BaselineMetric.bedtimeMinutes =>
      'You’re going to bed $size ${more ? 'later' : 'earlier'}',
    BaselineMetric.sleepDuration =>
      'You’re sleeping $size ${more ? 'more' : 'less'} a night',
    BaselineMetric.steps =>
      'You’re taking ${Format.count(change.abs().round())} '
          '${more ? 'more' : 'fewer'} steps a day',
    BaselineMetric.activeMinutes =>
      'You’re active ${change.abs().round()} min '
          '${more ? 'more' : 'less'} a day',
    _ =>
      'Your ${_inSentence(BaselineMetric.labelOf(trend.metric))} is '
          '${_formatChange(trend.metric, change)}',
  };
}

/// A label lowercased to sit mid-sentence, unless it starts with an acronym.
String _inSentence(String label) =>
    label.length > 1 && label[1] == label[1].toUpperCase()
    ? label
    : label[0].toLowerCase() + label.substring(1);

/// The biggest clear change as a sentence, then the others that moved.
class _Story extends StatelessWidget {
  const _Story({
    required this.changes,
    required this.canCompare,
    required this.period,
    required this.onSelected,
  });

  /// Clear changes, biggest first.
  final List<MetricTrend> changes;

  /// Whether any metric had enough earlier readings to compare with.
  final bool canCompare;
  final TrendPeriod period;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final lead = changes.firstOrNull;
    final others = changes.skip(1).toList();
    if (lead == null) {
      return DashboardPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              canCompare
                  ? 'Nothing has clearly moved'
                  : 'Not enough to compare yet',
              style: theme.textTheme.titleLarge,
            ),
            const Gap(6),
            Text(
              canCompare
                  ? 'Your last ${period.recentDays} days look like '
                        '${period.referenceLabel}.'
                  : 'This fills in as your record grows.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.inkMuted,
              ),
            ),
          ],
        ),
      );
    }
    final tone = switch (lead.isWelcome) {
      true => colors.deep,
      false => colors.awake,
      null => colors.inkMuted,
    };
    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'The biggest change',
            style: theme.textTheme.labelMedium?.copyWith(color: tone),
          ),
          const Gap(8),
          Text(_headlineOf(lead), style: theme.textTheme.headlineSmall),
          const Gap(8),
          Text(
            'Typically ${_formatMetric(lead.metric, lead.typical)} over your '
            'last ${period.recentDays} days, against '
            '${_formatMetric(lead.metric, lead.usual!)} in '
            '${period.referenceLabel}.',
            style: theme.textTheme.bodyMedium?.copyWith(color: colors.inkMuted),
          ),
          TextButton.icon(
            style: AppTheme.inlineAction,
            onPressed: () {
              Haptics.tap();
              onSelected(lead.metric);
            },
            icon: const Icon(Icons.arrow_downward_rounded, size: 18),
            label: const Text('See the chart'),
          ),
          if (others.isNotEmpty) ...[
            const Gap(4),
            const Rule(),
            const Gap(8),
            Text('Also moved', style: theme.textTheme.titleSmall),
            for (final trend in others)
              Semantics(
                button: true,
                child: InkWell(
                  onTap: () {
                    Haptics.tap();
                    onSelected(trend.metric);
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ToneDot(switch (trend.isWelcome) {
                          true => ReviewTone.good,
                          false => ReviewTone.attention,
                          null => ReviewTone.neutral,
                        }),
                        Expanded(
                          child: Text(
                            '${BaselineMetric.labelOf(trend.metric)}: '
                            '${_formatChange(trend.metric, trend.change!)}, '
                            'typically '
                            '${_formatMetric(trend.metric, trend.typical)}',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Related metrics share a category panel, with gaps preserved in each
/// sparkline and the reference drawn behind it.
class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.trend,
    required this.period,
    required this.today,
    required this.color,
    required this.first,
  });

  final MetricTrend trend;
  final TrendPeriod period;
  final DateTime today;
  final Color color;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metric = trend.metric;

    return Column(
      children: [
        if (!first) const Rule(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final title = Text(
                    BaselineMetric.labelOf(metric),
                    style: theme.textTheme.titleSmall,
                  );
                  final value = Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${_latestDay()}  ',
                          style: theme.textTheme.bodySmall,
                        ),
                        TextSpan(
                          text: _formatMetric(metric, trend.latest),
                          style: AppTheme.numeral(theme.textTheme.titleMedium),
                        ),
                      ],
                    ),
                  );
                  return constraints.maxWidth < 280 ||
                          MediaQuery.textScalerOf(context).scale(1) > 1.3
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [title, const Gap(4), value],
                        )
                      : Row(
                          children: [
                            Expanded(child: title),
                            const SizedBox(width: 12),
                            value,
                          ],
                        );
                },
              ),
              const SizedBox(height: 4),
              Text(_comparison(), style: theme.textTheme.bodySmall),
              const SizedBox(height: 12),
              Sparkline(
                values: trend.values,
                color: color,
                baseline: trend.usual ?? trend.typical,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// When the latest reading was taken, so an old one never passes for new.
  String _latestDay() {
    final day = trend.latestDay;
    if (day == today) return 'Last night';
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    return day == yesterday && BaselineMetric.accumulatesOverDay(trend.metric)
        ? 'Yesterday'
        : Format.dayMonth(day);
  }

  String _comparison() {
    final typical = 'Typically ${_formatMetric(trend.metric, trend.typical)}';
    if (trend.usual == null) {
      return '$typical. Too few earlier readings to compare.';
    }
    return trend.isClear
        ? '$typical, ${_formatChange(trend.metric, trend.change!)} than '
              '${period.referenceLabel}'
        : '$typical, in line with ${period.referenceLabel}';
  }
}

/// The week in a few sentences, each only there because something passed a
/// threshold — a quiet week reads short.
class _WeekReview extends ConsumerWidget {
  const _WeekReview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final week = ref.watch(bodyWeekProvider).value;
    if (week == null) return const SizedBox.shrink();

    if (week.review.isEmpty) {
      return Text(
        'Nothing to show yet. It needs a few more nights.',
        style: theme.textTheme.bodySmall,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${ref.watch(historyProvider(7)).value?.where((d) => d.sleep?.isUsable == true).length ?? 0} of 7 nights recorded.',
        ),

        for (var i = 0; i < week.review.length; i++) ...[
          if (i > 0) const Rule(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ToneDot(week.review[i].tone),
                Expanded(
                  child: Text(
                    week.review[i].text,
                    style: theme.textTheme.bodyMedium,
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

/// The relationships worth surfacing, each asked with the right time lag.
class _Correlations extends ConsumerWidget {
  const _Correlations();

  static const _questions = [
    (
      x: BaselineMetric.bedtimeMinutes,
      y: BaselineMetric.hrv,
      lag: 0,
      phrasing: 'On nights with a later bedtime, your HRV tends to be',
    ),
    (
      x: BaselineMetric.sleepDuration,
      y: BaselineMetric.restingHeartRate,
      lag: 0,
      phrasing:
          'On nights with more sleep, your resting heart rate tends to be',
    ),
    (
      x: BaselineMetric.activeMinutes,
      y: BaselineMetric.restingHeartRate,
      lag: 1,
      phrasing:
          'After more active days, your next-day resting heart rate tends to be',
    ),
    (
      x: BaselineMetric.sleepDuration,
      y: BaselineMetric.steps,
      lag: 0,
      phrasing: 'On days after more sleep, your step count tends to be',
    ),
    (
      x: BaselineMetric.stress,
      y: BaselineMetric.sleepEfficiency,
      lag: 1,
      phrasing:
          'After days with higher ring-reported stress, sleep efficiency tends to be',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final engine = ref.watch(correlationEngineProvider);
    final today = ref.watch(todayDateProvider);
    final historyState = ref.watch(historyProvider(_patternDays));
    final history = historyState.value;
    if (history == null) {
      return DataStatus(
        value: historyState,
        label: 'patterns',
        onRetry: () => ref.invalidate(historyProvider(_patternDays)),
      );
    }

    final results = _questions
        .map(
          (question) => (
            pair: engine.correlate(
              history,
              question.x,
              question.y,
              lagDays: question.lag,
              today: today,
            ),
            phrasing: question.phrasing,
          ),
        )
        .where((result) => result.pair.isMeaningful)
        .toList();

    if (results.isEmpty) {
      return const EmptyState(
        icon: Icons.insights_outlined,
        title: 'No clear patterns yet',
        message:
            'Nothing stands out yet. More days will make real patterns easier to spot.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < results.length; i++) ...[
          if (i > 0) const Rule(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${results[i].phrasing} '),
                  TextSpan(
                    text: results[i].pair.direction,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text:
                        '. A ${results[i].pair.strength} relationship '
                        'across ${results[i].pair.sampleCount} days.',
                  ),
                ],
              ),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ],
    );
  }
}

/// What followed one kind of day: the metric it moved most clearly, or null
/// when none stood out.
typedef _TagComparison = ({
  String label,
  IconData icon,
  int nights,
  bool isEnough,
  TagImpact? impact,
});

/// Every tag and named workout in the last [_patternDays] days, against the
/// nights without it. Clear differences first.
final _tagComparisonsProvider = FutureProvider<List<_TagComparison>>((
  ref,
) async {
  final engine = ref.watch(correlationEngineProvider);
  final database = ref.watch(appDatabaseProvider);
  // Recomputed with the history whenever a tag is written, so a day marked
  // elsewhere shows up here without a restart.
  final history = await ref.watch(historyProvider(_patternDays).future);
  if (history.isEmpty) return const [];

  // A night is filed under the morning it ends on, so what happened on a day
  // can only show in the next day's record.
  DateTime nightAfter(DateTime time) =>
      DateTime(time.year, time.month, time.day + 1);
  final first = history.last.date;
  final from = DateTime(first.year, first.month, first.day - 1);
  final until = endOfDay(history.first.date);

  final tagged = <String, Set<DateTime>>{};
  for (final row in await database.tagsBetween(from, until)) {
    tagged.putIfAbsent(row.kind, () => {}).add(nightAfter(row.timestamp));
  }
  // Only sessions the wearer has named: a guess that is wrong would teach the
  // wrong lesson.
  final trained = <WorkoutKind, Set<DateTime>>{};
  for (final session in await database.workoutsBetween(from, until)) {
    if (!session.confirmed) continue;
    trained.putIfAbsent(session.kind, () => {}).add(nightAfter(session.start));
  }

  _TagComparison compare(String label, IconData icon, Set<DateTime> nights) {
    final impacts = [
      for (final metric in _tagOutcomes)
        ?engine.tagImpact(
          history: history,
          metric: metric,
          tag: label,
          taggedDays: nights,
        ),
    ];
    final clear = impacts.where((impact) => impact.isClear).toList()
      ..sort((a, b) => b.separation.abs().compareTo(a.separation.abs()));
    return (
      label: label,
      icon: icon,
      nights: impacts.fold(
        0,
        (most, impact) => math.max(most, impact.taggedDays),
      ),
      isEnough: impacts.any((impact) => impact.isMeaningful),
      impact: clear.firstOrNull,
    );
  }

  int rank(_TagComparison comparison) => comparison.impact != null
      ? 0
      : comparison.isEnough
      ? 1
      : 2;
  return [
    for (final MapEntry(key: id, value: nights) in tagged.entries)
      // The stored key is a slug; nobody wants to read "hard_session".
      compare(
        DayTagKind.labelOf(id),
        DayTagKind.byId(id)?.icon ?? Icons.sell_outlined,
        nights,
      ),
    for (final MapEntry(key: kind, value: nights) in trained.entries)
      compare('After ${kind.label.toLowerCase()}', kind.icon, nights),
  ]..sort((a, b) {
    final byRank = rank(a).compareTo(rank(b));
    return byRank != 0 ? byRank : b.nights.compareTo(a.nights);
  });
});

/// What a tag is checked against, all read from the night that follows it.
const _tagOutcomes = [
  BaselineMetric.restingHeartRate,
  BaselineMetric.hrv,
  BaselineMetric.sleepDuration,
  BaselineMetric.sleepEfficiency,
];

/// One group of readings to show. Styled after the range control above it,
/// with the group's own colour marking the one chosen.
class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final highContrast = MediaQuery.highContrastOf(context);
    final radius = BorderRadius.circular(AppTheme.controlRadius);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: Motion.scaled(context, Motion.quick),
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? color.withValues(alpha: 0.16)
                  : colors.surfaceRaised,
              borderRadius: radius,
              border: Border.all(
                color: selected
                    ? color.withValues(alpha: highContrast ? 1 : 0.5)
                    : highContrast
                    ? colors.inkMuted
                    : Colors.transparent,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: Motion.scaled(context, Motion.quick),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: selected ? color : colors.inkFaint,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: selected ? colors.ink : colors.inkMuted,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TagImpact extends ConsumerWidget {
  const _TagImpact();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final state = ref.watch(_tagComparisonsProvider);
    final comparisons = state.value;
    if (comparisons == null) {
      return DataStatus(
        value: state,
        label: 'comparisons',
        onRetry: () => ref.invalidate(_tagComparisonsProvider),
      );
    }
    if (comparisons.isEmpty) {
      return const EmptyState(
        icon: Icons.sell_outlined,
        title: 'No tags to compare yet',
        message:
            'Tag things like late caffeine, alcohol or a hard session under Day context. After a few times, you’ll see the effect here.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < comparisons.length; i++) ...[
          if (i > 0) const Rule(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(comparisons[i].icon, size: 18, color: colors.inkMuted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        comparisons[i].label,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _finding(comparisons[i]),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static String _finding(_TagComparison comparison) {
    final nights =
        '${comparison.nights} night${comparison.nights == 1 ? '' : 's'}';
    final impact = comparison.impact;
    if (impact != null) {
      return '${BaselineMetric.labelOf(impact.metric)} '
          '${_formatChange(impact.metric, impact.delta)} than your other '
          'nights, across ${impact.taggedDays} nights.';
    }
    return comparison.isEnough
        ? 'No clear difference across $nights.'
        : '$nights with readings so far; ${TagImpact.minimumDays} are needed '
              'to compare.';
  }
}

class _CycleCard extends ConsumerWidget {
  const _CycleCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final summary = ref.watch(cycleSummaryProvider).value;

    if (summary == null || !summary.hasEnoughData) {
      return const EmptyState(
        icon: Icons.calendar_month_outlined,
        title: 'Not enough temperature history',
        message:
            'This needs about three weeks of overnight temperature '
            'readings before a pattern is visible.',
      );
    }

    const phase = 'Skin-temperature history';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(phase, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          '${summary.signals.length} days recorded, too early to spot a phase.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Sparkline(
          values: summary.signals
              .map((signal) => signal.temperatureDelta)
              .toList(),
          color: colors.awake,
          height: 56,
          baseline: 0,
        ),
        const SizedBox(height: 12),
        Text(
          'Based on temperature changes in your own record. It’s not a medical assessment and can’t tell you about fertility.',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.inkFaint),
        ),
      ],
    );
  }
}
