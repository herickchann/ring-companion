import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ring_companion/core/motion/motion.dart';
import 'package:ring_companion/features/startup/splash_screen.dart';

/// Shows the first Flutter frame before restoring local state, then reveals
/// the router once. Resuming the app does not replay the introduction.
class StartupGate extends StatefulWidget {
  const StartupGate({super.key, required this.initialize, required this.child});

  final Future<void> Function() initialize;
  final Widget child;

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate>
    with SingleTickerProviderStateMixin {
  late final _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final _fade = CurvedAnimation(
    parent: _reveal,
    curve: Curves.easeInOutCubic,
  );
  bool _ready = false;
  bool _dismissed = false;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  Future<void> _start() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      // The short introduction runs alongside initialization, never after it.
      // Reduced motion skips both this hold and the exit animation.
      await Future.wait<void>([
        widget.initialize(),
        Future<void>.delayed(
          Motion.scaled(context, const Duration(milliseconds: 1350)),
        ),
      ]);
      if (!mounted) return;
      setState(() => _ready = true);
      await _reveal.forward(from: Motion.reduced(context) ? 1 : 0).orCancel;
      if (mounted) setState(() => _dismissed = true);
    } on TickerCanceled {
      // The window was closed during the reveal.
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'RingBuddy startup',
        ),
      );
      if (mounted) setState(() => _failed = true);
    } finally {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _fade.dispose();
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep the router in the same slot when the overlay is removed, so its
    // navigation state and entrance animations survive the handoff.
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_ready)
          ExcludeSemantics(
            excluding: !_dismissed,
            child: AbsorbPointer(absorbing: !_dismissed, child: widget.child),
          ),
        if (!_dismissed)
          FadeTransition(
            opacity: ReverseAnimation(_fade),
            child: SplashScreen(onRetry: _failed ? _start : null),
          ),
      ],
    );
  }
}
