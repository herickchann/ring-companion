import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/format/formatters.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/domain/models/ring_status.dart';

class ConnectionCard extends StatelessWidget {
  const ConnectionCard({super.key, required this.status, required this.onSync});
  final RingStatus status;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    if (!status.isPaired) return const SizedBox.shrink();
    final colors = context.colors;
    final error = status.errorMessage ?? status.sync.error;
    final title = status.sync.isRunning
        ? 'Syncing your ring'
        : status.isConnected
        ? 'Your ring is connected'
        : status.isSearching
        ? 'Waiting for your ring'
        : 'Connection paused';
    final caption =
        error ??
        (status.isConnected
            ? 'Battery ${status.battery == null ? 'not reported yet' : '${status.battery}% · read ${Format.relative(status.batteryReadAt)}'}'
            : status.isSearching
            ? 'Keep your ring nearby. We’ll reconnect when it is available. Close QRing if it is holding the connection.'
            : 'Saved readings are still here. Tap Connect when you’re ready.');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3, right: 12),
            child: Icon(
              status.isConnected
                  ? Icons.bluetooth_connected
                  : Icons.bluetooth_searching,
              size: 20,
              color: error == null ? colors.readiness : colors.awake,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 3),
                Text(caption, style: Theme.of(context).textTheme.bodySmall),
                if (!status.sync.isRunning)
                  TextButton(
                    onPressed: status.isConnected
                        ? onSync
                        : () => context.go(AppRoutes.ring),
                    child: Text(
                      status.isConnected ? 'Sync now' : 'Connection details',
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
