import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/routine_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/data_status.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/draw_in.dart';
import 'package:ring_companion/core/widgets/glow.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/hero_figure.dart';
import 'package:ring_companion/domain/services/sleep_debt_service.dart';
import 'package:ring_companion/features/sleep/sleep_bar_chart.dart';
import 'package:ring_companion/features/sleep/sleep_debt_card.dart';

/// What is owed, which nights caused it, and how to pay it back.
class SleepDebtScreen extends ConsumerWidget {
  const SleepDebtScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debtState = ref.watch(sleepDebtProvider);
    final debt = debtState.value;

    return DetailScreen(
      title: 'Sleep debt',
      children: [
        DataStatus(
          value: debtState,
          onRetry: () => ref.invalidate(sleepHistoryProvider),
          label: 'sleep debt',
        ),
        if (debt != null)
          if (debt.isReady) ...[
            _Balance(debt: debt),
            const Gap(12),
            _Repayment(debt: debt),
            const Gap(12),
            _Ledger(debt: debt),
            const Gap(12),
            _Trend(goalMinutes: debt.goalMinutes),
            const Gap(20),
            const _Method(),
          ] else ...[
            EmptyState(
              icon: Icons.bedtime_outlined,
              title: SleepDebtBadge.learning(debt),
              message:
                  'Sleep debt needs ${SleepDebtService.minimumDays} full nights out of the past ${SleepDebtService.windowDays}. Wear the ring to bed and sync in the morning.',
            ),
            const Gap(20),
            const _Method(),
          ],
      ],
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance({required this.debt});

  final SleepDebt debt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DashboardPanel(
      accent: context.colors.sleep,
      ambient: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Past ${SleepDebtService.windowDays} nights',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: context.colors.sleep,
                ),
              ),
              SleepDebtBadge(level: debt.level),
            ],
          ),
          const Gap(12),
          SleepDebtFigure(debt: debt, size: HeroFigure.pageSize),
          const Gap(12),
          Text(switch (debt.level) {
            SleepDebtLevel.none => 'You’re caught up with your sleep goal.',
            SleepDebtLevel.low => 'You’re a little behind your sleep goal.',
            SleepDebtLevel.moderate || SleepDebtLevel.high =>
              'Short nights have added up faster than you’ve caught up.',
          }, style: theme.textTheme.bodyLarge),
          const Gap(4),
          Text(
            '${debt.recordedDays} of ${SleepDebtService.windowDays} nights '
            'recorded, against your '
            '${Format.compactDuration(debt.goalMinutes)} goal',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Repayment extends StatelessWidget {
  const _Repayment({required this.debt});

  final SleepDebt debt;

  static const _extraMinutes = 30;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nights = debt.nightsToClear(_extraMinutes);
    return DashboardPanel(
      padding: AppTheme.cardListPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            debt.minutes == 0 ? 'Staying caught up' : 'Paying it back',
            style: theme.textTheme.titleMedium,
          ),
          const Gap(4),
          Text(
            debt.minutes == 0
                ? 'Keep meeting your goal and the balance stays at zero. '
                      'Extra sleep isn’t banked for later.'
                : 'Sleeping '
                      '${Format.compactDuration(debt.goalMinutes + _extraMinutes)} '
                      'would clear this within about $nights '
                      '${nights == 1 ? 'night' : 'nights'}. An earlier bedtime '
                      'helps more than one long lie-in.',
            style: theme.textTheme.bodyMedium,
          ),
          TextButton(
            style: AppTheme.inlineAction,
            onPressed: () => context.push(AppRoutes.schedule),
            child: const Text('Adjust sleep plan'),
          ),
        ],
      ),
    );
  }
}

/// Each night against the goal: what added to the debt and what repaid it.
class _Ledger extends StatelessWidget {
  const _Ledger({required this.debt});

  final SleepDebt debt;

  static String _describe(int? change) => switch (change) {
    null => 'no full recording',
    0 => 'on goal',
    < 0 => '${Format.duration(-change)} short',
    _ => '${Format.duration(change)} extra',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final largest = debt.days
        .map((day) => day.minutesAgainstGoal?.abs() ?? 0)
        .fold(30, math.max);
    // Rounded up to the half hour, so the scale reads as a clean figure.
    final limit = (largest / 30).ceil() * 30;

    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('What changed it', style: theme.textTheme.titleMedium),
          SleepBarChart(
            bars: [
              for (final day in debt.days)
                SleepBar(
                  description:
                      '${Format.weekdayDate(day.date)} · '
                      '${_describe(day.minutesAgainstGoal)}',
                  from: day.minutesAgainstGoal == null ? null : 0,
                  to: day.minutesAgainstGoal?.toDouble(),
                  axisLabel: Format.weekday(day.date)[0],
                  faded: (day.minutesAgainstGoal ?? 0) > 0,
                  onOpen: day.minutesAgainstGoal == null
                      ? null
                      : () => context.push(AppRoutes.sleep(day.date)),
                ),
            ],
            minimum: -limit * 1.1,
            maximum: limit * 1.1,
            lines: [
              (
                value: limit.toDouble(),
                label: '+${Format.compactDuration(limit)}',
                goal: false,
              ),
              (value: 0, label: 'Goal', goal: false),
              (
                value: -limit.toDouble(),
                label: '−${Format.compactDuration(limit)}',
                goal: false,
              ),
            ],
            color: context.colors.sleep,
            hint: 'Each night against your goal',
            openLabel: 'Open night',
            semanticLabel: 'Sleep against your goal, night by night.',
          ),
          const Gap(8),
          Text(
            'Below the line adds debt. Above it pays debt back.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Trend extends ConsumerWidget {
  const _Trend({required this.goalMinutes});

  final int goalMinutes;

  static const _days = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final history = ref.watch(sleepHistoryProvider).value;
    final today = ref.watch(todayDateProvider);
    if (history == null) return const SizedBox.shrink();

    DateTime daysAgo(int days) =>
        DateTime(today.year, today.month, today.day - days);
    final record = history.between(
      daysAgo(_days + SleepDebtService.windowDays),
      today,
    );
    final balances = [
      for (var offset = _days - 1; offset >= 0; offset--)
        const SleepDebtService().measure(
          record,
          endingOn: daysAgo(offset),
          goalMinutes: goalMinutes,
        ),
    ];
    final ready = balances.where((balance) => balance.isReady);
    if (ready.length < 2) return const SizedBox.shrink();
    final peak = ready.map((balance) => balance.minutes).reduce(math.max);

    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Past $_days days', style: theme.textTheme.titleMedium),
          const Gap(4),
          Text(
            'Peaked at ${Format.duration(peak)}',
            style: theme.textTheme.bodySmall,
          ),
          const Gap(16),
          Semantics(
            label:
                'Sleep debt over the past $_days days, peaking at '
                '${Format.duration(peak)}.',
            child: DrawIn(
              builder: (context, progress) => CustomPaint(
                size: const Size(double.infinity, 120),
                painter: _TrendPainter(
                  balances: [
                    for (final balance in balances)
                      balance.isReady ? balance.minutes : null,
                  ],
                  peak: peak,
                  progress: progress,
                  colors: context.colors,
                  glow: context.glow,
                  labelStyle: theme.textTheme.bodySmall!.copyWith(
                    fontSize: AppTheme.chartLabelSize,
                  ),
                  scaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.3),
                ),
              ),
            ),
          ),
          const Gap(8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                Format.dayMonth(daysAgo(_days - 1)),
                style: theme.textTheme.bodySmall,
              ),
              Text('Today', style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

/// The balance as a line, with the levels it is judged against.
class _TrendPainter extends CustomPainter {
  const _TrendPainter({
    required this.balances,
    required this.peak,
    required this.progress,
    required this.colors,
    required this.glow,
    required this.labelStyle,
    required this.scaler,
  });

  /// Oldest first. Null where too few nights were recorded to say.
  final List<int?> balances;
  final int peak;
  final double progress;
  final AppColors colors;
  final double glow;
  final TextStyle labelStyle;
  final TextScaler scaler;

  static const _gutter = 28.0;
  static const _guides = [
    SleepDebtLevel.moderateFrom,
    SleepDebtLevel.highAbove,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width - _gutter;
    final maximum = math.max(peak, SleepDebtLevel.highAbove) * 1.1;
    double yFor(int minutes) => size.height * (1 - minutes / maximum);
    double xFor(int index) => index / (balances.length - 1) * width;

    for (final minutes in [0, ..._guides]) {
      final y = yFor(minutes);
      canvas.drawLine(
        Offset(0, y),
        Offset(width, y),
        Paint()..color = colors.line,
      );
      if (minutes == 0) continue;
      final label = TextPainter(
        text: TextSpan(
          text: Format.compactDuration(minutes),
          style: labelStyle.copyWith(color: colors.inkFaint),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      label.paint(canvas, Offset(width + 8, y - label.height / 2));
      label.dispose();
    }

    final line = Path();
    for (var i = 0; i < balances.length; i++) {
      final minutes = balances[i];
      if (minutes == null) continue;
      // A gap in the record breaks the line rather than being guessed across.
      i == 0 || balances[i - 1] == null
          ? line.moveTo(xFor(i), yFor(minutes))
          : line.lineTo(xFor(i), yFor(minutes));
    }
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, -4, width * progress, size.height + 4))
      ..drawPath(
        line,
        glowPaint(colors.sleep, glow)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = colors.sleep,
      )
      ..restore();
    if (balances.last case final latest?) {
      paintGlowPoint(
        canvas,
        Offset(width, yFor(latest)),
        colors.sleep,
        glow,
        progress: progress,
        radius: 4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.progress != progress ||
      old.balances != balances ||
      old.colors != colors ||
      old.glow != glow ||
      old.scaler != scaler;
}

class _Method extends StatelessWidget {
  const _Method();

  @override
  Widget build(BuildContext context) => Text(
    'Based on the goal you chose, not a medical measure of how much sleep you need. Nights without a full recording aren’t counted.',
    style: Theme.of(context).textTheme.bodySmall,
  );
}
