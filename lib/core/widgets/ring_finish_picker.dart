import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/ring_model.dart';
import 'package:ring_companion/domain/models/ring_finish.dart';
import 'package:ring_companion/domain/models/ring_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Picks the ring's finish by showing the finishes rather than naming them.
///
/// The swatches are the same drawn object the rest of the app uses, at a size
/// where the emitters fall below a pixel — so each one is the ring in that
/// metal and nothing else, which is a faster answer than a list of words.
class RingFinishPicker extends StatelessWidget {
  const RingFinishPicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final RingFinish? selected;
  final ValueChanged<RingFinish> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    return Row(
      children: [
        for (final finish in RingFinish.values)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Haptics.tap();
                onSelected(finish);
              },
              child: AnimatedContainer(
                duration: Motion.quick,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.fromLTRB(2, 8, 2, 7),
                decoration: BoxDecoration(
                  color: finish == selected
                      ? colors.surfaceRaised
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: finish == selected ? colors.deep : colors.line,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RingModel(
                      state: RingModelState.connected,
                      finish: finish,
                      size: 54,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      finish.label,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: finish == selected
                            ? colors.ink
                            : colors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Asks which finish the ring is.
///
/// Shown once after pairing, because the ring itself cannot say and the
/// question is only worth asking while the user is holding it.
Future<void> showRingFinishSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => const _FinishSheet(),
  );
}

class _FinishSheet extends ConsumerWidget {
  const _FinishSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final status = ref.watch(ringStatusProvider).value ?? const RingStatus();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Which one is yours?', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Your ring does not report its own finish, so this is only for '
              'the picture. You can change it later in Settings.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.inkMuted,
              ),
            ),
            const SizedBox(height: 20),
            RingFinishPicker(
              selected: status.finish,
              onSelected: (finish) async {
                await ref.read(ringRepositoryProvider).setFinish(finish);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Skip'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
