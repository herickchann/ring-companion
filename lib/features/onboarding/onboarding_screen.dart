import 'package:ring_companion/core/widgets/app_segmented_control.dart';
import 'package:ring_companion/core/platform/ble_permissions.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/core/widgets/sync_sonar.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/features/pairing/pairing_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:ring_companion/core/widgets/ring_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Pair, describe yourself, then backfill — in that order, because the ring's
/// calorie figures depend on the profile and the scores depend on history.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  int _height = 175;
  int _weight = 70;
  int _age = 30;
  BiologicalSex _sex = BiologicalSex.male;

  void _go(int page) {
    // Reached after awaited work, so the page may already be gone.
    if (!mounted) return;
    setState(() => _page = page);
    _controller.animateToPage(
      page,
      duration: const Duration(milliseconds: 320),
      curve: Curves.fastOutSlowIn,
    );
  }

  Future<void> _saveProfileAndSync() async {
    final database = ref.read(appDatabaseProvider);
    await database.savePreferences(
      PreferencesCompanion(
        heightCm: Value(_height),
        weightKg: Value(_weight),
        age: Value(_age),
        sex: Value(_sex.index),
      ),
    );
    final repository = ref.read(ringRepositoryProvider);
    await repository.pushProfileToRing();
    _go(3);
    await repository.syncNow();
  }

  Future<void> _finish() async {
    await ref.read(appDatabaseProvider).setOnboardingComplete(true);
    if (!mounted) return;
    ref.invalidate(onboardingCompleteProvider);
    context.go('/');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: i <= _page
                              ? context.colors.accent
                              : context.colors.line,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _Welcome(onNext: () => _go(1), onSkip: _finish),
                  _PairStep(onPaired: () => _go(2)),
                  _ProfileStep(
                    height: _height,
                    weight: _weight,
                    age: _age,
                    sex: _sex,
                    onHeight: (v) => setState(() => _height = v),
                    onWeight: (v) => setState(() => _weight = v),
                    onAge: (v) => setState(() => _age = v),
                    onSex: (v) => setState(() => _sex = v),
                    onNext: _saveProfileAndSync,
                  ),
                  _BackfillStep(onDone: _finish),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onNext, required this.onSkip});

  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    return _StepLayout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          // Left to the theme's own display step rather than re-specified
          // here: the first words of the app should be set in the same face
          // and weight as every headline that follows them.
          const Center(
            child: RingModel(state: RingModelState.connected, size: 170),
          ),
          const SizedBox(height: 24),
          Text(
            'Your ring.\nYour data.\nYour buddy.',
            style: theme.textTheme.displaySmall,
          ),
          const SizedBox(height: 14),
          Text(
            'Sleep stages, HRV, resting heart rate, skin temperature and '
            'activity — read straight off your ring and kept on this device.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colors.inkMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 26),
          _Point(
            icon: Icons.lock_outline,
            // Health Connect sharing is off until switched on, but "nothing
            // leaves your phone" would be a promise the Ring screen can break.
            text:
                'No account, no cloud. Nothing is shared until you ask '
                'it to be.',
          ),
          _Point(
            icon: Icons.insights_outlined,
            text:
                'Scores compare each day against your own baseline, so '
                'they stay hidden until there is enough history to mean '
                'something.',
          ),
          _Point(icon: Icons.bluetooth, text: BlePermissions.explanation()),
          const Spacer(),
          FilledButton(onPressed: onNext, child: const Text('Connect my ring')),
          TextButton(onPressed: onSkip, child: const Text('Explore first')),
          const SizedBox(height: 10),
          Text(
            'RINGBUDDY · PRIVATE BY DESIGN',
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: context.colors.accent),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _PairStep extends StatelessWidget {
  const _PairStep({required this.onPaired});

  final VoidCallback onPaired;

  @override
  Widget build(BuildContext context) {
    return PairingScreen(onPaired: onPaired);
  }
}

class _ProfileStep extends StatelessWidget {
  const _ProfileStep({
    required this.height,
    required this.weight,
    required this.age,
    required this.sex,
    required this.onHeight,
    required this.onWeight,
    required this.onAge,
    required this.onSex,
    required this.onNext,
  });

  final int height;
  final int weight;
  final int age;
  final BiologicalSex sex;
  final ValueChanged<int> onHeight;
  final ValueChanged<int> onWeight;
  final ValueChanged<int> onAge;
  final ValueChanged<BiologicalSex> onSex;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return _StepLayout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('About you', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'The ring calculates calories and distance on-device, so these '
            'get pushed across to it.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          _Slider(
            label: 'Height',
            value: height,
            min: 120,
            max: 220,
            unit: 'cm',
            onChanged: onHeight,
          ),
          _Slider(
            label: 'Weight',
            value: weight,
            min: 35,
            max: 200,
            unit: 'kg',
            onChanged: onWeight,
          ),
          _Slider(
            label: 'Age',
            value: age,
            min: 12,
            max: 100,
            unit: 'years',
            onChanged: onAge,
          ),
          const SizedBox(height: 12),
          Text('Sex', style: theme.textTheme.labelSmall),
          const SizedBox(height: 8),
          AppSegmentedControl<BiologicalSex>(
            segments: const [
              ButtonSegment(value: BiologicalSex.female, label: Text('Female')),
              ButtonSegment(value: BiologicalSex.male, label: Text('Male')),
            ],
            selected: {sex},

            onSelectionChanged: (selection) => onSex(selection.first),
          ),
          const Spacer(),
          FilledButton(onPressed: onNext, child: const Text('Save and sync')),
        ],
      ),
    );
  }
}

class _Slider extends StatelessWidget {
  const _Slider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.unit,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final String unit;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.labelSmall)),
            Text(
              '$value $unit',
              style: AppTheme.numeral(theme.textTheme.titleMedium),
            ),
          ],
        ),
        Slider(
          value: value.toDouble().clamp(min.toDouble(), max.toDouble()),
          min: min.toDouble(),
          max: max.toDouble(),
          onChanged: (next) => onChanged(next.round()),
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}

class _BackfillStep extends ConsumerWidget {
  const _BackfillStep({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();
    final finished = !status.sync.isRunning && status.sync.finishedAt != null;

    return _StepLayout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            finished
                ? (status.sync.error == null
                      ? 'First sync complete'
                      : 'Some readings are missing')
                : 'Reading your ring',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            finished
                ? 'Your history is in. Scores appear once there are seven '
                      'nights to compare against.'
                : 'Pulling the last week of sleep, heart rate and activity. '
                      'This takes a minute or two the first time.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 30),
          Center(child: SyncSonar(progress: status.sync, size: 120)),
          const SizedBox(height: 30),
          SyncStageList(progress: status.sync),
          const Spacer(),
          FilledButton(
            onPressed: onDone,
            child: Text(finished ? 'Done' : 'Continue in background'),
          ),
        ],
      ),
    );
  }
}

class _StepLayout extends StatelessWidget {
  const _StepLayout({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 52).clamp(0, double.infinity),
          ),
          child: IntrinsicHeight(child: child),
        ),
      );
    },
  );
}
