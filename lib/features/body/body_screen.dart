import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
import 'package:ring_companion/core/widgets/glow.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/sparkline.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/day_tag.dart';
import 'package:ring_companion/domain/services/body_week.dart';
import 'package:ring_companion/domain/services/illness_signature.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';
import 'package:ring_companion/features/tags/tag_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The week as the body saw it: which nights were off, where temperature has
/// been heading, and what the wearer's own past illnesses looked like.
///
/// Every other page reads one day. This one reads seven nights at once,
/// because the thing it exists to catch — the same few signals off night
/// after night — cannot be seen from inside any one of them.
class BodyScreen extends ConsumerWidget {
  const BodyScreen({super.key});

  /// The colour a strain level is drawn in, here and on Today.
  static Color accentFor(AppColors colors, StrainLevel level) =>
      switch (level) {
        StrainLevel.strained => colors.alert,
        StrainLevel.watch => colors.awake,
        StrainLevel.clear || StrainLevel.settling => colors.deep,
        StrainLevel.unknown => colors.inkMuted,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final reportState = ref.watch(strainReportProvider);
    final report = reportState.value;
    final week = ref.watch(bodyWeekProvider).value;
    final signature = ref.watch(illnessSignatureProvider).value;
    final readable = report?.readableNights ?? 0;

    return DetailScreen(
      title: 'Recovery signals',
      children: [
        DataStatus(
          value: reportState,
          label: 'recovery signals',
          onRetry: () => ref.invalidate(strainReportProvider),
        ),
        if (reportState.hasValue) ...[
          DetailHeadline(
            eyebrow: report?.headline ?? 'Last seven nights',
            color: accentFor(colors, report?.level ?? StrainLevel.unknown),
            figure: HeroFigure.value(
              readable == 0 ? null : '${report!.strainedNights}',
              unit: 'of $readable nights strained',
              size: HeroFigure.pageSize,
            ),
            sentence: report?.sentence ?? '',
          ),
          const Gap(20),
          const _UnwellToggle(),
          if (report != null && readable > 0) ...[
            const Gap(32),
            _NightGrid(report: report),
          ],
          const Gap.section(),
          const SectionHeader(
            'Temperature this week',
            subtitle: 'How each night compared with your usual.',
          ),
          if (week != null) _TemperatureWeek(week: week),
          const Gap.section(),
          const SectionHeader(
            'The rest of the week',
            subtitle: 'Each against the four weeks before it.',
          ),
          if (week != null) _WeekFacts(week: week),
          const Gap.section(),
          const SectionHeader(
            'Your pattern',
            subtitle: 'How your readings moved before you felt unwell.',
          ),
          if (signature != null) _Pattern(signature: signature),
          const Gap.section(),
          Notice(
            message:
                'This isn’t a medical assessment. How you feel comes first.',
            accent: colors.inkFaint,
          ),
        ],
      ],
    );
  }
}

/// The one thing on this page that asks for something: whether today is a
/// day you feel unwell. Every mark sharpens the pattern further down.
class _UnwellToggle extends ConsumerWidget {
  const _UnwellToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = startOfDay(DateTime.now());
    final rows = ref.watch(tagsProvider(today)).value ?? const <DayTagRow>[];
    final existing = rows
        .where((row) => row.kind == DayTagKind.unwell.id)
        .firstOrNull;

    final checkedInUnwell =
        ref
            .watch(recoveryCheckInsProvider)
            .value
            ?.any((entry) => entry.day == today && entry.unwell) ==
        true;
    if (checkedInUnwell && existing == null) {
      return const Text(
        'Feeling unwell was recorded in today’s check-in. You can edit it on Today.',
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: () => toggleDayTag(
          ref,
          date: today,
          kind: DayTagKind.unwell,
          existing: existing,
        ),
        icon: Icon(
          existing == null ? DayTagKind.unwell.icon : Icons.undo,
          size: 18,
        ),
        label: Text(
          existing == null
              ? 'Feeling unwell? Mark today'
              : 'Marked unwell today · Undo',
        ),
      ),
    );
  }
}

/// Seven nights by four signals, one dot each.
///
/// Laid out so the thing that matters is visible without reading: a column
/// with two filled dots in it is a night where signals agreed, and a run of
/// such columns is the pattern.
class _NightGrid extends StatelessWidget {
  const _NightGrid({required this.report});

  final StrainReport report;

  static const _labelWidth = 144.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final nights = report.nights.reversed.toList();

    _DotState stateOf(NightAssessment night, BodySignal signal) {
      final reading = night.reading(signal);
      if (reading == null) return _DotState.missing;
      if (night.setAside.contains(signal)) return _DotState.setAside;
      return reading.isOff ? _DotState.off : _DotState.within;
    }

    Widget row(String label, List<Widget> cells, {String? semantics}) {
      return Semantics(
        label: semantics,
        excludeSemantics: semantics != null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: _labelWidth,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              for (final cell in cells) Expanded(child: Center(child: cell)),
            ],
          ),
        ),
      );
    }

    return DrawIn(
      duration: Motion.cascade,
      curve: Curves.linear,
      builder: (context, progress) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final signal in BodySignal.values)
            row(
              signal.title,
              [
                for (final (index, night) in nights.indexed)
                  Transform.scale(
                    scale: Motion.stagger(progress, index, nights.length),
                    child: _Dot(state: stateOf(night, signal)),
                  ),
              ],
              semantics:
                  '${signal.title}: off your usual on '
                  '${nights.where((n) => stateOf(n, signal) == _DotState.off).length} '
                  'of ${nights.length} nights.',
            ),
          const SizedBox(height: 4),
          Divider(height: 1, thickness: 1, color: colors.line),
          row(
            '',
            [
              for (final night in nights)
                Column(
                  children: [
                    Text(
                      Format.weekday(night.date).substring(0, 1),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: AppTheme.chartLabelSize,
                        color: colors.inkFaint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Marks the nights the watch called strained, so the run
                    // reads as a bar under the columns that make it.
                    Container(
                      width: 16,
                      height: 3,
                      decoration: BoxDecoration(
                        color: night.isStrained
                            ? colors.alert
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
            ],
            semantics:
                '${report.strainedNights} of ${nights.length} nights '
                'strained.',
          ),
          const SizedBox(height: 12),
          Text(
            'A filled dot was off your usual. A red bar means temperature and heart readings moved together. Oxygen isn’t counted.',
            style: theme.textTheme.bodySmall?.copyWith(color: colors.inkFaint),
          ),
        ],
      ),
    );
  }
}

enum _DotState { missing, setAside, within, off }

class _Dot extends StatelessWidget {
  const _Dot({required this.state});

  final _DotState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const size = 12.0;

    return switch (state) {
      _DotState.missing => Container(width: 8, height: 2, color: colors.line),
      _DotState.off => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: colors.alert,
          shape: BoxShape.circle,
          boxShadow: glowShadow(context, colors.alert),
        ),
      ),
      _DotState.within || _DotState.setAside => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: state == _DotState.within ? colors.inkMuted : colors.line,
            width: 1.5,
          ),
        ),
      ),
    };
  }
}

class _TemperatureWeek extends StatelessWidget {
  const _TemperatureWeek({required this.week});

  final BodyWeek week;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    if (week.temperatureTrend == TemperatureTrend.unknown) {
      return const EmptyState(
        icon: Icons.thermostat_outlined,
        title: 'Not enough temperature this week',
        message:
            'This needs four nights this week, plus a few weeks of history.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (week.temperatureLine != null) ...[
          Text(week.temperatureLine!.text, style: theme.textTheme.bodyLarge),
          const Gap(16),
        ],
        Sparkline(
          values: week.temperatureChanges,
          color: colors.awake,
          baseline: 0,
          height: 64,
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final night in week.nights)
              Text(
                Format.weekday(night).substring(0, 1),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: AppTheme.chartLabelSize,
                  color: colors.inkFaint,
                ),
              ),
          ],
        ),
        const Gap(16),
        FactRow(
          facts: [
            Fact(
              label: 'Week',
              value: _signedDegrees(week.temperatureWeekChange),
              unit: '°C',
            ),
            Fact(
              label: 'Last 3 nights',
              value: _signedDegrees(week.temperatureRecentChange),
              unit: '°C',
            ),
            Fact(
              label: 'Night swing',
              value: week.temperatureRange.thisWeek?.toStringAsFixed(1),
              unit: '°C',
            ),
          ],
        ),
      ],
    );
  }

  static String? _signedDegrees(double? change) => change == null
      ? null
      : '${change >= 0 ? '+' : '−'}${change.abs().toStringAsFixed(2)}';
}

/// The week's other figures, each beside its usual.
class _WeekFacts extends StatelessWidget {
  const _WeekFacts({required this.week});

  final BodyWeek week;

  @override
  Widget build(BuildContext context) {
    String versus(String thisWeek, String? usual) =>
        usual == null ? thisWeek : '$thisWeek · usual $usual';

    String? rounded(double? value, String unit) =>
        value == null ? null : '${value.round()}$unit';

    final rows = <(String, String)>[
      for (final (label, comparison, unit) in [
        ('Resting heart rate', week.restingHeartRate, ' bpm'),
        ('HRV', week.hrv, ' units'),
        ('HRV night-to-night swing', week.hrvSwing, '%'),
        ('Heart rate dip overnight', week.heartRateDip, '%'),
      ])
        if (comparison.thisWeek != null)
          (
            label,
            versus(
              rounded(comparison.thisWeek, unit)!,
              rounded(comparison.usual, unit),
            ),
          ),
      if (week.oxygenDips.thisWeek != null)
        (
          'Hours with oxygen dips',
          versus(
            '${week.oxygenDips.thisWeek!.round()} hours',
            rounded(week.oxygenDips.usual, ' hours'),
          ),
        ),
      if (week.sleep.thisWeek != null)
        (
          'Sleep a night',
          versus(
            Format.duration(week.sleep.thisWeek!.round()),
            week.sleep.usual == null
                ? null
                : Format.duration(week.sleep.usual!.round()),
          ),
        ),
      if (week.bedtimeSpread != null)
        ('Bedtime spread', '±${week.bedtimeSpread!.round()} min'),
      if (week.steps.thisWeek != null)
        (
          'Steps a day',
          versus(
            Format.count(week.steps.thisWeek!.round()),
            week.steps.usual == null
                ? null
                : Format.count(week.steps.usual!.round()),
          ),
        ),
    ];

    if (rows.isEmpty) {
      return const EmptyState(
        icon: Icons.calendar_view_week_outlined,
        title: 'Not enough this week',
        message: 'Weekly figures need at least four nights of data.',
      );
    }
    return FactList(rows: rows);
  }
}

/// What each signal did around past illnesses, learned from marked days.
class _Pattern extends StatelessWidget {
  const _Pattern({required this.signature});

  final IllnessSignature signature;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    if (!signature.isReady) {
      return EmptyState(
        icon: Icons.thermostat_outlined,
        title: signature.episodes == 0
            ? 'Nothing to learn from yet'
            : 'One illness marked so far',
        message:
            'Mark a day “Feeling unwell” when you’re ill. After two times, you’ll see what changed first. It can’t predict illness.',
      );
    }

    if (signature.leads.isEmpty) {
      return Text(
        'Nothing left your usual range in the ${signature.episodes} illnesses you marked. Your ring may just not show it.',
        style: theme.textTheme.bodyMedium,
      );
    }

    final warning = signature.warning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FactList(
          rows: [
            for (final lead in signature.leads)
              (
                '${lead.signal.title} · ${lead.moved} of '
                    '${signature.episodes} times, ${_when(lead.leadNights)}',
                lead.signal.describe(lead.typicalPeak),
              ),
          ],
        ),
        if (warning != null) ...[
          const Gap(12),
          Text(
            'Your ${warning.signal.label} moved early before. That’s only a few times, so don’t count on it as a warning.',
            style: theme.textTheme.bodySmall?.copyWith(color: colors.inkMuted),
          ),
        ],
      ],
    );
  }

  /// Lead zero is the night that ended on the first day marked: the night
  /// before feeling unwell.
  static String _when(int leadNights) => switch (leadNights) {
    < 0 => 'only after you felt unwell',
    0 => 'the night before you felt unwell',
    _ => '${leadNights + 1} nights before you felt unwell',
  };
}
