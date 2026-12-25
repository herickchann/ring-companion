import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/providers/appearance_provider.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/app_segmented_control.dart';
import 'package:ring_companion/core/widgets/dashboard_panel.dart';
import 'package:ring_companion/core/widgets/detail_screen.dart';
import 'package:ring_companion/data/local/app_database.dart';

class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) => const DetailScreen(
    title: 'Appearance',
    children: [DashboardPanel(child: AppearanceSettings(showHeading: false))],
  );
}

class AppearanceSettings extends ConsumerStatefulWidget {
  const AppearanceSettings({super.key, this.showHeading = true});
  final bool showHeading;

  @override
  ConsumerState<AppearanceSettings> createState() => _AppearanceSettingsState();
}

class _AppearanceSettingsState extends ConsumerState<AppearanceSettings> {
  bool _saving = false;

  Future<void> _save(Future<void> Function() write) async {
    Haptics.tap();
    setState(() => _saving = true);
    try {
      await write();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save appearance. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(preferencesProvider).value;
    final palette = ref.watch(appPaletteProvider).value ?? AppPalette.navy;
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final database = ref.watch(appDatabaseProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeading) ...[
          Text('Appearance', style: text.titleMedium),
          const SizedBox(height: 4),
        ],
        Text('Pick a theme and light or dark mode.', style: text.bodySmall),
        const SizedBox(height: 16),
        AppSegmentedControl<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Auto')),
            ButtonSegment(value: 1, label: Text('Light')),
            ButtonSegment(value: 2, label: Text('Dark')),
          ],
          selected: {prefs?.themeMode ?? 0},
          onSelectionChanged: _saving || prefs == null
              ? null
              : (selection) => _save(
                  () => database.savePreferences(
                    PreferencesCompanion(themeMode: Value(selection.first)),
                  ),
                ),
        ),
        const SizedBox(height: 20),
        Text('Color theme', style: text.titleSmall),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final singleColumn =
                constraints.maxWidth < 240 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.4;
            final width = singleColumn
                ? constraints.maxWidth
                : (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final choice in AppPalette.values)
                  SizedBox(
                    width: width,
                    child: _PaletteOption(
                      palette: choice,
                      selected: choice == palette,
                      onTap: _saving
                          ? null
                          : () => _save(
                              () => database.patchDocument('appearance', {
                                'palette': choice.name,
                              }, healthData: false),
                            ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Text(
          'Chart colours stay the same in every theme.',
          style: text.bodySmall?.copyWith(color: colors.inkMuted),
        ),
      ],
    );
  }
}

class _PaletteOption extends StatelessWidget {
  const _PaletteOption({
    required this.palette,
    required this.selected,
    required this.onTap,
  });
  final AppPalette palette;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.forPalette(palette, Theme.of(context).brightness);
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: AnimatedContainer(
        duration: Motion.scaled(context, Motion.quick),
        decoration: BoxDecoration(
          color: colors.ground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? colors.accent : colors.lineStrong,
            width: 1.5,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Row(
                      children: [
                        for (final color in [
                          colors.accent,
                          colors.surfaceRaised,
                          colors.inkMuted,
                        ])
                          Container(
                            width: 22,
                            height: 22,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          palette.label,
                          style: Theme.of(
                            context,
                          ).textTheme.titleSmall?.copyWith(color: colors.ink),
                        ),
                      ),
                      if (selected)
                        Icon(
                          Icons.check_circle_rounded,
                          color: colors.accent,
                          size: 20,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
