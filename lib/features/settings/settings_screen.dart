import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/appearance_provider.dart';
import 'package:ring_companion/core/routing/routes.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/core/widgets/setting_row.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/services/health_sync_service.dart';
import 'package:ring_companion/features/home/home_layout.dart';

/// Everything about the app and the person using it, one row per subject.
///
/// The ring has its own page, and leads this one so that either door finds
/// the other.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _themeModes = ['Auto', 'Light', 'Dark'];

  static String _ringSummary(RingStatus status) {
    if (!status.isPaired) return 'No ring paired';
    final name = status.deviceName ?? 'COLMI ring';
    if (!status.isConnected) return '$name · Not connected';
    final battery = status.battery;
    return battery == null
        ? '$name · Connected'
        : '$name · Connected · $battery%';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final themeMode = ref.watch(preferencesProvider).value?.themeMode ?? 0;
    final palette = ref.watch(appPaletteProvider).value ?? AppPalette.navy;

    return DetailScreen(
      title: 'Settings',
      children: [
        _Group(
          children: [
            SettingRow(
              icon: Icons.radio_button_unchecked,
              title: 'Ring',
              subtitle: _ringSummary(status),
              onTap: () => context.push(AppRoutes.ring),
            ),
          ],
        ),
        _Group(
          title: 'You',
          children: [
            SettingRow(
              icon: Icons.person_outline_rounded,
              title: 'Profile and goals',
              subtitle: 'Used for calorie and distance estimates',
              onTap: () => context.push(AppRoutes.profile),
            ),
          ],
        ),
        _Group(
          title: 'App',
          children: [
            SettingRow(
              icon: Icons.palette_outlined,
              title: 'Appearance',
              subtitle: '${palette.label} · ${_themeModes[themeMode]}',
              onTap: () => context.push(AppRoutes.appearance),
            ),
            SettingRow(
              icon: Icons.notifications_none,
              title: 'Reminders',
              subtitle: 'Bedtime, morning summary and battery alerts',
              onTap: () => context.push(AppRoutes.reminders),
            ),
            SettingRow(
              icon: Icons.dashboard_customize_outlined,
              title: 'Customize Today',
              subtitle: 'Reorder readings and choose what to show',
              onTap: () => showHomeLayoutSheet(
                context,
                ref.read(homeLayoutProvider).value ?? const HomeLayout(),
              ),
            ),
          ],
        ),
        _Group(
          title: 'Data',
          children: [
            if (HealthSyncService.isSupportedPlatform)
              SettingRow(
                icon: Icons.health_and_safety_outlined,
                title: HealthSyncService.storeName,
                subtitle: 'Share ring data and import workouts',
                onTap: () => context.push(AppRoutes.healthStore),
              ),
            SettingRow(
              icon: Icons.storage_outlined,
              title: 'Export and delete',
              subtitle: 'Exports and your stored data',
              onTap: () => context.push(AppRoutes.data),
            ),
            SettingRow(
              icon: Icons.bug_report_outlined,
              title: 'Ring diagnostics',
              subtitle: 'Record a private validation capture',
              onTap: () => context.push(AppRoutes.diagnostics),
            ),
          ],
        ),
        const Gap(20),
        const _VersionFooter(),
      ],
    );
  }
}

/// A card of rows, under its heading when it has one.
class _Group extends StatelessWidget {
  const _Group({this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (title != null) ...[const Gap.section(), SectionHeader(title!)],
      DashboardPanel(
        padding: AppTheme.cardRowsPadding,
        child: Column(
          children: [
            for (final (index, row) in children.indexed) ...[
              if (index > 0) const Rule(),
              row,
            ],
          ],
        ),
      ),
    ],
  );
}

class _VersionFooter extends ConsumerWidget {
  const _VersionFooter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(packageInfoProvider).value;
    if (info == null) return const SizedBox.shrink();

    return Center(
      child: Text(
        'RingBuddy ${info.version} (${info.buildNumber})',
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: context.colors.inkFaint),
      ),
    );
  }
}
