import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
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
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/body_week.dart';
import 'package:ring_companion/domain/services/correlation_engine.dart';
import 'package:ring_companion/features/tags/tag_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class TrendsScreen extends ConsumerStatefulWidget {
  const TrendsScreen({super.key});

  @override
  ConsumerState<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends ConsumerState<TrendsScreen> {
  int _window = 30;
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
      metrics: [BaselineMetric.sleepDuration, BaselineMetric.sleepEfficiency],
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
    (title: 'Activity', metrics: [BaselineMetric.steps]),
  ];

  /// A sparkline needs a shape to show; two points is not a trend.
  bool _hasEnough(String metric, List<DailyMetrics> history) =>
      history.map((day) => day.metric(metric)).whereType<double>().length >= 3;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Opaque fills keep the filters distinct over the tinted panel. Deepen
    // the light-theme teal so white selected labels stay readable.
    final selectedFill = isDark
        ? colors.deep
        : Color.alphaBlend(colors.ink.withValues(alpha: 0.2), colors.deep);
    final selectedInk = isDark ? colors.ground : colors.surface;
    final filterOutline = Color.alphaBlend(
      colors.inkMuted.withValues(alpha: 0.75),
      colors.surface,
    );
    final historyState = ref.watch(historyProvider(_window));
    final history = historyState.value ?? [];
    final prefs = ref.watch(preferencesProvider).value;

    final group = _groups[_category];
    final metrics = group.metrics
        .where((metric) => _hasEnough(metric, history))
        .toList();
    final accent = switch (_category) {
      0 => colors.readiness,
      1 => colors.sleep,
      2 => colors.vitals,
      _ => colors.activity,
    };
    return AppScreen(
      title: 'Trends',
      compactHeader: true,
      slivers: [
        ScreenContent(
          children: [
            const Gap(8),
            DashboardPanel(
              accent: accent,
              ambient: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your trends',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Gap(6),
                  Text(
                    'Explore how your readings change over time.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Gap(18),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? selectedFill
                              : colors.surfaceRaised,
                        ),
                        foregroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? selectedInk
                              : colors.ink,
                        ),
                        side: WidgetStatePropertyAll(
                          BorderSide(color: filterOutline),
                        ),
                      ),
                      segments: const [
                        ButtonSegment(value: 7, label: Text('7 days')),
                        ButtonSegment(value: 30, label: Text('30 days')),
                        ButtonSegment(value: 90, label: Text('90 days')),
                      ],
                      selected: {_window},
                      showSelectedIcon: false,
                      onSelectionChanged: (selection) {
                        Haptics.tap();
                        setState(() => _window = selection.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const Gap(16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _groups.length; i++)
                  ChoiceChip(
                    label: Text(_groups[i].title),
                    selected: _category == i,
                    backgroundColor: colors.surfaceRaised,
                    selectedColor: selectedFill,
                    side: BorderSide(
                      color: _category == i ? selectedFill : filterOutline,
                    ),
                    labelStyle: TextStyle(
                      color: _category == i ? selectedInk : colors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    showCheckmark: false,
                    onSelected: (_) {
                      Haptics.tap();
                      setState(() => _category = i);
                    },
                  ),
              ],
            ),
            const Gap(16),
            DataStatus(
              value: historyState,
              label: 'trends',
              onRetry: () => ref.invalidate(historyProvider(_window)),
            ),
            if (historyState.hasValue) ...[
              DashboardPanel(
                key: ValueKey('$_category-$_window'),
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
                      'Latest reading · compared with this period’s average',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (metrics.isEmpty) ...[
                      const Gap(20),
                      Icon(Icons.show_chart_rounded, color: accent),
                      const Gap(10),
                      Text(
                        'A little more history needed',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const Gap(6),
                      Text(
                        'Sync at least three days of ${group.title.toLowerCase()} readings in this period to see a trend. Missing readings stay unknown.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ] else
                      for (var i = 0; i < metrics.length; i++)
                        _MetricRow(
                          metric: metrics[i],
                          history: history,
                          color: _colorFor(colors, metrics[i]),
                          first: i == 0,
                        ),
                  ],
                ),
              ),
              const Gap(20),
              DashboardDisclosure(
                title: 'Your weekly review',
                icon: Icons.calendar_view_week_outlined,
                subtitle: 'Recent nights compared with your usual range',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _WeekReview(),
                    TextButton.icon(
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
                child: DayTagBar(date: ref.watch(todayDateProvider)),
              ),
              const Gap(12),
              DashboardDisclosure(
                title: 'Patterns & comparisons',
                icon: Icons.insights_outlined,
                subtitle: 'Explore relationships in your data',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Patterns in your data',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Gap(6),
                    Text(
                      'Exploratory associations, not proof of cause. At least 14 paired days are needed; other factors may explain a pattern.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Gap(12),
                    _Correlations(history: history),
                    const Gap(20),
                    const Rule(),
                    const Gap(16),
                    Text(
                      'Journal comparisons',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Gap(6),
                    Text(
                      'At least five days in each group. Unmarked days may still include the same habit.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Gap(12),
                    _TagImpact(history: history),
                    TextButton.icon(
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
    BaselineMetric.sleepEfficiency => colors.sleep,
    BaselineMetric.steps => colors.activity,
    _ => colors.light,
  };
}

/// Related metrics share a category panel, with an actual sample count and
/// gaps preserved in each sparkline.
class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.metric,
    required this.history,
    required this.color,
    required this.first,
  });

  final String metric;
  final List<DailyMetrics> history;
  final Color color;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // History arrives newest first; charts read oldest to newest.
    final ordered = history.reversed.toList();
    final values = ordered.map((day) => day.metric(metric)).toList();
    final present = values.whereType<double>().toList();
    if (present.length < 3) return const SizedBox.shrink();

    final average = present.reduce((a, b) => a + b) / present.length;
    final latest = present.last;
    final delta = latest - average;

    return Column(
      children: [
        if (!first) const Rule(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final title = Text(
                    BaselineMetric.labelOf(metric),
                    style: theme.textTheme.titleSmall,
                  );
                  final value = Text(
                    _format(metric, latest),
                    style: AppTheme.numeral(theme.textTheme.titleMedium),
                  );
                  return constraints.maxWidth < 280 ||
                          MediaQuery.textScalerOf(context).scale(1) > 1.3
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [title, const Gap(6), value],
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
              const SizedBox(height: 3),
              Text(
                // Against your own average, which is the only baseline that
                // means anything here.
                '${Format.trend(delta)} ${_format(metric, delta.abs())} '
                'vs ${present.length}-day average',
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
              ),
              const SizedBox(height: 12),
              Sparkline(values: values, color: color, baseline: average),
            ],
          ),
        ),
      ],
    );
  }

  String _format(String metric, double value) {
    return switch (metric) {
      BaselineMetric.sleepDuration => Format.duration(value.round()),
      BaselineMetric.sleepEfficiency => '${value.round()}%',
      BaselineMetric.spO2 => '${value.round()}%',
      BaselineMetric.skinTemperature ||
      BaselineMetric.temperatureRange => '${value.toStringAsFixed(2)} °C',
      BaselineMetric.heartRateDip => '${value.round()}%',
      BaselineMetric.spO2Dips => '${value.round()} h',
      BaselineMetric.hrv => '${value.round()} units',
      BaselineMetric.restingHeartRate => '${value.round()} bpm',
      BaselineMetric.steps => Format.count(value.round()),
      _ => value.toStringAsFixed(0),
    };
  }
}

/// The week in a few sentences, each only there because something passed a
/// threshold — a quiet week reads short.
class _WeekReview extends ConsumerWidget {
  const _WeekReview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final week = ref.watch(bodyWeekProvider).value;
    if (week == null) return const SizedBox.shrink();

    if (week.review.isEmpty) {
      return Text(
        'No weekly findings to show yet. Comparisons need enough recent nights and baseline history.',
        style: theme.textTheme.bodySmall,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${ref.watch(historyProvider(7)).value?.where((d) => d.sleep?.isUsable == true).length ?? 0} of 7 sleeps usable. Missing measurements stay unknown.',
        ),

        for (var i = 0; i < week.review.length; i++) ...[
          if (i > 0) const Rule(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(top: 7, right: 13),
                  decoration: BoxDecoration(
                    color: switch (week.review[i].tone) {
                      ReviewTone.good => colors.deep,
                      ReviewTone.attention => colors.awake,
                      ReviewTone.neutral => colors.inkFaint,
                    },
                    shape: BoxShape.circle,
                  ),
                ),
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
  const _Correlations({required this.history});

  final List<DailyMetrics> history;

  static const _questions = [
    (
      x: BaselineMetric.bedtimeMinutes,
      y: BaselineMetric.hrv,
      lag: 0,
      phrasing: 'On nights with a later bedtime, your HRV tends to be',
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

    final results = _questions
        .map(
          (question) => (
            pair: engine.correlate(
              history,
              question.x,
              question.y,
              lagDays: question.lag,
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
            'Relationships between your metrics need a few weeks of '
            'data before they mean anything.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < results.length; i++) ...[
          if (i > 0) const Rule(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 15),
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

class _TagImpact extends ConsumerWidget {
  const _TagImpact({required this.history});

  final List<DailyMetrics> history;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final engine = ref.watch(correlationEngineProvider);
    final database = ref.watch(appDatabaseProvider);
    // Recomputed whenever a tag is written, so a day marked on the Today
    // screen shows up here without a restart.
    ref.watch(dataVersionProvider);

    return FutureBuilder<List<TagImpact>>(
      future: _impacts(database, engine),
      builder: (context, snapshot) {
        final impacts = snapshot.data ?? [];
        if (impacts.isEmpty) {
          return const EmptyState(
            icon: Icons.sell_outlined,
            title: 'No tags to compare yet',
            message:
                'Mark a day on the Today screen — late caffeine, '
                'alcohol, a hard session — and its effect shows up here '
                'after a few repeats.',
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < impacts.length; i++) ...[
              if (i > 0) const Rule(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 15),
                child: Row(
                  children: [
                    Icon(
                      _afterWorkout(impacts[i].tag)?.icon ??
                          DayTagKind.byId(impacts[i].tag)?.icon ??
                          Icons.sell_outlined,
                      size: 17,
                      color: colors.inkMuted,
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            // The stored key is a slug; nobody wants to read
                            // "hard_session" as a finding.
                            _afterWorkout(impacts[i].tag) != null
                                ? 'After ${_afterWorkout(impacts[i].tag)!.label.toLowerCase()}'
                                : DayTagKind.labelOf(impacts[i].tag),
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _afterWorkout(impacts[i].tag) != null
                                ? '${BaselineMetric.labelOf(impacts[i].metric)} '
                                      'that night, across '
                                      '${impacts[i].taggedDays} sessions'
                                : '${BaselineMetric.labelOf(impacts[i].metric)} '
                                      'across ${impacts[i].taggedDays} tagged days',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      Format.signed(impacts[i].delta.round()),
                      style: AppTheme.numeral(theme.textTheme.titleMedium)
                          ?.copyWith(
                            // Better is higher for most of what a tag moves, but
                            // a higher resting heart rate is the cost of a hard
                            // day, not a gain.
                            color:
                                (impacts[i].metric ==
                                        BaselineMetric.restingHeartRate
                                    ? impacts[i].delta <= 0
                                    : impacts[i].delta >= 0)
                                ? colors.deep
                                : colors.alert,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Future<List<TagImpact>> _impacts(
    AppDatabase database,
    CorrelationEngine engine,
  ) async {
    if (history.isEmpty) return [];
    final rows = await database.tagsBetween(
      history.last.date,
      DateTime.now().add(const Duration(days: 1)),
    );

    final byKind = <String, Set<DateTime>>{};
    for (final row in rows) {
      byKind
          .putIfAbsent(row.kind, () => <DateTime>{})
          .add(
            DateTime(
              row.timestamp.year,
              row.timestamp.month,
              row.timestamp.day,
            ),
          );
    }

    final results = <TagImpact>[];
    for (final entry in byKind.entries) {
      // Sleep efficiency is the metric most tags actually move.
      final impact = engine.tagImpact(
        history: history,
        metric: BaselineMetric.sleepEfficiency,
        tag: entry.key,
        taggedDays: entry.value,
      );
      if (impact != null && impact.isMeaningful) results.add(impact);
    }

    // What each kind of session costs the night after it. Only sessions the
    // wearer has named — a guess that is wrong would teach the wrong lesson —
    // and the *next* day's record, since a night is filed under the morning
    // it ends on and a session cannot change the night before it.
    final sessions = await database.workoutsBetween(
      history.last.date,
      DateTime.now().add(const Duration(days: 1)),
    );
    final byWorkout = <WorkoutKind, Set<DateTime>>{};
    for (final session in sessions) {
      if (!session.confirmed) continue;
      byWorkout
          .putIfAbsent(session.kind, () => <DateTime>{})
          .add(
            DateTime(
              session.start.year,
              session.start.month,
              session.start.day + 1,
            ),
          );
    }
    for (final entry in byWorkout.entries) {
      final impact = engine.tagImpact(
        history: history,
        metric: BaselineMetric.restingHeartRate,
        tag: '$_afterPrefix${entry.key.name}',
        taggedDays: entry.value,
      );
      if (impact != null && impact.isMeaningful) results.add(impact);
    }
    return results;
  }

  static const _afterPrefix = 'after:';

  /// The kind of session a tag key stands for, or null for an ordinary tag.
  static WorkoutKind? _afterWorkout(String tag) => tag.startsWith(_afterPrefix)
      ? WorkoutKind.fromName(tag.substring(_afterPrefix.length))
      : null;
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
        const SizedBox(height: 3),
        Text(
          '${summary.signals.length} recorded days; no cycle phase is inferred.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        Sparkline(
          values: summary.signals
              .map((signal) => signal.temperatureDelta)
              .toList(),
          color: colors.awake,
          height: 56,
          baseline: 0,
        ),
        const SizedBox(height: 14),
        Text(
          'This reads the sustained temperature shift in your own record. '
          'It is not a medical assessment and says nothing about fertility.',
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 11.5,
            color: colors.inkFaint,
          ),
        ),
      ],
    );
  }
}
