import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/ring_glyph.dart';
import 'package:ring_companion/domain/models/ring_status.dart';

String ringConnectionLabel(RingStatus status, bool paused) => paused
    ? 'Connection paused'
    : status.errorMessage != null
    ? 'Ring offline · Retrying quietly'
    : 'Reconnecting in background';

/// A quiet, in-flow status on Today. Saved readings never sit under an overlay.
class RingConnectionStatus extends ConsumerWidget {
  const RingConnectionStatus({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(ringStatusProvider).value;
    if (status == null || !status.isPaired || status.isConnected) {
      return const SizedBox.shrink();
    }
    final paused =
        ref.watch(preferencesProvider).value?.connectionPaused ?? false;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push(AppRoutes.ring),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Row(
              children: [
                Icon(
                  paused
                      ? Icons.bluetooth_disabled_rounded
                      : Icons.bluetooth_searching_rounded,
                  size: 18,
                  color: context.colors.inkMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ringConnectionLabel(status, paused),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: context.colors.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the ring's page from Today's heading, marked while the ring is away.
class RingShortcut extends ConsumerWidget {
  const RingShortcut({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final paused =
        ref.watch(preferencesProvider).value?.connectionPaused ?? false;
    final offline = status.isPaired && !status.isConnected;
    // The level outlives the connection, so it only stands as current while
    // the ring is here to confirm it.
    final battery = status.isConnected ? status.battery : null;
    final glyph = SizedBox.square(
      dimension: 24,
      child: Stack(
        children: [
          const Center(child: RingGlyph(RingGlyphKind.ring)),
          if (offline)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: paused ? colors.inkMuted : colors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.surface, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
    final tooltip = offline
        ? 'Ring · ${ringConnectionLabel(status, paused)}'
        : battery == null
        ? 'Ring'
        : 'Ring · Battery $battery%';
    void open() => context.push(AppRoutes.ring);

    // Large text leaves the heading no room for the level beside it.
    if (battery == null || MediaQuery.textScalerOf(context).scale(1) > 1.2) {
      return IconButton(tooltip: tooltip, onPressed: open, icon: glyph);
    }
    return Tooltip(
      message: tooltip,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: colors.inkMuted,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        onPressed: open,
        icon: glyph,
        label: Text('$battery%'),
      ),
    );
  }
}
