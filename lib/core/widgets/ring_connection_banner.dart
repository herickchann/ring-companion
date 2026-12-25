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
    : status.isUnreachableAt(DateTime.now())
    ? 'Can’t reach your ring'
    : 'Reconnecting in background';

/// What to try when the ring stays out of reach, simplest first.
class RingReconnectHelp extends StatelessWidget {
  const RingReconnectHelp({super.key});

  static const _steps = [
    'Keep the ring right beside your phone.',
    'Put it on its charger for a minute to wake it.',
    'Turn off Bluetooth on any other device that has used this ring. It only '
        'talks to one at a time.',
    'Turn your phone’s Bluetooth off and on again.',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Can’t reach your ring', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        for (final (index, step) in _steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${index + 1}.', style: theme.textTheme.bodySmall),
                const SizedBox(width: 8),
                Expanded(child: Text(step, style: theme.textTheme.bodySmall)),
              ],
            ),
          ),
        Text(
          'It reconnects on its own. You don’t need to forget or reset it.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// The ring's one standing place in the app: the heading of every tab. It
/// carries the battery while all is well, sync progress while the ring is
/// being read, and a mark when the ring is away or a sync failed. The ring's
/// own page, one tap away, explains the rest.
class RingShortcut extends ConsumerWidget {
  const RingShortcut({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    // What an absence means depends on how long the ring has been away.
    ref.watch(minuteClockProvider);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final paused =
        ref.watch(preferencesProvider).value?.connectionPaused ?? false;
    final offline = status.isPaired && !status.isConnected;
    final syncing = status.isConnected && status.sync.isRunning;
    final syncFailed =
        status.isConnected &&
        !syncing &&
        (status.errorMessage ?? status.sync.error) != null;
    // The level outlives the connection, so it only stands as current while
    // the ring is here to confirm it.
    final battery = status.isConnected ? status.battery : null;
    final needsAttention =
        syncFailed || (!paused && status.isUnreachableAt(DateTime.now()));

    final glyph = SizedBox.square(
      dimension: 24,
      child: syncing
          ? Padding(
              padding: const EdgeInsets.all(3),
              child: CircularProgressIndicator(
                value: status.sync.fraction,
                strokeWidth: 2,
                color: colors.readiness,
                backgroundColor: colors.line,
              ),
            )
          : Stack(
              children: [
                const Center(child: RingGlyph(RingGlyphKind.ring)),
                if (offline || syncFailed)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: needsAttention
                            ? colors.awake
                            : paused
                            ? colors.inkMuted
                            : colors.accent,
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
        : syncing
        ? 'Ring · Syncing · '
              '${status.sync.currentStage?.label ?? 'Reading your ring'}'
        : syncFailed
        ? 'Ring · Sync needs attention'
        : battery == null
        ? 'Ring'
        : 'Ring · Battery $battery%';
    final label = offline
        ? (paused ? 'Ring paused' : 'Ring offline')
        : syncing
        ? 'Syncing'
        : syncFailed
        ? 'Sync issue'
        : battery == null
        ? 'Ring'
        : 'Ring $battery%';

    return Tooltip(
      message: tooltip,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.ink,
          minimumSize: const Size(48, 40),
          padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
        ),
        onPressed: () => context.push(AppRoutes.ring),
        icon: glyph,
        label: Text(label),
      ),
    );
  }
}
