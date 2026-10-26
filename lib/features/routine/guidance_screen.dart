import 'package:ring_companion/core/widgets/page_heading.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/features/routine/movement_controls.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/features/home/readiness_card.dart';
import 'package:ring_companion/features/routine/insight_card.dart';

/// Interpretation and planning, kept separate from Today's measurements.
class GuidanceScreen extends ConsumerWidget {
  const GuidanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayDateProvider);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final scores = ref.watch(scoresProvider(today));
    final readiness = scores.value
        ?.where((score) => score.kind == ScoreKind.readiness)
        .firstOrNull;
    final insight = ref.watch(dailyInsightProvider);

    return AppScreen(
      title: 'Guidance',
      showHeader: false,
      slivers: [
        ScreenContent(
          children: [
            const PageHeading('Guidance', subtitle: 'Your next small step'),
            if (!status.isPaired)
              EmptyState(
                icon: Icons.add_circle_outline,
                title: 'Build your personal guidance',
                message:
                    'Pair your ring to use sleep and recovery readings. You can set up your routines below.',
                action: FilledButton.tonal(
                  onPressed: () => context.push(AppRoutes.pairing),
                  child: const Text('Pair a ring'),
                ),
              )
            else ...[
              DataStatus(
                value: scores,
                label: 'readiness',
                onRetry: () => ref.invalidate(scoresProvider(today)),
              ),
              if (scores.hasValue)
                ReadinessCard(
                  score:
                      readiness ??
                      DailyScore.unavailable(
                        kind: ScoreKind.readiness,
                        date: today,
                        availability: ScoreAvailability.noData,
                      ),
                ),
              DataStatus(
                value: insight,
                label: 'suggestions',
                onRetry: () => ref.invalidate(dailyInsightProvider),
              ),
              const InsightCard(),
              if (insight.hasValue && insight.value == null) ...[
                const Gap(12),
                Text(
                  'No new suggestion right now. Your readings are on Today, '
                  'and your plans are always here.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ],
            const Gap(12),
            DashboardPanel(
              accent: context.colors.sleep,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your routines',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Gap(4),
                  SettingRow(
                    icon: Icons.bedtime_outlined,
                    title: 'Sleep plan',
                    subtitle: 'Wake time, sleep goal and bedtime',
                    onTap: () => context.push(AppRoutes.schedule),
                  ),
                  const Rule(),
                  SettingRow(
                    icon: Icons.edit_note,
                    title: 'Habits and caffeine',
                    subtitle: 'Journal, caffeine estimates and breathing',
                    onTap: () => context.push(AppRoutes.habits),
                  ),
                  const Rule(),
                  SettingRow(
                    icon: Icons.science_outlined,
                    title: 'Personal experiments',
                    subtitle: 'Try a habit and review changes over time',
                    onTap: () => context.push(AppRoutes.experiments),
                  ),
                ],
              ),
            ),
            const Gap(12),
            DashboardDisclosure(
              title: 'Movement goals',
              icon: Icons.directions_walk_rounded,
              subtitle: 'Daily step target and rest mode',
              accent: context.colors.activity,
              child: const MovementControls(),
            ),
            const Gap(12),
            DashboardPanel(
              accent: context.colors.readiness,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: SettingRow(
                icon: Icons.monitor_heart_outlined,
                title: 'Recovery signals',
                subtitle: 'Recent nights against your usual range',
                onTap: () => context.push(AppRoutes.body),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
