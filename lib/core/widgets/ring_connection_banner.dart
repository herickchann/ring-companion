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
          onTap: () => context.go(AppRoutes.ring),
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

/// The dock retains a subtle status mark while other screens stay unobstructed.
class RingConnectionGlyph extends ConsumerWidget {
  const RingConnectionGlyph({super.key, this.selected = false});
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(ringStatusProvider).value;
    final offline = status != null && status.isPaired && !status.isConnected;
    final paused =
        ref.watch(preferencesProvider).value?.connectionPaused ?? false;
    return Tooltip(
      message: offline ? ringConnectionLabel(status, paused) : 'Ring',
      child: SizedBox.square(
        dimension: 24,
        child: Stack(
          children: [
            Center(child: RingGlyph(RingGlyphKind.ring, selected: selected)),
            if (offline)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: paused
                        ? context.colors.inkMuted
                        : context.colors.accent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: context.colors.surface,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
