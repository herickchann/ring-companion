import 'package:ring_companion/core/widgets/health_loading.dart';
import 'dart:async';

import 'package:ring_companion/core/platform/ble_permissions.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:ring_companion/core/widgets/app_screen.dart';
import 'package:ring_companion/core/widgets/ring_finish_picker.dart';
import 'package:ring_companion/core/widgets/ring_model.dart';
import 'package:ring_companion/core/widgets/section.dart';
import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PairingScreen extends ConsumerStatefulWidget {
  const PairingScreen({super.key, this.onPaired});

  /// Called after a successful pair, so onboarding can advance rather than
  /// popping back to wherever the user came from.
  final VoidCallback? onPaired;

  @override
  ConsumerState<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends ConsumerState<PairingScreen> {
  StreamSubscription<List<DiscoveredRing>>? _scanSubscription;
  List<DiscoveredRing> _found = [];
  bool _scanning = false;
  bool _connecting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScan());
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    super.dispose();
  }

  Future<void> _startScan() async {
    setState(() {
      _error = null;
      _scanning = true;
      _found = [];
    });

    final granted = await BlePermissions.request();
    if (!granted) {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _error =
            'Bluetooth permission is needed to find your ring. '
            'Enable it in system settings and try again.';
      });
      return;
    }

    await _scanSubscription?.cancel();
    try {
      _scanSubscription = ref
          .read(ringRepositoryProvider)
          .scan()
          .listen(
            (rings) {
              // The scan outlives this widget when pairing succeeds and
              // onboarding advances, so guard like the other callbacks.
              if (!mounted) return;
              setState(() => _found = rings);
            },
            onDone: () {
              if (mounted) setState(() => _scanning = false);
            },
            onError: (Object error) {
              if (!mounted) return;
              setState(() {
                _scanning = false;
                _error = error is RingException
                    ? error.message
                    : 'Could not scan: $error';
              });
            },
          );
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _error = error is RingException ? error.message : '$error';
      });
    }
  }

  Future<void> _connect(DiscoveredRing ring) async {
    setState(() {
      _connecting = true;
      _error = null;
    });
    try {
      await ref
          .read(ringRepositoryProvider)
          .connect(ring.device, name: ring.name);
      unawaited(ref.read(ringRepositoryProvider).syncNow(backfillDays: 7));
      if (!mounted) return;
      // Asked here because the ring cannot be asked, and because this is the
      // one moment we can be sure the user is holding it and looking at it.
      // Only once: a finish already on record is not re-litigated.
      if (ref.read(ringRepositoryProvider).currentStatus.finish == null) {
        await showRingFinishSheet(context);
        if (!mounted) return;
      }
      widget.onPaired?.call();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is RingException
            ? error.message
            : "Couldn't connect to ${ring.name}. Bring it closer and try "
                  'again.';
      });
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  List<DiscoveredRing> get _rings =>
      _found.where((ring) => ring.isRecognised).toList();

  List<DiscoveredRing> get _others =>
      _found.where((ring) => !ring.isRecognised).toList();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);

    return AppScreen(
      title: 'Pair your ring',
      actions: [
        if (_scanning)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18),
            child: Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: HealthLoading(size: 24),
              ),
            ),
          )
        else
          IconButton(
            onPressed: _startScan,
            icon: const Icon(Icons.refresh),
            tooltip: 'Scan again',
          ),
      ],
      slivers: [
        ScreenContent(
          children: [
            // The object you are looking for, spinning while we look for it.
            Center(
              child: RingModel(
                state: _connecting
                    ? RingModelState.connecting
                    : _scanning
                    ? RingModelState.connecting
                    : RingModelState.disconnected,
                size: 180,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              _connecting
                  ? 'Connecting…'
                  : _scanning
                  ? 'Looking for your ring. Keep it near your phone.'
                  : 'Put the ring on and keep it near your phone. It '
                        'appears as something like R09_1234.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            if (_error != null) ...[
              Notice(
                message: _error!,
                accent: colors.alert,
                icon: Icons.error_outline,
              ),
              const Gap(26),
            ],
            if (_found.isEmpty && !_scanning)
              EmptyState(
                icon: Icons.bluetooth_searching,
                title: 'Nothing found nearby',
                message:
                    'Make sure the ring is charged, worn or on its '
                    'charger, and not connected to another app or phone.',
                action: FilledButton(
                  onPressed: _startScan,
                  child: const Text('Scan again'),
                ),
              )
            else ...[
              for (var i = 0; i < _rings.length; i++) ...[
                if (i > 0) const Rule(),
                _RingRow(
                  ring: _rings[i],
                  connecting: _connecting,
                  onTap: () => _connect(_rings[i]),
                ),
              ],
              if (_rings.isEmpty && _others.isNotEmpty) ...[
                Notice(
                  message:
                      'No device announced itself as a Colmi ring. macOS '
                      'often withholds a name until a device has been '
                      'connected once, so your ring may still be in the list '
                      'below — pick it and we will confirm by checking for the '
                      'ring service.',
                  accent: colors.awake,
                  icon: Icons.info_outline,
                ),
                const Gap(26),
              ],
              if (_others.isNotEmpty) ...[
                const Gap.section(),
                SectionHeader('Other nearby devices (${_others.length})'),
                for (var i = 0; i < _others.length; i++) ...[
                  if (i > 0) const Rule(),
                  _RingRow(
                    ring: _others[i],
                    connecting: _connecting,
                    onTap: () => _connect(_others[i]),
                  ),
                ],
              ],
            ],
            if (_scanning && _found.isEmpty) ...[
              const SizedBox(height: 30),
              Center(
                child: Text('Scanning…', style: theme.textTheme.bodySmall),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _RingRow extends StatelessWidget {
  const _RingRow({
    required this.ring,
    required this.connecting,
    required this.onTap,
  });

  final DiscoveredRing ring;
  final bool connecting;
  final VoidCallback onTap;

  String get _signal => switch (ring.rssi) {
    >= -60 => 'Strong signal',
    >= -75 => 'Good signal',
    _ => 'Weak signal — move closer',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final accent = ring.isRecognised ? colors.deep : colors.inkFaint;

    return InkWell(
      onTap: connecting ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: accent, width: 2.5),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ring.displayName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: ring.name.isEmpty ? colors.inkMuted : colors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ring.alreadyConnected
                        ? 'Already connected to this Mac'
                        : ring.matchedByService
                        ? 'Ring service detected · $_signal'
                        : '$_signal · ${ring.rssi} dBm',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (connecting)
              const SizedBox(
                width: 28,
                height: 28,
                child: HealthLoading(size: 24),
              )
            else
              Icon(Icons.chevron_right, size: 19, color: colors.inkFaint),
          ],
        ),
      ),
    );
  }
}
