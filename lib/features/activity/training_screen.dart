import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/fact_row.dart';
import 'package:ring_companion/core/widgets/more_details.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/workout_icon.dart';
import 'package:ring_companion/domain/models/exercise_reference.dart';
import 'package:ring_companion/domain/services/heart_rate_profile.dart';
import 'package:ring_companion/domain/services/workout_classifier.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the app has learned about this wearer, and how it knows.
///
/// A system that gets better with use has to be able to show that it has, or
/// it is only asking for effort on faith. So the headline is a measured
/// result: each labelled session is held out in turn and the rest are asked to
/// name it, and that score is set beside what the published reference alone
/// would have managed. The gap between the two is what the wearer's own
/// labelling has bought.
class TrainingScreen extends ConsumerWidget {
  const TrainingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final reportState = ref.watch(learningReportProvider);
    final report = reportState.value;
    final profile = ref.watch(heartRateProfileProvider).value;
    final recent = ref.watch(recentWorkoutsProvider).value ?? const [];

    final labelled = report?.labelled ?? 0;

    return DetailScreen(
      title: 'Training profile',
      children: [
        DataStatus(
          value: reportState,
          label: 'training profile',
          onRetry: () => ref.invalidate(learningReportProvider),
        ),
        if (reportState.hasValue) ...[
          Text(
            labelled == 0
                ? 'Not learning yet'
                : '$labelled ${labelled == 1 ? 'session' : 'sessions'} learned',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          _LearningNote(report: report),
          const Gap(24),
          if (report != null && report.kinds.isNotEmpty) ...[
            const SectionHeader('Your activities'),
            _Activities(report: report, sessions: recent),
            const Gap.section(),
          ],
          if (profile != null) ...[
            const SectionHeader(
              'Your heart',
              subtitle: 'What every session is measured against.',
            ),
            _Heart(profile: profile),
            const Gap.section(),
          ],
          MoreDetails(
            summary: 'Where the starting values come from',
            children: [
              Text(
                'Until you label a few sessions, activities are matched using published figures for heart rate, step rate and steadiness. Your own sessions gradually take over.',
                style: theme.textTheme.bodySmall,
              ),
              const Gap(16),
              for (final source in ExerciseReferences.sources) ...[
                Text(source.used, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  source.site == null
                      ? source.citation
                      : '${source.citation} · ${source.site}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.inkMuted,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                'Some starting values, like how steady each activity is, are our own estimates. Your sessions replace those first.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _LearningNote extends StatelessWidget {
  const _LearningNote({required this.report});

  final LearningReport? report;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final report = this.report;

    if (report == null || report.labelled == 0) {
      return Notice(
        message:
            'Label a few sessions and it’ll start recognising yours. Until then it goes by typical figures.',
        accent: colors.inkMuted,
        icon: Icons.school_outlined,
      );
    }

    final accuracy = report.accuracy;
    if (accuracy == null) {
      return Notice(
        message:
            '${report.labelled} labelled so far. It takes about six, across two kinds of activity, to see how well it knows you.',
        accent: colors.awake,
        icon: Icons.trending_up,
      );
    }

    final preset = report.presetAccuracy;
    final gain = preset == null ? null : accuracy - preset;
    return Notice(
      message:
          'It gets your sessions right ${_percent(accuracy)} of the time.'
          '${gain != null && gain > 0.02 ? ' Your labels added ${_percent(gain)}.' : ''}',
      accent: colors.deep,
      icon: Icons.insights_outlined,
      emphasis: true,
    );
  }

  static String _percent(double value) => '${(value * 100).round()}%';
}

class _Activities extends StatelessWidget {
  const _Activities({required this.report, required this.sessions});

  final LearningReport report;
  final List<DetectedWorkout> sessions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    final kinds = report.kinds.keys.toList()
      ..sort(
        (a, b) =>
            report.kinds[b]!.sessions.compareTo(report.kinds[a]!.sessions),
      );

    return Column(
      children: [
        for (var i = 0; i < kinds.length; i++) ...[
          if (i > 0) const Rule(indent: 48),
          Builder(
            builder: (context) {
              final kind = kinds[i];
              final learning = report.kinds[kind]!;
              final mine = [
                for (final s in sessions)
                  if (s.confirmed && s.kind == kind) s,
              ];
              final heart = [
                for (final s in mine)
                  if (s.averageHeartRate != null) s.averageHeartRate!,
              ];
              final minutes = mine.isEmpty
                  ? null
                  : mine.fold<int>(0, (a, s) => a + s.duration.inMinutes) ~/
                        mine.length;

              final detail = <String>[
                if (minutes != null) 'usually ${Format.duration(minutes)}',
                if (heart.isNotEmpty)
                  'avg ${(heart.reduce((a, b) => a + b) / heart.length).round()} bpm',
              ];

              return Padding(
                padding: AppTheme.rowPadding,
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colors.activity.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(kind.icon, size: 18, color: colors.activity),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(kind.label, style: theme.textTheme.titleMedium),
                          if (detail.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              detail.join(' · '),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${learning.sessions}',
                          style: AppTheme.numeral(theme.textTheme.titleMedium),
                        ),
                        Text(
                          learning.recognised == null
                              ? (learning.sessions == 1
                                    ? 'session'
                                    : 'sessions')
                              : '${(learning.recognised! * 100).round()}% known',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _Heart extends StatelessWidget {
  const _Heart({required this.profile});

  final HeartRateProfile profile;

  /// The heart rate at which [intensity] of the reserve is used.
  int _at(double intensity) =>
      (profile.awakeRestingBpm + intensity * profile.reserve).round();

  @override
  Widget build(BuildContext context) {
    // The qualifier goes in the label, which wraps as prose; the value stays a
    // figure on one line.
    return FactList(
      rows: [
        (
          profile.restingIsAssumed ? 'Resting (assumed for now)' : 'Resting',
          '${profile.restingBpm.round()} bpm',
        ),
        (
          profile.maxIsObserved
              ? 'Maximum (from your hardest sessions)'
              : 'Maximum (from your age)',
          '${profile.maxBpm.round()} bpm',
        ),
        ('Moderate effort from', '${_at(0.40)} bpm'),
        ('Vigorous effort from', '${_at(0.60)} bpm'),
        (
          'Rough fitness (an estimate)',
          '${profile.estimatedVo2Max.round()} ml/kg/min',
        ),
      ],
    );
  }
}
