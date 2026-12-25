import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/domain/services/export_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DataScreen extends StatelessWidget {
  const DataScreen({super.key});

  @override
  Widget build(BuildContext context) => const DetailScreen(
    title: 'Export and delete',
    children: [
      DashboardPanel(padding: AppTheme.cardRowsPadding, child: _Data()),
    ],
  );
}

class _Data extends ConsumerWidget {
  const _Data();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    Future<void> export(ExportFormat format) async {
      final messenger = ScaffoldMessenger.of(context);
      final box = context.findRenderObject() as RenderBox?;
      final origin = box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size;
      try {
        final history = await ref.read(historyProvider(365).future);
        final withData = history.where((day) => day.hasAnyData).toList();
        // The charge log is exported too, and is worth having on its own: a
        // ring that has reported nothing but battery still has something to
        // say about what it has been claiming.
        final battery = await ref
            .read(appDatabaseProvider)
            .recentBatteryReadings(limit: 1);
        final documents = await ref
            .read(appDatabaseProvider)
            .documentsWithPrefix('journal:');
        final experiments = await ref
            .read(appDatabaseProvider)
            .documentsWithPrefix('experiment:');
        if (withData.isEmpty &&
            battery.isEmpty &&
            documents.isEmpty &&
            experiments.isEmpty &&
            (await ref.read(recentWorkoutsProvider.future)).isEmpty) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Nothing to export yet.')),
          );
          return;
        }
        await ref
            .read(exportServiceProvider)
            .shareDailyMetrics(
              withData,
              format: format,
              sharePositionOrigin: origin,
            );
      } catch (error) {
        if (messenger.mounted) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Couldn’t share the export. Try again.'),
            ),
          );
        }
      }
    }

    return SettingGroup(
      showHeading: false,
      title: 'Your data',
      children: [
        SettingRow(
          icon: Icons.table_chart_outlined,
          title: 'Export as CSV',
          subtitle: 'Daily summaries, charging and workouts',
          onTap: () => export(ExportFormat.csv),
        ),
        SettingRow(
          icon: Icons.data_object,
          title: 'Export as JSON',
          subtitle: 'Everything, including journals and experiments',
          onTap: () => export(ExportFormat.json),
        ),
        SettingRow(
          icon: Icons.delete_forever_outlined,
          title: 'Delete all health data',
          subtitle: 'Keeps the ring paired',
          destructive: true,
          onTap: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Delete all health data?'),
                content: Text(
                  'This deletes everything RingBuddy has stored on this device: readings, sleep, journal, experiments, scores, captures and exports. Anything still on the ring can be synced again. You can’t undo this.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: context.colors.inkMuted,
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            );
            if (confirmed ?? false) {
              Haptics.warn();
              await ref.read(exportServiceProvider).deleteAllHealthData();
              ref.read(dataVersionProvider.notifier).state++;
            }
          },
        ),
      ],
    );
  }
}
