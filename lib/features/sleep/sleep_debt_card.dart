import 'package:flutter/material.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/domain/services/sleep_debt_service.dart';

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
