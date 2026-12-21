import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/services/trend_engine.dart';

/// One bar per night, from bedtime to waking, so a shift in when someone
/// sleeps shows as a shape rather than as one number among many.
///
/// The nights Trends compares with come first and are dimmed; the recent ones
/// follow under a heading of their own.
class NightMap extends StatefulWidget {
  const NightMap({
    super.key,
    required this.history,
    required this.sleepScores,
    required this.period,
    required this.today,
  });

  final List<DailyMetrics> history;

  /// Sleep scores that could be given, by day.
  final Map<DateTime, int> sleepScores;
  final TrendPeriod period;
  final DateTime today;

  @override
  State<NightMap> createState() => _NightMapState();
}

typedef _Night = ({DateTime day, SleepSession? sleep, int? score});

class _NightMapState extends State<NightMap> {
  int? _selected;

  /// Keeps the chart one height whatever the period, within these limits.
  static const _chartHeight = 360.0;
  static const _minimumRow = 4.0;
  static const _maximumRow = 12.0;
  static const _dateGutter = 48.0;

  /// The span always shown, in minutes from 18:00: 21:00 to noon.
  static const _earliestStart = 3 * 60;
  static const _latestEnd = 18 * 60;
  static const _gridStep = 3 * 60;

  @override
  void didUpdateWidget(NightMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) _selected = null;
  }

  List<_Night> get _nights {
    final byDay = {
      for (final day in widget.history) startOfDay(day.date): day.sleep,
    };
    final today = widget.today;
    return [
      for (var ago = widget.period.historyDays - 1; ago >= 0; ago--)
        () {
          final day = DateTime(today.year, today.month, today.day - ago);
          final sleep = byDay[day];
          return (
            day: day,
            sleep: sleep != null && sleep.isUsable ? sleep : null,
            score: widget.sleepScores[day],
          );
        }(),
    ];
  }

  /// Minutes from 18:00, the scale bedtime trends already use, so a night
  /// either side of midnight stays continuous.
  static int _bedOf(SleepSession sleep) {
    final shifted = sleep.bedtime.hour * 60 + sleep.bedtime.minute - 18 * 60;
    return shifted < -6 * 60 ? shifted + 24 * 60 : shifted;
  }

  /// Minutes between time labels: every grid line, or every other one and so
  /// on where long nights or large text would run them together.
  static int _labelStep(double minutesPerPixel, double labelSize) {
    // "00:00" is about three times as wide as its size, plus room between.
    final needed = labelSize * 3.6 * minutesPerPixel;
    var step = _gridStep;
    while (step < needed) {
      step *= 2;
    }
    return step;
  }

  static String _capitalized(String label) =>
      label[0].toUpperCase() + label.substring(1);

  Color _colorOf(int? score, AppColors colors) => switch (score) {
    // Quieter than any score, so a missing one never reads as a fourth band.
    null => Color.lerp(colors.inkFaint, colors.surface, .4)!,
    >= 85 => colors.deep,
    >= 70 => colors.rem,
    _ => colors.awake,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final nights = _nights;
    final recorded = [
      for (var i = 0; i < nights.length; i++)
        if (nights[i].sleep != null) i,
    ];

    var start = _earliestStart;
    var end = _latestEnd;
    for (final i in recorded) {
      final sleep = nights[i].sleep!;
      final bed = _bedOf(sleep);
      start = math.min(start, bed);
      end = math.max(end, bed + sleep.inBedMinutes);
    }
    start = (start / _gridStep).floor() * _gridStep;
    end = (end / _gridStep).ceil() * _gridStep;

    final rowHeight = (_chartHeight / nights.length).clamp(
      _minimumRow,
      _maximumRow,
    );
    final referenceNights = widget.period.referenceDays;
    final labelStyle =
        theme.textTheme.labelSmall?.copyWith(color: colors.inkMuted) ??
        TextStyle(color: colors.inkMuted, fontSize: 11);
    final textScaler = MediaQuery.textScalerOf(context);
    final labelSize = textScaler.scale(labelStyle.fontSize ?? 11);
    final headingHeight = labelSize + 12;
    final layout = _NightMapLayout(
      nights: nights.length,
      referenceNights: referenceNights,
      rowHeight: rowHeight,
      headingHeight: headingHeight,
    );
    final selected = _selected ?? (recorded.isEmpty ? null : recorded.last);
    final night = selected == null ? null : nights[selected];

    void select(int index) {
      final clamped = index.clamp(0, nights.length - 1);
      if (clamped == selected) return;
      Haptics.tap();
      setState(() => _selected = clamped);
    }

    int? step(int direction) {
      if (selected == null) return null;
      for (
        var i = selected + direction;
        i >= 0 && i < nights.length;
        i += direction
      ) {
        if (nights[i].sleep != null) return i;
      }
      return null;
    }

    final previous = step(-1);
    final next = step(1);
    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Night map', style: theme.textTheme.titleMedium),
          const Gap(4),
          Text(
            'Bedtime to waking, coloured by sleep score',
            style: theme.textTheme.bodySmall,
          ),
          const Gap(12),
          if (recorded.isEmpty)
            Text(
              'No nights recorded in this period yet.',
              style: theme.textTheme.bodyMedium,
            )
          else ...[
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _Key(color: _colorOf(85, colors), label: '85+'),
                _Key(color: _colorOf(70, colors), label: '70–84'),
                _Key(color: _colorOf(0, colors), label: 'Under 70'),
                if (recorded.any((i) => nights[i].score == null))
                  _Key(color: _colorOf(null, colors), label: 'No score'),
              ],
            ),
            const Gap(16),
            Padding(
              padding: const EdgeInsets.only(left: _dateGutter),
              child: LayoutBuilder(
                builder: (context, constraints) => SizedBox(
                  height: labelSize + 5,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (
                        var minute = start;
                        minute < end;
                        minute += _labelStep(
                          (end - start) / constraints.maxWidth,
                          labelSize,
                        )
                      )
                        Positioned(
                          left:
                              (minute - start) /
                              (end - start) *
                              constraints.maxWidth,
                          child: FractionalTranslation(
                            translation: const Offset(-.5, 0),
                            child: Text(
                              Format.clockTime((minute + 18 * 60) % (24 * 60)),
                              style: labelStyle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const Gap(4),
            Semantics(
              label:
                  'Night map of ${recorded.length} recorded nights. '
                  'Use the buttons below to step through them.',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) =>
                    select(layout.rowAt(details.localPosition.dy)),
                onLongPressMoveUpdate: (details) =>
                    select(layout.rowAt(details.localPosition.dy)),
                child: CustomPaint(
                  size: Size(double.infinity, layout.height),
                  painter: _NightMapPainter(
                    bars: [
                      for (final night in nights)
                        night.sleep == null
                            ? null
                            : (
                                from: _bedOf(night.sleep!),
                                to:
                                    _bedOf(night.sleep!) +
                                    night.sleep!.inBedMinutes,
                                color: _colorOf(night.score, colors),
                              ),
                    ],
                    dates: [for (final night in nights) night.day],
                    start: start,
                    end: end,
                    gridStep: _gridStep,
                    layout: layout,
                    referenceLabel: _capitalized(widget.period.referenceLabel),
                    recentLabel: 'Last ${widget.period.recentDays} days',
                    selected: selected,
                    colors: colors,
                    labelStyle: labelStyle,
                    textScaler: textScaler,
                    gutter: _dateGutter,
                  ),
                ),
              ),
            ),
            if (night != null) ...[
              const Gap(16),
              _NightDetail(
                night: night,
                onPrevious: previous == null ? null : () => select(previous),
                onNext: next == null ? null : () => select(next),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _NightDetail extends StatelessWidget {
  const _NightDetail({
    required this.night,
    required this.onPrevious,
    required this.onNext,
  });

  final _Night night;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final sleep = night.sleep;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Format.weekdayDate(night.day),
                    style: theme.textTheme.bodySmall,
                  ),
                  const Gap(2),
                  Text(
                    sleep == null
                        ? 'No record'
                        : '${Format.time(sleep.bedtime)} – '
                              '${Format.time(sleep.wakeTime)}',
                    style: theme.textTheme.titleSmall,
                  ),
                  if (sleep != null) ...[
                    const Gap(2),
                    Text(
                      '${Format.duration(sleep.asleepMinutes)} asleep'
                      '${night.score == null ? '' : ' · score ${night.score}'}',
                      style: theme.textTheme.bodySmall,
                    ),
                    TextButton(
                      style: AppTheme.inlineAction,
                      onPressed: () =>
                          context.push(AppRoutes.sleep(sleep.night)),
                      child: const Text('Open night'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Earlier night',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          IconButton(
            tooltip: 'Later night',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

/// Where each night's row falls, with a heading above each stretch of nights.
class _NightMapLayout {
  const _NightMapLayout({
    required this.nights,
    required this.referenceNights,
    required this.rowHeight,
    required this.headingHeight,
  });

  final int nights;
  final int referenceNights;
  final double rowHeight;
  final double headingHeight;

  double get height => nights * rowHeight + 2 * headingHeight;

  /// Top of the heading over the recent nights.
  double get recentTop => headingHeight + referenceNights * rowHeight;

  double topOf(int row) =>
      row * rowHeight + headingHeight * (row < referenceNights ? 1 : 2);

  /// The row at [y]. A heading counts as the first night under it.
  int rowAt(double y) => y < recentTop
      ? math.max(0, ((y - headingHeight) / rowHeight).floor())
      : math.max(
          referenceNights,
          ((y - 2 * headingHeight) / rowHeight).floor(),
        );

  @override
  bool operator ==(Object other) =>
      other is _NightMapLayout &&
      other.nights == nights &&
      other.referenceNights == referenceNights &&
      other.rowHeight == rowHeight &&
      other.headingHeight == headingHeight;

  @override
  int get hashCode =>
      Object.hash(nights, referenceNights, rowHeight, headingHeight);
}

typedef _Bar = ({int from, int to, Color color});

class _NightMapPainter extends CustomPainter {
  _NightMapPainter({
    required this.bars,
    required this.dates,
    required this.start,
    required this.end,
    required this.gridStep,
    required this.layout,
    required this.referenceLabel,
    required this.recentLabel,
    required this.selected,
    required this.colors,
    required this.labelStyle,
    required this.textScaler,
    required this.gutter,
  });

  final List<_Bar?> bars;
  final List<DateTime> dates;
  final int start;
  final int end;
  final int gridStep;
  final _NightMapLayout layout;
  final String referenceLabel;
  final String recentLabel;
  final int? selected;
  final AppColors colors;
  final TextStyle labelStyle;
  final TextScaler textScaler;
  final double gutter;

  /// A date every week, counted back from today, so the latest is labelled.
  static const _dateEvery = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final rowHeight = layout.rowHeight;
    final width = size.width - gutter;
    double xOf(int minute) => gutter + (minute - start) / (end - start) * width;

    final selectedRow = selected;
    if (selectedRow != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            0,
            layout.topOf(selectedRow),
            size.width,
            math.max(rowHeight, 4),
          ),
          const Radius.circular(3),
        ),
        Paint()..color = colors.surfaceRaised,
      );
    }

    final grid = Paint()
      ..color = colors.line
      ..strokeWidth = 1;
    for (var minute = start; minute <= end; minute += gridStep) {
      final x = xOf(minute);
      canvas
        ..drawLine(
          Offset(x, layout.headingHeight),
          Offset(x, layout.recentTop),
          grid,
        )
        ..drawLine(
          Offset(x, layout.recentTop + layout.headingHeight),
          Offset(x, size.height),
          grid,
        );
    }

    final barHeight = math.max(3.0, rowHeight * .7);
    for (var i = 0; i < bars.length; i++) {
      final bar = bars[i];
      if (bar == null) continue;
      final top = layout.topOf(i) + (rowHeight - barHeight) / 2;
      final dimmed = i < layout.referenceNights && i != selected;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(xOf(bar.from), top, xOf(bar.to), top + barHeight),
          Radius.circular(barHeight / 2),
        ),
        Paint()..color = bar.color.withValues(alpha: dimmed ? .4 : 1),
      );
    }

    for (var i = 0; i < dates.length; i++) {
      final ago = dates.length - 1 - i;
      if (ago % _dateEvery != 0) continue;
      final painter = TextPainter(
        text: TextSpan(text: Format.dayMonth(dates[i]), style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: gutter - 6);
      final y = layout.topOf(i) + (rowHeight - painter.height) / 2;
      painter.paint(
        canvas,
        Offset(0, y.clamp(0, size.height - painter.height)),
      );
    }

    _paintHeading(canvas, referenceLabel, 0, size.width);
    _paintHeading(canvas, recentLabel, layout.recentTop, size.width);
  }

  void _paintHeading(Canvas canvas, String label, double top, double width) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: labelStyle.copyWith(
          color: colors.ink,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: width);
    final middle = top + layout.headingHeight / 2;
    painter.paint(canvas, Offset(0, middle - painter.height / 2));
    canvas.drawLine(
      Offset(painter.width + 8, middle),
      Offset(width, middle),
      Paint()
        ..color = colors.lineStrong
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_NightMapPainter old) =>
      old.bars != bars ||
      old.selected != selected ||
      old.layout != layout ||
      old.textScaler != textScaler ||
      old.colors != colors ||
      old.start != start ||
      old.end != end;
}
