import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/routing/app_router.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';

/// Reserves one thin strip above the navigator, including detail pages.
/// The navigator keeps its identity when the strip appears or disappears.
class RingConnectionFrame extends ConsumerWidget {
  const RingConnectionFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(ringStatusProvider).value;
    final visible = status != null && status.isPaired && !status.isConnected;
    final colors = context.colors;
    final accent = status?.isSearching == true ? colors.activity : colors.alert;
    return Column(
      children: [
        if (visible)
          ColoredBox(
            color: colors.ground,
            child: SafeArea(
              bottom: false,
              child: Semantics(
                container: true,
                liveRegion: true,
                child: Material(
                  color: Color.alphaBlend(
                    accent.withValues(alpha: 0.14),
                    colors.ground,
                  ),
                  child: InkWell(
                    onTap: () => ref.read(routerProvider).go(AppRoutes.ring),
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: accent.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            status.isSearching
                                ? Icons.bluetooth_searching_rounded
                                : Icons.bluetooth_disabled_rounded,
                            size: 18,
                            color: accent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Ring not connected',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: colors.ink,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Details',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: accent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: visible,
            child: child,
          ),
        ),
      ],
    );
  }
}
