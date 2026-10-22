import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/theme/app_theme.dart';
import 'package:ring_companion/features/startup/splash_screen.dart';
import 'package:ring_companion/features/startup/startup_gate.dart';

/// flutter run -d macos -t tool/preview_splash.dart
/// Replays the production widgets without opening the health database or BLE.
void main() => runApp(const _SplashPreview());

class _SplashPreview extends StatefulWidget {
  const _SplashPreview();

  @override
  State<_SplashPreview> createState() => _SplashPreviewState();
}

class _SplashPreviewState extends State<_SplashPreview> {
  int _replay = 0;
  bool _reduced = false;
  bool _handoff = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: () => setState(() => _replay++),
                      icon: const Icon(Icons.replay),
                      label: const Text('Replay'),
                    ),
                    FilterChip(
                      label: const Text('Reduced motion'),
                      selected: _reduced,
                      onSelected: (value) => setState(() => _reduced = value),
                    ),
                    FilterChip(
                      label: const Text('Preview handoff'),
                      selected: _handoff,
                      onSelected: (value) => setState(() => _handoff = value),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = math.min(
                      320.0,
                      (constraints.maxWidth - 48) / 2,
                    );
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final dark in [false, true])
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                            child: SizedBox(
                              width: width,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: Theme(
                                  data: dark ? AppTheme.dark : AppTheme.light,
                                  child: MediaQuery(
                                    data: MediaQuery.of(context).copyWith(
                                      disableAnimations: _reduced,
                                      padding: EdgeInsets.zero,
                                    ),
                                    child: KeyedSubtree(
                                      key: ValueKey((
                                        _replay,
                                        _handoff,
                                        _reduced,
                                      )),
                                      child: _handoff
                                          ? StartupGate(
                                              initialize: () async {},
                                              child: Builder(
                                                builder: (context) => Material(
                                                  color: context.colors.ground,
                                                  child: const Center(
                                                    child: Text(
                                                      'Ready for your day.',
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            )
                                          : const SplashScreen(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
