import 'package:ring_companion/core/widgets/health_loading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/section.dart';

/// Distinguishes a pending or failed read from a successfully empty record.
/// Previous data stays readable when only its refresh fails.
class DataStatus<T> extends StatelessWidget {
  const DataStatus({
    super.key,
    required this.value,
    required this.onRetry,
    required this.label,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (value.hasError) {
      if (value.hasValue) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: context.colors.awake),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Could not refresh $label. Showing saved data.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              TextButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        );
      }
      return EmptyState(
        icon: Icons.refresh,
        title: 'Could not load $label',
        message: 'Your saved data has not been changed.',
        action: FilledButton.tonal(
          onPressed: onRetry,
          child: const Text('Try again'),
        ),
      );
    }
    if (!value.hasValue) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          children: [
            const HealthLoading(),
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(
                'Loading $label…',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
