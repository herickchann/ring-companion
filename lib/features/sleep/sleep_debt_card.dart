import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/domain/services/sleep_debt_service.dart';

/// The balance in one line, opening the page that explains it.
class SleepDebtCard extends ConsumerWidget {
  const SleepDebtCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final debt = ref.watch(sleepDebtProvider).value;
    if (debt == null) return const SizedBox.shrink();

    return Semantics(
      button: true,
      child: GlassSurface(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => context.push(AppRoutes.sleepDebt),
            child: Padding(
              padding: AppTheme.cardPadding,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Sleep debt',
                              style: theme.textTheme.titleMedium,
                            ),
                            if (debt.isReady) SleepDebtBadge(level: debt.level),
                          ],
                        ),
                        const Gap(8),
                        if (debt.isReady) ...[
                          SleepDebtFigure(debt: debt, size: 28),
                          const Gap(4),
                        ],
                        Text(
                          debt.isReady
                              ? 'Over the past ${SleepDebtService.windowDays} nights'
                              : SleepDebtBadge.learning(debt),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: context.colors.inkMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SleepDebtFigure extends StatelessWidget {
  const SleepDebtFigure({super.key, required this.debt, required this.size});

  final SleepDebt debt;
  final double size;

  /// Zero is a reading here, not a missing one, so it is not drawn as a dash.
  @override
  Widget build(BuildContext context) => debt.minutes == 0
      ? HeroFigure(parts: const [FigurePart('0', 'm', true)], size: size)
      : HeroFigure.duration(debt.minutes, size: size);
}

class SleepDebtBadge extends StatelessWidget {
  const SleepDebtBadge({super.key, required this.level});

  final SleepDebtLevel level;

  /// What to say until enough nights are in to give a balance.
  static String learning(SleepDebt debt) {
    final needed = SleepDebtService.minimumDays - debt.recordedDays;
    return '$needed more recorded ${needed == 1 ? 'night' : 'nights'} needed';
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.surfaceRaised,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        level.label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: context.colors.ink,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}
