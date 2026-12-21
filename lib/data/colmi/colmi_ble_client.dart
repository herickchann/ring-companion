import 'dart:async';
import 'dart:collection';

import 'package:ring_companion/data/colmi/colmi_constants.dart';
import 'package:ring_companion/data/colmi/colmi_frames.dart';
import 'package:ring_companion/data/colmi/debug_trace.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

enum RingConnectionState {
  disconnected,
  scanning,
  connecting,
  connected,
  reconnecting,
}

class DiscoveredRing {
  const DiscoveredRing({
    required this.device,
    required this.name,
    required this.rssi,
    this.matchedByName = false,
    this.matchedByService = false,
    this.alreadyConnected = false,
  });

  final BluetoothDevice device;
  final String name;
  final int rssi;

  /// The advertised name looked like a Colmi ring.
  final bool matchedByName;

  /// The advertisement carried the ring's command service UUID, which is a
  /// stronger signal than the name and survives a blank local name.
  final bool matchedByService;

  /// The operating system already holds a connection to this peripheral, so
  /// it never appears in a normal scan.
  final bool alreadyConnected;

  String get id => device.remoteId.str;

  bool get isRecognised => matchedByName || matchedByService;

  String get displayName => name.isNotEmpty ? name : 'Unnamed device';

  factory DiscoveredRing.fromScanResult(ScanResult result) {
    // CoreBluetooth often leaves platformName empty until a device has been
    // connected once, so the advertised local name is the better source.
    final advertised = result.advertisementData.advName;
    final name = advertised.isNotEmpty
        ? advertised
        : result.device.platformName;

    final services = result.advertisementData.serviceUuids
        .map((uuid) => uuid.str128.toLowerCase())
        .toSet();

    return DiscoveredRing(
      device: result.device,
      name: name,
      rssi: result.rssi,
      matchedByName: isColmiRingName(name),
      matchedByService:
          services.contains(ColmiUuids.serviceV1) ||
          services.contains(ColmiUuids.serviceV2),
    );
  }
}

/// Talks to the ring over **both** of its GATT services.
///
/// The classic `6e40fff0` service carries fixed 16-byte commands. Sleep, SpO2
/// history, skin temperature and alarms are only reachable on the second
/// `de5bf728` service, which uses variable-length CRC-checked frames that
/// fragment across notifications. Binding one and not the other leaves half
/// the ring unreadable, so both are discovered on connect and their
/// notifications are merged into a single decoded frame stream.
class ColmiBleClient {
  ColmiBleClient();

  /// How long to wait for the platform's Bluetooth adapter to report a
  /// settled state before giving up on it.
  static const _adapterSettleTimeout = Duration(seconds: 5);

  /// The same wait when someone may be reading a permission prompt. Apple
  /// platforms ask on first use and report `unknown` until it is answered.
  static const _permissionPromptTimeout = Duration(minutes: 1);

  /// How often, and how many times, to offer a write again while the system's
  /// outgoing queue is full.
  static const _writeRetryDelay = Duration(milliseconds: 50);
  static const _maxWriteRetries = 20;

  final _frames = StreamController<ColmiFrame>.broadcast();
  final _connection = StreamController<RingConnectionState>.broadcast();
  final _reassembler = ColmiV2Reassembler();

  /// Writes are serialised — the ring silently drops overlapping requests.
  final Queue<_PendingWrite> _writeQueue = Queue();
  bool _draining = false;

  BluetoothDevice? _device;
  BluetoothCharacteristic? _writeV1;
  BluetoothCharacteristic? _writeV2;
  StreamSubscription<List<int>>? _notifyV1Subscription;
  StreamSubscription<List<int>>? _notifyV2Subscription;
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;

  RingConnectionState _state = RingConnectionState.disconnected;

  /// True while the app wants a standing link to [_device]. The operating
  /// system holds a pending connection for as long as this is set, and
  /// re-establishes it whenever the ring comes back into range.
  bool _watching = false;

  /// Bumped whenever the link drops, so a session set-up that was still
  /// discovering services when it happened abandons its results.
  int _linkGeneration = 0;
  bool _linkWasUp = false;

  /// Completed when the next session is ready; only set while [connect] is
  /// waiting for one.
  Completer<void>? _sessionReady;

  String? _firmwareRevision;
  String? _hardwareRevision;

  List<String> _serviceUuids = const [];

  Stream<ColmiFrame> get frames => _frames.stream;
  Stream<RingConnectionState> get connectionState => _connection.stream;

  RingConnectionState get state => _state;
  BluetoothDevice? get device => _device;
  String? get firmwareRevision => _firmwareRevision;
  String? get hardwareRevision => _hardwareRevision;

  /// Every GATT service the ring offered on the current link, as
  /// flutter_blue_plus names them: four hex digits for the standard ones, the
  /// full UUID for the rest.
  List<String> get serviceUuids => _serviceUuids;

  /// True once the link is up *and* the command service is bound — the point
  /// at which writes can actually reach the ring. The link alone is not
  /// enough: between the two, every write would fail.
  bool get isConnected =>
      _state == RingConnectionState.connected &&
      _writeV1 != null &&
      (_device?.isConnected ?? false);

  /// True once the big-data service is bound. Sleep, SpO2 history and
  /// temperature are unavailable when this is false, and the UI says so
  /// rather than showing empty charts.
  bool get supportsBigData => _writeV2 != null;

  void _emitState(RingConnectionState next) {
    if (next == _state) return;
    _state = next;
    DebugTrace.log('LINK ${next.name}');
    if (!_connection.isClosed) _connection.add(next);
  }

  /// What the link is doing when nothing is scanning over it.
  RingConnectionState get _restingState {
    if (isConnected) return RingConnectionState.connected;
    return _watching
        ? RingConnectionState.reconnecting
        : RingConnectionState.disconnected;
  }

  Future<void> ensureBluetoothReady() => _awaitAdapter(_adapterSettleTimeout);

  Future<void> _awaitAdapter(Duration settleTimeout) async {
    final supported = await FlutterBluePlus.isSupported;
    debugPrint('BLE adapter check: isSupported=$supported');
    if (supported == false) {
      throw const RingException('Bluetooth is not supported on this device.');
    }
    // The adapter reports `unknown` until the platform stack has finished
    // starting, and `turningOn` while it does. On macOS that settles a moment
    // after launch, so taking the first value misreads a healthy adapter as
    // off. Wait for a settled state instead, and treat a silent adapter as
    // unavailable rather than hanging the connect.
    final adapter = await FlutterBluePlus.adapterState
        .firstWhere(
          (state) =>
              state != BluetoothAdapterState.unknown &&
              state != BluetoothAdapterState.turningOn,
        )
        .timeout(settleTimeout, onTimeout: () => BluetoothAdapterState.unknown);
    debugPrint('BLE adapter check: state=${adapter.name}');
    switch (adapter) {
      case BluetoothAdapterState.on:
        return;
      case BluetoothAdapterState.unauthorized:
        throw const RingException(
          'RingBuddy is not allowed to use Bluetooth. Turn it on for '
          'RingBuddy in system settings, then try again.',
        );
      case BluetoothAdapterState.unknown:
        throw const RingException(
          'Bluetooth did not respond. Check that RingBuddy is allowed to use '
          'it, then try again.',
        );
      case BluetoothAdapterState.unavailable ||
          BluetoothAdapterState.turningOn ||
          BluetoothAdapterState.turningOff ||
          BluetoothAdapterState.off:
        throw const RingException('Turn on Bluetooth to reach your ring.');
    }
  }

  /// Scans for nearby devices, emitting the growing result set as it goes.
  ///
  /// Everything in range is reported, not just recognised rings. Apple
  /// platforms frequently withhold a peripheral's name until it has been
  /// connected once, so a filter that trusts the name alone can make the
  /// user's own ring invisible. Callers decide what to surface; the ring's
  /// service UUID and name are both offered as evidence.
  Stream<List<DiscoveredRing>> scan({
    Duration timeout = const Duration(seconds: 15),
  }) async* {
    await _awaitAdapter(_permissionPromptTimeout);
    _emitState(RingConnectionState.scanning);

    final found = <String, DiscoveredRing>{};
    final controller = StreamController<List<DiscoveredRing>>();
    Timer? deadline;

    final subscription = FlutterBluePlus.onScanResults.listen((results) {
      var changed = false;
      for (final result in results) {
        final ring = DiscoveredRing.fromScanResult(result);
        final previous = found[ring.id];
        // Keep updating: RSSI moves, and a name often arrives late.
        if (previous == null ||
            previous.rssi != ring.rssi ||
            (previous.name.isEmpty && ring.name.isNotEmpty)) {
          // Only recognised devices are worth logging individually; a busy
          // room turns a full dump into noise. The scan summary reports the
          // total either way.
          if (previous == null && ring.isRecognised) {
            // The advertisement is dumped whole because some rings in this
            // family carry their charge in it, and it is the one battery
            // source that can be read without the vendor command — which on
            // this firmware answers a flat 100.
            final manufacturer = result
                .advertisementData
                .manufacturerData
                .entries
                .map(
                  (e) =>
                      '0x${e.key.toRadixString(16)}='
                      '${DebugTrace.hex(e.value)}',
                )
                .join(' ');
            final serviceData = result.advertisementData.serviceData.entries
                .map((e) => '${e.key.str}=${DebugTrace.hex(e.value)}')
                .join(' ');
            debugPrint(
              'BLE ring found: id=${ring.id} name="${ring.name}" '
              'rssi=${ring.rssi} '
              'byName=${ring.matchedByName} '
              'byService=${ring.matchedByService} '
              'manufacturerData=[$manufacturer] '
              'serviceData=[$serviceData]',
            );
          }
          found[ring.id] = ring;
          changed = true;
        }
      }
      if (changed && !controller.isClosed) {
        controller.add(_sorted(found));
      }
    });

    // Apple platforms exclude peripherals the system is already connected to
    // from scan results, and a connected peripheral stops advertising — so a
    // ring paired elsewhere on this Mac is invisible to a plain scan. Ask
    // CoreBluetooth for them by service UUID instead.
    try {
      final system = await FlutterBluePlus.systemDevices([
        Guid(ColmiUuids.serviceV1),
        Guid(ColmiUuids.serviceV2),
      ]);
      for (final device in system) {
        debugPrint(
          'BLE system device: id=${device.remoteId.str} '
          'name="${device.platformName}" (already connected)',
        );
        found[device.remoteId.str] = DiscoveredRing(
          device: device,
          name: device.platformName,
          rssi: 0,
          matchedByName: isColmiRingName(device.platformName),
          // Android ignores the service filter and returns every connected
          // peripheral, so there only the name says anything.
          matchedByService: defaultTargetPlatform != TargetPlatform.android,
          alreadyConnected: true,
        );
      }
      if (found.isNotEmpty && !controller.isClosed) {
        controller.add(_sorted(found));
      }
    } on Exception catch (error) {
      debugPrint('systemDevices lookup failed: $error');
    }

    // Do not await the scan's completion — results should reach the UI as
    // they arrive, not in one batch when the window closes.
    unawaited(
      FlutterBluePlus.startScan(timeout: timeout).catchError((Object error) {
        debugPrint('startScan failed: $error');
        if (!controller.isClosed) controller.addError(error);
      }),
    );

    deadline = Timer(timeout, () {
      if (!controller.isClosed) controller.close();
    });

    try {
      yield* controller.stream;
    } finally {
      deadline.cancel();
      await subscription.cancel();
      // Not awaited: a scan cancelled before its results were listened to
      // would never see this complete, and the radio would keep scanning.
      unawaited(controller.close());
      try {
        await FlutterBluePlus.stopScan();
      } on Exception catch (error) {
        debugPrint('stopScan failed: $error');
      }
      debugPrint(
        'BLE scan finished: ${found.length} device(s) seen, '
        '${found.values.where((r) => r.isRecognised).length} recognised',
      );
      if (_state == RingConnectionState.scanning) _emitState(_restingState);
    }
  }

  /// Recognised rings first, then by signal strength.
  List<DiscoveredRing> _sorted(Map<String, DiscoveredRing> found) {
    return found.values.toList()..sort((a, b) {
      if (a.isRecognised != b.isRecognised) {
        return a.isRecognised ? -1 : 1;
      }
      return b.rssi.compareTo(a.rssi);
    });
  }

  /// Connects to [device] and waits until it is ready for commands.
  ///
  /// Used when pairing, where the person is watching and needs an answer.
  /// The link it leaves behind is a standing one, exactly as [watch] makes:
  /// once paired, the ring reconnects on its own.
  Future<void> connect(
    BluetoothDevice device, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    await _releaseOtherDevice(device);
    final ready = Completer<void>();
    _sessionReady = ready;
    try {
      await watch(device);
    } on Exception {
      if (identical(_sessionReady, ready)) _sessionReady = null;
      rethrow;
    }
    if (isConnected) {
      if (identical(_sessionReady, ready)) _sessionReady = null;
      return;
    }
    try {
      await ready.future.timeout(timeout);
    } on TimeoutException {
      if (identical(_sessionReady, ready)) _sessionReady = null;
      await disconnect();
      throw const RingException(
        "Couldn't reach the ring. Bring it closer and try again.",
      );
    }
  }

  /// Keeps a standing connection to [device] without waiting for it.
  ///
  /// This is the operating system's auto-connect rather than a retry loop:
  /// CoreBluetooth holds a connect request that never times out, and Android
  /// reconnects an auto-connect GATT client in the background. Either way
  /// the ring is picked up whenever it is in range, including after the app
  /// was backgrounded or the ring walked out of range and came back — with
  /// no timer here guessing when to try again. Every time the link comes up,
  /// [_onLinkState] binds the services afresh.
  ///
  /// Safe to call repeatedly; it only re-arms what is missing.
  Future<void> watch(BluetoothDevice device) async {
    await _releaseOtherDevice(device);
    final alreadyWatching = _watching && _device?.remoteId == device.remoteId;
    _device = device;
    _watching = true;

    if (!alreadyWatching) {
      _reassembler.reset();
      await _connectionSubscription?.cancel();
      _connectionSubscription = device.connectionState.listen(_onLinkState);
      _emitState(_restingState);
    }

    if (!device.isAutoConnectEnabled) {
      // `mtu: null` is required with auto-connect; the session set-up asks
      // for a larger MTU itself once the link is up.
      await device.connect(autoConnect: true, mtu: null);
    }
  }

  /// Lets go of whichever device was in use before [next], if it was another.
  ///
  /// What was read from that device goes with it. A ring that does not report
  /// its own revision must come up as unknown rather than as the ring before
  /// it, because the revision decides which firmware files are accepted.
  Future<void> _releaseOtherDevice(BluetoothDevice next) async {
    if (_device == null || _device!.remoteId == next.remoteId) return;
    await disconnect();
    _device = null;
    _firmwareRevision = null;
    _hardwareRevision = null;
    _serviceUuids = const [];
  }

  void _onLinkState(BluetoothConnectionState state) {
    final device = _device;
    if (device == null) return;
    if (state == BluetoothConnectionState.connected) {
      _linkWasUp = true;
      unawaited(_setUpSession(device));
    } else if (state == BluetoothConnectionState.disconnected) {
      final dropped = _linkWasUp;
      _linkWasUp = false;
      _linkGeneration++;
      _releaseCharacteristics();
      _emitState(_restingState);
      // Apple platforms re-issue an auto-connect themselves; this covers a
      // link that was dropped without one armed, so "watching" stays true
      // to its word. Only after a real drop: the stream's initial
      // "disconnected" arrives while [watch] is still arming.
      if (dropped && _watching && !device.isAutoConnectEnabled) {
        device.connect(autoConnect: true, mtu: null).catchError((Object e) {
          debugPrint('Re-arming auto-connect failed: $e');
        });
      }
    }
  }

  /// Everything between "the radio link is up" and "commands can be sent".
  Future<void> _setUpSession(BluetoothDevice device) async {
    final generation = ++_linkGeneration;
    _emitState(RingConnectionState.connecting);
    try {
      // A larger MTU keeps big-data frames from fragmenting excessively.
      if (defaultTargetPlatform == TargetPlatform.android) {
        try {
          await device.requestMtu(247);
        } on Exception catch (error) {
          debugPrint('MTU negotiation declined: $error');
        }
      }

      final services = await device.discoverServices();
      // One line per connection, and the map of what this firmware actually
      // offers. RT09_3.10.22 carries no standard battery service (180f), so
      // the vendor command is the only way to read the charge; the list is
      // kept for the battery page, which shows it.
      _serviceUuids = [for (final service in services) service.uuid.str];
      debugPrint('BLE services: ${_serviceUuids.join(', ')}');
      if (generation != _linkGeneration) return;
      await _bindV1(services);
      await _bindV2(services);
      await _readDeviceInfo(services);
      if (generation != _linkGeneration) return;

      if (_writeV1 == null) {
        throw const RingException(
          'This device does not expose the ring command service.',
        );
      }

      _emitState(RingConnectionState.connected);
      final ready = _sessionReady;
      _sessionReady = null;
      ready?.complete();
    } on Exception catch (error) {
      if (generation != _linkGeneration) return;
      debugPrint('Ring session set-up failed: $error');
      final waiter = _sessionReady;
      _sessionReady = null;
      if (waiter != null) {
        // Someone is pairing and waiting on exactly this attempt. Give them
        // the failure and stop, rather than silently retrying a device that
        // may not be a ring at all.
        await disconnect();
        waiter.completeError(error);
        return;
      }
      // A standing link to a ring we already know. Drop this half-open link
      // and let auto-connect bring it back; a link left up with nothing
      // bound would sit there looking connected while every write failed.
      _releaseCharacteristics();
      try {
        await device.disconnect();
      } on Exception catch (disconnectError) {
        debugPrint('Dropping half-open link failed: $disconnectError');
      }
      await Future<void>.delayed(const Duration(seconds: 5));
      if (_watching && identical(_device, device)) {
        try {
          await device.connect(autoConnect: true, mtu: null);
        } on Exception catch (reconnectError) {
          debugPrint('Re-arming auto-connect failed: $reconnectError');
        }
      }
    }
  }

  BluetoothService? _findService(List<BluetoothService> services, String uuid) {
    for (final service in services) {
      if (service.uuid.str128.toLowerCase() == uuid) return service;
    }
    return null;
  }

  BluetoothCharacteristic? _findCharacteristic(
    BluetoothService service,
    String uuid,
  ) {
    for (final characteristic in service.characteristics) {
      if (characteristic.uuid.str128.toLowerCase() == uuid) {
        return characteristic;
      }
    }
    return null;
  }

  Future<void> _bindV1(List<BluetoothService> services) async {
    final service = _findService(services, ColmiUuids.serviceV1);
    if (service == null) return;

    _writeV1 = _findCharacteristic(service, ColmiUuids.writeV1);
    _describeWrite('V1', _writeV1);
    final notify = _findCharacteristic(service, ColmiUuids.notifyV1);
    if (notify == null) {
      throw const RingException(
        'The ring is missing its notification channel.',
      );
    }

    await notify.setNotifyValue(true);
    await _notifyV1Subscription?.cancel();
    _notifyV1Subscription = notify.onValueReceived.listen(_handleV1Value);
  }

  /// Binds the big-data service. Its absence is not fatal — older firmware
  /// exposes only V1 — but it does mean no sleep data, which the caller
  /// surfaces through [supportsBigData].
  Future<void> _bindV2(List<BluetoothService> services) async {
    final service = _findService(services, ColmiUuids.serviceV2);
    if (service == null) {
      debugPrint('Ring has no big-data service; sleep will be unavailable.');
      return;
    }

    _writeV2 = _findCharacteristic(service, ColmiUuids.writeV2);
    _describeWrite('V2', _writeV2);
    final notify = _findCharacteristic(service, ColmiUuids.notifyV2);
    if (notify == null) {
      throw const RingException(
        'The ring is missing its notification channel.',
      );
    }

    await notify.setNotifyValue(true);
    await _notifyV2Subscription?.cancel();
    _notifyV2Subscription = notify.onValueReceived.listen(_handleV2Value);
  }

  /// Reports what a write characteristic actually supports.
  ///
  /// Worth a line in the log because the failure it predicts is invisible:
  /// a ring whose characteristic advertises neither write mode stays happily
  /// connected while every command is discarded, which looks like "sync does
  /// nothing" rather than like an error.
  void _describeWrite(String label, BluetoothCharacteristic? characteristic) {
    if (characteristic == null) {
      debugPrint('BLE $label write characteristic missing.');
      return;
    }
    final props = characteristic.properties;
    debugPrint(
      'BLE $label write bound: withoutResponse=${props.writeWithoutResponse} '
      'withResponse=${props.write}',
    );
  }

  Future<void> _readDeviceInfo(List<BluetoothService> services) async {
    final service = _findService(services, ColmiUuids.deviceInfoService);
    if (service == null) return;
    try {
      final firmware = _findCharacteristic(
        service,
        ColmiUuids.firmwareRevision,
      );
      if (firmware != null) {
        _firmwareRevision = String.fromCharCodes(await firmware.read()).trim();
      }
      final hardware = _findCharacteristic(
        service,
        ColmiUuids.hardwareRevision,
      );
      if (hardware != null) {
        _hardwareRevision = String.fromCharCodes(await hardware.read()).trim();
      }
    } on Exception catch (error) {
      debugPrint('Device info unavailable: $error');
    }
  }

  void _handleV1Value(List<int> value) {
    final frame = ColmiV1Codec.decode(Uint8List.fromList(value));
    if (frame != null && !_frames.isClosed) _frames.add(frame);
  }

  void _handleV2Value(List<int> value) {
    if (_frames.isClosed) return;
    for (final frame in _reassembler.add(value)) {
      _frames.add(frame);
    }
  }

  /// Queues a fixed-length command on the V1 service.
  Future<void> sendV1(Uint8List packet) => _enqueue(packet, ColmiTransport.v1);

  /// Queues a big-data frame on the V2 service.
  Future<void> sendV2(Uint8List frame) => _enqueue(frame, ColmiTransport.v2);

  /// Queues a V2 frame too large for a single GATT write.
  ///
  /// Only the firmware upload needs this: its blocks are just over a
  /// kilobyte, where every other frame the app sends fits in one write. The
  /// ring reassembles by the length in the frame header, so where the splits
  /// fall is ours to choose — what matters is that no other write lands
  /// between them, which the shared queue already guarantees.
  Future<void> sendV2Fragmented(Uint8List frame) async {
    final limit = _fragmentBytes;
    if (frame.length <= limit) return sendV2(frame);

    final writes = <Future<void>>[];
    for (var offset = 0; offset < frame.length; offset += limit) {
      final end = offset + limit < frame.length ? offset + limit : frame.length;
      writes.add(
        _enqueue(Uint8List.sublistView(frame, offset, end), ColmiTransport.v2),
      );
    }
    await Future.wait(writes);
  }

  /// The most one GATT write can carry on this link.
  ///
  /// Three bytes of every packet are ATT header. The floor is the 23-byte
  /// default MTU every link starts at; the ceiling is what the reference
  /// flasher uses, and a ring that accepts a larger MTU has not been seen to
  /// accept larger writes reliably.
  int get _fragmentBytes {
    final mtu = _device?.mtuNow ?? 23;
    return (mtu - 3).clamp(20, 200);
  }

  Future<void> _enqueue(Uint8List data, ColmiTransport transport) {
    DebugTrace.log('TX ${transport.name} ${DebugTrace.hex(data)}');
    final pending = _PendingWrite(data, transport);
    _writeQueue.add(pending);
    unawaited(_drain());
    return pending.completer.future;
  }

  Future<void> _drain() async {
    if (_draining) return;
    _draining = true;
    try {
      while (_writeQueue.isNotEmpty) {
        final pending = _writeQueue.removeFirst();
        try {
          await _write(pending.data, pending.transport);
          pending.completer.complete();
        } on Exception catch (error, stackTrace) {
          pending.completer.completeError(error, stackTrace);
        }
        // The ring needs a beat between writes or it drops the second one.
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
    } finally {
      _draining = false;
    }
  }

  Future<void> _write(Uint8List data, ColmiTransport transport) async {
    final characteristic = transport == ColmiTransport.v1 ? _writeV1 : _writeV2;
    if (characteristic == null || !isConnected) {
      throw RingException(
        transport == ColmiTransport.v2
            ? 'This ring does not support sleep and temperature history.'
            : 'The ring is not connected.',
      );
    }
    // Firmware revisions disagree about which write type the characteristic
    // advertises. Asking for one the ring does not support fails silently on
    // Apple platforms and errors on Android — either way the ring stays
    // connected while every command falls on the floor, which reads as "sync
    // does nothing" rather than as a failure. Take the mode from the
    // characteristic instead of assuming it.
    final properties = characteristic.properties;
    if (!properties.writeWithoutResponse && !properties.write) {
      throw const RingException('The ring command channel is not writable.');
    }
    final withoutResponse = properties.writeWithoutResponse;
    for (var attempt = 0; ; attempt++) {
      try {
        await characteristic.write(data, withoutResponse: withoutResponse);
        return;
      } on PlatformException catch (error) {
        // Apple platforms refuse an unacknowledged write while their queue is
        // full. Nothing was sent, so offering the same bytes again is safe.
        final queueFull =
            error.message?.contains('canSendWriteWithoutResponse') ?? false;
        if (!queueFull || attempt >= _maxWriteRetries) rethrow;
        await Future<void>.delayed(_writeRetryDelay);
      }
    }
  }

  /// Drops the link and stops the operating system from re-establishing it.
  Future<void> disconnect() async {
    _watching = false;
    _linkWasUp = false;
    _linkGeneration++;
    final waiter = _sessionReady;
    _sessionReady = null;
    while (_writeQueue.isNotEmpty) {
      _writeQueue.removeFirst().completer.completeError(
        const RingException('Connection ended before the command was sent.'),
      );
    }
    await _notifyV1Subscription?.cancel();
    await _notifyV2Subscription?.cancel();
    await _connectionSubscription?.cancel();
    _notifyV1Subscription = null;
    _notifyV2Subscription = null;
    _connectionSubscription = null;
    // Unconditional: a ring that is out of range still has a pending
    // auto-connect request, and only a disconnect cancels it.
    try {
      await _device?.disconnect();
    } on Exception catch (error) {
      debugPrint('Disconnect failed: $error');
    }
    _releaseCharacteristics();
    _emitState(RingConnectionState.disconnected);
    waiter?.completeError(const RingException('Connection cancelled.'));
  }

  void _releaseCharacteristics() {
    _writeV1 = null;
    _writeV2 = null;
    _reassembler.reset();
  }

  Future<void> dispose() async {
    await disconnect();
    await _frames.close();
    await _connection.close();
  }
}

class _PendingWrite {
  _PendingWrite(this.data, this.transport);

  final Uint8List data;
  final ColmiTransport transport;
  final Completer<void> completer = Completer<void>();
}

/// A failure worth showing the user verbatim.
class RingException implements Exception {
  const RingException(this.message);

  final String message;

  @override
  String toString() => message;
}
