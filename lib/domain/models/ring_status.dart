import 'package:ring_companion/data/colmi/colmi_ble_client.dart';
import 'package:ring_companion/data/colmi/colmi_sync_engine.dart';
import 'package:ring_companion/domain/models/ring_finish.dart';
import 'package:ring_companion/domain/models/samples.dart';

class RingStatus {
  const RingStatus({
    this.dataRevision = 0,
    this.connection = RingConnectionState.disconnected,
    this.searchingSince,
    this.deviceName,
    this.deviceId,
    this.firmwareRevision,
    this.hardwareRevision,
    this.finish,
    this.battery,
    this.batteryReadAt,
    this.batteryReply,
    this.charging = false,
    this.gattServices = const [],
    this.supportsBigData = true,
    this.sync = const SyncProgress.idle(),
    this.live,
    this.sensors = const RingSensorSettings(),
    this.errorMessage,
    this.liveHeartRateActive = false,
    this.liveSpO2Active = false,
    this.rawSensorActive = false,
    this.liveHeartRateMessage,
  });

  /// Advances only after local metrics and derived scores have settled.
  final int dataRevision;
  final RingConnectionState connection;

  /// When the app started waiting for a ring it cannot reach. Null while
  /// connected, or while nothing is looking for the ring.
  final DateTime? searchingSince;

  final String? deviceName;
  final String? deviceId;
  final String? firmwareRevision;

  /// The ring's own model and board revision, e.g. `RT09_V3.1`. The only
  /// thing that says which firmware images belong to it.
  final String? hardwareRevision;

  /// What the user said their ring looks like, or null if they have not been
  /// asked yet. The ring cannot tell us, so null is a real state and not a
  /// missing value to paper over with a default.
  final RingFinish? finish;

  final int? battery;

  /// When [battery] was read. The level survives restarts and disconnects,
  /// so without this a figure from days ago reads as the current charge.
  final DateTime? batteryReadAt;

  /// The ring's last answer to the battery command, as hex, exactly as it
  /// arrived. Kept beside the decoded [battery] so the two can be compared
  /// when the figure looks wrong: it is the only way to tell a ring that
  /// reports 100 from a decoder that reads the wrong byte.
  final String? batteryReply;
  final bool charging;

  /// The GATT services the ring offered on this link. Empty until it has
  /// connected once this run.
  final List<String> gattServices;

  /// False when the ring exposes no big-data service, meaning sleep, SpO2
  /// history and temperature are genuinely unavailable rather than empty.
  final bool supportsBigData;

  final SyncProgress sync;
  final LiveReading? live;
  final RingSensorSettings sensors;
  final String? errorMessage;

  final bool liveHeartRateActive;
  final bool liveSpO2Active;
  final bool rawSensorActive;

  /// Human-readable state while a live HR session is running.
  final String? liveHeartRateMessage;

  bool get isConnected => connection == RingConnectionState.connected;
  bool get isPaired => deviceId != null;

  /// Paired and wanted, but not ready yet: the app is waiting for the ring to
  /// come into range, or setting up a link that just came up.
  bool get isSearching =>
      connection == RingConnectionState.reconnecting ||
      connection == RingConnectionState.connecting;

  /// How long to wait before a missing ring is worth advice. Walking to the
  /// next room and back should not raise any.
  static const _unreachableAfter = Duration(minutes: 2);

  /// Whether the ring has been out of reach long enough at [now] that waiting
  /// is unlikely to be all it needs. An error has its own explanation.
  bool isUnreachableAt(DateTime now) {
    final since = searchingSince;
    return isPaired &&
        !isConnected &&
        errorMessage == null &&
        since != null &&
        now.difference(since) >= _unreachableAfter;
  }

  RingStatus copyWith({
    int? dataRevision,
    RingConnectionState? connection,
    DateTime? searchingSince,
    bool clearSearchingSince = false,
    String? deviceName,
    String? deviceId,
    String? firmwareRevision,
    String? hardwareRevision,
    RingFinish? finish,
    int? battery,
    DateTime? batteryReadAt,
    String? batteryReply,
    bool? charging,
    List<String>? gattServices,
    bool? supportsBigData,
    SyncProgress? sync,
    LiveReading? live,
    RingSensorSettings? sensors,
    String? errorMessage,
    bool clearError = false,
    bool? liveHeartRateActive,
    bool? liveSpO2Active,
    bool? rawSensorActive,
    String? liveHeartRateMessage,
    bool clearLiveHeartRateMessage = false,
  }) {
    return RingStatus(
      dataRevision: dataRevision ?? this.dataRevision,
      connection: connection ?? this.connection,
      searchingSince: clearSearchingSince
          ? null
          : (searchingSince ?? this.searchingSince),
      deviceName: deviceName ?? this.deviceName,
      deviceId: deviceId ?? this.deviceId,
      firmwareRevision: firmwareRevision ?? this.firmwareRevision,
      hardwareRevision: hardwareRevision ?? this.hardwareRevision,
      finish: finish ?? this.finish,
      battery: battery ?? this.battery,
      batteryReadAt: batteryReadAt ?? this.batteryReadAt,
      batteryReply: batteryReply ?? this.batteryReply,
      charging: charging ?? this.charging,
      gattServices: gattServices ?? this.gattServices,
      supportsBigData: supportsBigData ?? this.supportsBigData,
      sync: sync ?? this.sync,
      live: live ?? this.live,
      sensors: sensors ?? this.sensors,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      liveHeartRateActive: liveHeartRateActive ?? this.liveHeartRateActive,
      liveSpO2Active: liveSpO2Active ?? this.liveSpO2Active,
      rawSensorActive: rawSensorActive ?? this.rawSensorActive,
      liveHeartRateMessage: clearLiveHeartRateMessage
          ? null
          : (liveHeartRateMessage ?? this.liveHeartRateMessage),
    );
  }
}
