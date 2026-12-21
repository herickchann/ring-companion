import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/feedback/haptics.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_theme.dart';

enum HomeMetric {
  sleep('Sleep', Icons.bedtime_outlined),
  heart('Heart rate', Icons.favorite_outline),
  activity('Activity', Icons.directions_walk);

  const HomeMetric(this.label, this.icon);
  final String label;
  final IconData icon;
}

class HomeLayout {
  const HomeLayout({this.order = HomeMetric.values, this.showBody = true});

  final List<HomeMetric> order;
  final bool showBody;

  factory HomeLayout.fromJson(Map<String, dynamic> json) {
    final saved = json['order'];
    final order = <HomeMetric>[];
    if (saved is List) {
      for (final name in saved) {
        final metric = HomeMetric.values
            .where((m) => m.name == name)
            .firstOrNull;
        if (metric != null && !order.contains(metric)) order.add(metric);
      }
    }
    // New or unrecognized entries never leave a primary measurement hidden.
    order.addAll(HomeMetric.values.where((m) => !order.contains(m)));
    return HomeLayout(order: order, showBody: json['showBody'] != false);
  }

  Map<String, Object?> toJson() => {
    'order': [for (final metric in order) metric.name],
    'showBody': showBody,
  };
}

final homeLayoutProvider = StreamProvider<HomeLayout>((ref) {
  // Only layout changes reach this stream; journal and insight writes do not
  // make the dashboard fall back to its default order during a reload.
  return ref
      .watch(appDatabaseProvider)
      .watchDocuments()
      .map(
        (documents) =>
            documents.where((d) => d.key == 'home-layout').firstOrNull?.payload,
      )
      .distinct()
      .map(
        (payload) => payload == null
            ? const HomeLayout()
            : HomeLayout.fromJson(
                (jsonDecode(payload) as Map).cast<String, dynamic>(),
              ),
      );
});

Future<void> showHomeLayoutSheet(BuildContext context, HomeLayout layout) =>
    showModalBottomSheet<void>(
      context: context,
      // The tab bar floats over the tab's own navigator, and would cover the
      // sheet's actions.
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _HomeLayoutSheet(layout: layout),
    );

class _HomeLayoutSheet extends ConsumerStatefulWidget {
  const _HomeLayoutSheet({required this.layout});
  final HomeLayout layout;

  @override
  ConsumerState<_HomeLayoutSheet> createState() => _HomeLayoutSheetState();
}

class _HomeLayoutSheetState extends ConsumerState<_HomeLayoutSheet> {
  late final _order = [...widget.layout.order];
  late bool _showBody = widget.layout.showBody;
  bool _saving = false;
  String? _error;

  void _move(int index, int delta) {
    final destination = index + delta;
    if (_saving || destination < 0 || destination >= _order.length) return;
    Haptics.tap();
    setState(() => _order.insert(destination, _order.removeAt(index)));
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(appDatabaseProvider)
          .putDocument(
            'home-layout',
            HomeLayout(order: _order, showBody: _showBody).toJson(),
            healthData: false,
          );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save your layout. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: AppTheme.sheetPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Customize Today',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Drag to put your most-used readings first.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: _order.length,
              onReorderItem: (oldIndex, newIndex) {
                if (_saving) return;
                Haptics.tap();
                setState(() {
                  _order.insert(newIndex, _order.removeAt(oldIndex));
                });
              },
              itemBuilder: (context, index) {
                final metric = _order[index];
                return ListTile(
                  key: ValueKey(metric),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(metric.icon),
                  title: Text(metric.label),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ReorderableDragStartListener(
                        index: index,
                        enabled: !_saving,
                        child: Semantics(
                          label: 'Reorder ${metric.label}',
                          onIncrease: index == _order.length - 1
                              ? null
                              : () {
                                  _move(index, 1);
                                },
                          onDecrease: index == 0
                              ? null
                              : () {
                                  _move(index, -1);
                                },
                          child: const SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(Icons.drag_handle),
                          ),
                        ),
                      ),
                      PopupMenuButton<int>(
                        tooltip: 'Move ${metric.label}',
                        enabled: !_saving,
                        onSelected: (delta) => _move(index, delta),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: -1,
                            enabled: index > 0,
                            child: const Text('Move up'),
                          ),
                          PopupMenuItem(
                            value: 1,
                            enabled: index < _order.length - 1,
                            child: const Text('Move down'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show body readings'),
              subtitle: const Text(
                'Temperature, HRV, oxygen and stress when available',
              ),
              value: _showBody,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _showBody = value),
            ),
            const SizedBox(height: 20),
            if (_error != null) ...[
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 12),
            ],
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save layout'),
            ),
            TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
