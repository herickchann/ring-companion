import 'package:colmi_portal/data/colmi/colmi_ble_client.dart';
import 'package:colmi_portal/data/colmi/colmi_sync_engine.dart';
import 'package:colmi_portal/domain/models/samples.dart';

class RingStatus {
  const RingStatus({
    this.connection = RingConnectionState.disconnected,
    this.deviceName,
    this.deviceId,
    this.firmwareRevision,
    this.battery,
    this.batteryReadAt,
    this.charging = false,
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

  final RingConnectionState connection;
  final String? deviceName;
  final String? deviceId;
  final String? firmwareRevision;
  final int? battery;

  /// When [battery] was read. The level survives restarts and disconnects,
  /// so without this a figure from days ago reads as the current charge.
  final DateTime? batteryReadAt;
  final bool charging;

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

  RingStatus copyWith({
    RingConnectionState? connection,
    String? deviceName,
    String? deviceId,
    String? firmwareRevision,
    int? battery,
    DateTime? batteryReadAt,
    bool? charging,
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
      connection: connection ?? this.connection,
      deviceName: deviceName ?? this.deviceName,
      deviceId: deviceId ?? this.deviceId,
      firmwareRevision: firmwareRevision ?? this.firmwareRevision,
      battery: battery ?? this.battery,
      batteryReadAt: batteryReadAt ?? this.batteryReadAt,
      charging: charging ?? this.charging,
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
