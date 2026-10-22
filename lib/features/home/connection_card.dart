import 'package:ring_companion/core/widgets/health_loading.dart';
import 'package:ring_companion/core/widgets/glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/domain/models/ring_status.dart';

class ConnectionCard extends StatelessWidget {
  const ConnectionCard({super.key, required this.status});
  final RingStatus status;

  @override
  Widget build(BuildContext context) {
    if (!status.isPaired || !status.isConnected) return const SizedBox.shrink();
    final colors = context.colors;
    final error = status.errorMessage ?? status.sync.error;
    if (!status.sync.isRunning && error == null) {
      return const SizedBox.shrink();
    }
    final title = status.sync.isRunning
        ? 'Syncing · ${status.sync.currentStage?.label ?? 'Reading your ring'}'
        : 'Sync needs attention';
    return GlassSurface(
      radius: 18,
      accent: status.sync.isRunning ? colors.readiness : colors.awake,
      padding: const EdgeInsets.only(left: 12, right: 4, top: 4, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: status.sync.isRunning
                ? HealthLoading(size: 28, color: colors.readiness)
                : Icon(Icons.info_outline, size: 18, color: colors.awake),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                if (status.sync.isRunning) ...[
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: status.sync.fraction,
                    minHeight: 2,
                  ),
                ],
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.go(AppRoutes.ring),
            child: const Text('Details'),
          ),
        ],
      ),
    );
  }
}
