import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/ring_glyph.dart';
import 'package:ring_companion/domain/models/battery_report.dart';
import 'package:ring_companion/domain/models/ring_status.dart';

/// Today's title, date and ring controls share one quiet, pinned header.
class TodayHeader extends StatelessWidget {
  const TodayHeader({
    super.key,
    required this.date,
    required this.status,
    required this.battery,
    required this.onCustomize,
  });

  final DateTime date;
  final RingStatus status;
  final BatteryReport battery;
  final VoidCallback onCustomize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.headlineSmall!.copyWith(
      fontSize: 28,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.9,
      height: 1.1,
    );
    final dateStyle = theme.textTheme.bodySmall!;
    final pillStyle = theme.textTheme.bodySmall!.copyWith(
      fontWeight: FontWeight.w500,
      height: 1.2,
    );
    final dateLabel = '${Format.weekday(date)}, ${Format.dayMonth(date)}';
    final label = _ringLabel(status, battery);
    final textScaler = MediaQuery.textScalerOf(context);
    Size measure(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      final size = painter.size;
      painter.dispose();
      return size;
    }

    final titleSize = measure('Today', titleStyle);
    final dateSize = measure(dateLabel, dateStyle);
    final labelSize = measure(label, pillStyle);
    final pillWidth = labelSize.width + 47;
    final pillHeight = math.max(44.0, labelSize.height + 20);
    final title = Text('Today', style: titleStyle);
    final dateText = Tooltip(
      message: Format.longDate(date),
      child: Text(dateLabel, style: dateStyle),
    );
    final menu = PopupMenuButton<_HeaderAction>(
      tooltip: 'More options',
      icon: const Icon(Icons.more_horiz_rounded, size: 20),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      onSelected: (action) {
        Haptics.tap();
        switch (action) {
          case _HeaderAction.customize:
            onCustomize();
          case _HeaderAction.settings:
            context.go(AppRoutes.ring);
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: _HeaderAction.customize,
          child: Text('Customize Today'),
        ),
        PopupMenuItem(
          value: _HeaderAction.settings,
          child: Text('App settings'),
        ),
      ],
    );
    final pill = _RingStatusButton(
      status: status,
      battery: battery,
      style: pillStyle,
    );

    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final safePadding = MediaQuery.paddingOf(context);
        final available =
            constraints.crossAxisExtent -
            safePadding.horizontal -
            AppTheme.gutter * 2;
        final stacked =
            math.max(titleSize.width, dateSize.width) + pillWidth + 48 + 12 >
            available;
        final separateDate =
            stacked && dateSize.width + pillWidth + 12 > available;
        final height =
            32.0 +
            (stacked
                ? math.max(titleSize.height, 48.0) +
                      6 +
                      (separateDate
                          ? dateSize.height + 8 + pillHeight
                          : math.max(dateSize.height, pillHeight))
                : math.max(
                    titleSize.height + 6 + dateSize.height,
                    math.max(pillHeight, 48.0),
                  ));

        return SliverAppBar(
          pinned: true,
          automaticallyImplyLeading: false,
          toolbarHeight: height,
          collapsedHeight: height,
          expandedHeight: height,
          flexibleSpace: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.gutter,
                vertical: 16,
              ),
              child: stacked
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(child: title),
                            menu,
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (separateDate) ...[
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: dateText,
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: pill,
                          ),
                        ] else
                          Row(
                            children: [
                              Expanded(child: dateText),
                              const SizedBox(width: 12),
                              pill,
                            ],
                          ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              title,
                              const SizedBox(height: 6),
                              dateText,
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        pill,
                        const SizedBox(width: 6),
                        menu,
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

enum _HeaderAction { customize, settings }

String _ringLabel(RingStatus status, BatteryReport battery) {
  if (!status.isPaired) return 'Pair ring';
  if (status.isSearching) return 'Connecting';
  if (!status.isConnected) return 'Offline';
  if (status.sync.isRunning) return 'Syncing';
  if (status.errorMessage != null || status.sync.error != null) {
    return 'Sync issue';
  }
  return battery.level == null ? 'Connected' : '${battery.level}%';
}

class _RingStatusButton extends StatefulWidget {
  const _RingStatusButton({
    required this.status,
    required this.battery,
    required this.style,
  });

  final RingStatus status;
  final BatteryReport battery;
  final TextStyle style;

  @override
  State<_RingStatusButton> createState() => _RingStatusButtonState();
}

class _RingStatusButtonState extends State<_RingStatusButton>
    with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    duration: Motion.loadingBreath,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(covariant _RingStatusButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotion();
  }

  void _syncMotion() {
    final working = widget.status.isSearching || widget.status.sync.isRunning;
    if (working &&
        !Motion.reduced(context) &&
        TickerMode.valuesOf(context).enabled) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    } else {
      _breath.stop();
      _breath.value = 1;
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    final battery = widget.battery;
    final colors = context.colors;
    final label = _ringLabel(status, battery);
    final error = status.errorMessage != null || status.sync.error != null;
    final color =
        !status.isConnected && status.isPaired && !status.isSearching ||
            error ||
            battery.trend == BatteryTrend.falling && battery.needsAttention
        ? colors.alert
        : colors.inkMuted;
    final semantics =
        status.isConnected &&
            battery.level != null &&
            !status.sync.isRunning &&
            !error
        ? 'Ring connected. Reported battery ${battery.level} percent. '
              'Open ring status.'
        : '$label. Open ring status.';

    void openStatus() {
      Haptics.tap();
      if (!status.isPaired) {
        context.push(AppRoutes.pairing);
        return;
      }
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => const _RingStatusSheet(),
      );
    }

    return Semantics(
      button: true,
      liveRegion: true,
      label: semantics,
      excludeSemantics: true,
      onTap: openStatus,
      child: Tooltip(
        message: 'Ring status',
        child: Material(
          color: colors.surfaceRaised,
          borderRadius: BorderRadius.circular(28),
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: openStatus,
            excludeFromSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FadeTransition(
                      opacity: _breath.drive(Tween(begin: 0.35, end: 1.0)),
                      child: IconTheme(
                        data: IconThemeData(color: color, size: 16),
                        child: RingGlyph(
                          RingGlyphKind.ring,
                          selected: status.isConnected || status.isSearching,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(label, style: widget.style.copyWith(color: color)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingStatusSheet extends ConsumerWidget {
  const _RingStatusSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(minuteClockProvider);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final battery =
        ref.watch(batteryReportProvider).value ?? const BatteryReport();
    final syncTimes =
        ref
            .watch(syncStatesProvider)
            .value
            ?.values
            .whereType<DateTime>()
            .toList() ??
        [];
    syncTimes.sort();
    final latest = syncTimes.lastOrNull;
    final error = status.errorMessage ?? status.sync.error;
    final theme = Theme.of(context);
    final message = status.isSearching
        ? 'Connecting to your ring. Keep it nearby.'
        : !status.isConnected
        ? 'Your ring is offline. Saved readings are available.'
        : status.sync.isRunning
        ? status.sync.currentStage?.label ?? 'Reading your ring'
        : 'Your ring is connected.';

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppTheme.gutter,
        0,
        AppTheme.gutter,
        24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ring status', style: theme.textTheme.titleLarge),
          const SizedBox(height: 14),
          Text(message, style: theme.textTheme.bodyLarge),
          if (status.sync.isRunning) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(value: status.sync.fraction, minHeight: 2),
          ],
          const SizedBox(height: 14),
          Text(
            battery.level == null
                ? 'Battery not reported'
                : 'Reported battery ${battery.level}%'
                      '${battery.readAt == null ? '' : ' · ${Format.relative(battery.readAt)}'}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          Text(
            latest == null
                ? 'No readings received yet'
                : 'Last readings received ${Format.relative(latest)}',
            style: theme.textTheme.bodySmall,
          ),
          if (error != null) ...[
            const SizedBox(height: 14),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.colors.alert,
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.go(status.isPaired ? AppRoutes.ring : AppRoutes.pairing);
              },
              icon: const Icon(Icons.chevron_right_rounded),
              label: Text(status.isPaired ? 'Ring & settings' : 'Pair ring'),
            ),
          ),
        ],
      ),
    );
  }
}
