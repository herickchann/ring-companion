import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/widgets/ring_connection_banner.dart';

/// The two doors in the heading of every tab: the ring, then the app's
/// settings.
class HeadingActions extends StatelessWidget {
  const HeadingActions({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const RingShortcut(),
      const SizedBox(width: 4),
      IconButton(
        tooltip: 'Settings',
        onPressed: () => context.push(AppRoutes.settings),
        icon: const Icon(Icons.settings_outlined),
      ),
    ],
  );
}
