/// Colmi / Yawell smart-ring BLE protocol constants for the R02–R12 family.
///
/// Verified against the Gadgetbridge `YawellRing*` sources, which are derived
/// from captured QRing traffic, and the `colmi_r02_client` packet docs.
///
/// The ring exposes two independent GATT services:
///  * **V1** (`6e40fff0`) carries the fixed 16-byte command protocol.
///  * **V2** (`de5bf728`) carries the variable-length "big data" protocol that
///    holds sleep, SpO2 history, skin temperature and alarms.
///
/// Both must be discovered and subscribed for the ring to be fully readable.
library;

class ColmiUuids {
  ColmiUuids._();

  /// Classic command service.
  static const serviceV1 = '6e40fff0-b5a3-f393-e0a9-e50e24dcca9e';
  static const writeV1 = '6e400002-b5a3-f393-e0a9-e50e24dcca9e';
  static const notifyV1 = '6e400003-b5a3-f393-e0a9-e50e24dcca9e';

  /// Big-data service. Sleep, SpO2 history, temperature and alarms live here.
  static const serviceV2 = 'de5bf728-d711-4e47-af26-65e3012a5dc7';
  static const notifyV2 = 'de5bf729-d711-4e47-af26-65e3012a5dc7';
  static const writeV2 = 'de5bf72a-d711-4e47-af26-65e3012a5dc7';

  static const deviceInfoService = '0000180a-0000-1000-8000-00805f9b34fb';
  static const firmwareRevision = '00002a26-0000-1000-8000-00805f9b34fb';
  static const hardwareRevision = '00002a27-0000-1000-8000-00805f9b34fb';
}

/// Command bytes on the V1 service. Byte 0 of every 16-byte packet.
class ColmiCommand {
  ColmiCommand._();

  static const setDateTime = 0x01;
  static const battery = 0x03;
  static const phoneName = 0x04;
  static const displayPref = 0x05;
  static const powerOff = 0x08;
  static const preferences = 0x0a;
  static const syncHeartRate = 0x15;
  static const autoHeartRatePref = 0x16;
  static const realtimeHeartRate = 0x1e;
  static const goals = 0x21;
  static const autoSpO2Pref = 0x2c;
  static const packetSize = 0x2f;
  static const autoStressPref = 0x36;
  static const syncStress = 0x37;
  static const autoHrvPref = 0x38;
  static const syncHrv = 0x39;
  static const autoTemperaturePref = 0x3a;
  static const syncActivity = 0x43;
  static const findDevice = 0x50;
  static const manualHeartRate = 0x69;
  static const manualHeartRateStop = 0x6a;
  static const notification = 0x73;
  static const rawSensor = 0xa1;
  static const bigDataV2 = 0xbc;
  static const factoryReset = 0xff;
}

/// Sub-types carried in byte 1 of a big-data (`0xBC`) frame.
class ColmiBigDataType {
  ColmiBigDataType._();

  static const temperature = 0x25;
  static const sleep = 0x27;
  static const spO2 = 0x2a;
  static const alarm = 0x2c;
}

/// Steps of the firmware upload, carried in byte 1 of a `0xBC` frame in the
/// place a [ColmiBigDataType] normally occupies.
///
/// The conversation is strictly turn-taking: the ring answers each step with
/// an empty frame of the same type, and the next step only goes out once that
/// answer arrives. Reverse-engineered from the ATC_RF03_Ring flasher, which
/// was in turn derived from the vendor app's own traffic.
class ColmiOtaStep {
  ColmiOtaStep._();

  /// Opens the upload. Empty payload.
  static const begin = 0x01;

  /// Declares what is about to be sent: length, CRC and checksum of the
  /// whole image. The ring decides here whether it will accept it.
  static const declare = 0x02;

  /// One numbered block of firmware.
  static const block = 0x03;

  /// No blocks left. The ring verifies what it received.
  static const complete = 0x04;

  /// Install and restart. Not acknowledged — the ring drops the link.
  static const reboot = 0x05;
}

/// Read/write/delete selector shared by every `auto*Pref` command.
class ColmiPrefOp {
  ColmiPrefOp._();

  static const read = 0x01;
  static const write = 0x02;
  static const delete = 0x03;
}

/// Unsolicited notification sub-types under [ColmiCommand.notification].
class ColmiNotificationType {
  ColmiNotificationType._();

  static const newHeartRateData = 0x01;
  static const newSpO2Data = 0x03;
  static const newStepsData = 0x04;
  static const batteryLevel = 0x0c;
  static const liveActivity = 0x12;
}

/// Frame sub-types within the [ColmiCommand.rawSensor] stream.
class ColmiRawSensorType {
  ColmiRawSensorType._();

  static const accelerometer = 0x03;
}

/// Sleep stage codes as emitted inside a `BIG_DATA_TYPE_SLEEP` payload.
class ColmiSleepStageCode {
  ColmiSleepStageCode._();

  static const light = 0x02;
  static const deep = 0x03;
  static const rem = 0x04;
  static const awake = 0x05;
}

class ColmiAlarmOp {
  ColmiAlarmOp._();

  static const read = 0x01;
  static const write = 0x02;
  static const flagEnabled = 0x80;
}

/// Real-time measurement selectors used with [ColmiCommand.manualHeartRate].
class ColmiRealtimeReading {
  ColmiRealtimeReading._();

  static const heartRate = 1;
  static const spO2 = 3;

  static const actionStart = 1;
  static const actionPause = 2;
  static const actionContinue = 3;
  static const actionStop = 4;
}

class ColmiLimits {
  ColmiLimits._();

  /// Fixed size of every V1 packet, checksum byte included.
  static const v1PacketLength = 16;

  /// Header size of a V2 big-data frame before the payload begins.
  static const v2HeaderLength = 6;

  /// Firmware is uploaded in 1 KiB blocks, each acknowledged before the next.
  static const otaBlockBytes = 0x400;

  /// The activity log's time index counts quarter-hours, 96 to a day.
  ///
  /// That is the unit of the index, not the length of a bucket. Every bucket
  /// read back — from an R09 on RT09_3.10.22, and in the captures behind the
  /// reference Python client — is a whole hour on an index that is a
  /// multiple of four. Use `ActivityIntervalSpan.bucketSpan` for the length.
  static const activityIntervalsPerDay = 96;
  static const activityIntervalMinutes = 15;

  /// The heart-rate log is 288 five-minute slots covering a full day, when the
  /// ring is logging every five minutes. It need not be: the interval is set
  /// through [ColmiCommand.autoHeartRatePref], and the header packet of a log
  /// response reports the one that log was actually recorded at.
  static const heartRateSamplesPerDay = 288;
  static const heartRateIntervalMinutes = 5;

  /// Log intervals the ring accepts, in minutes. A header byte outside this
  /// set is not an interval and is not trusted as one.
  static const logIntervalMinutes = [5, 10, 15, 30, 45, 60];

  /// Minutes in a day, the numerator for samples-per-day arithmetic.
  static const minutesPerDay = 1440;

  /// App input bounds, not verified R09 sensor limits or clinical cutoffs.
  /// A value outside this range remains unscored; its cause is unknown.
  static const minPlausibleBpm = 30;
  static const maxPlausibleBpm = 210;

  /// Stress, HRV and temperature all sample on a 30-minute grid.
  static const halfHourIntervalMinutes = 30;
  static const halfHourSamplesPerDay = 48;

  /// The furthest back the HRV log is asked for: today and six days before,
  /// the same range Gadgetbridge requests.
  static const hrvHistoryDaysAgo = 6;

  /// Stress/HRV packet 1 carries 12 values, later packets carry 13.
  static const firstLogPacketValues = 12;
  static const laterLogPacketValues = 13;

  /// Marker byte meaning "this log is empty", not an error.
  static const emptyLogMarker = 0xff;
}

/// Device-name patterns for the rings this protocol covers.
///
/// Matching is deliberately loose: these rings ship under several brands and
/// firmware revisions, and the name is only ever a hint. The advertised
/// service UUID is the authoritative signal, and the pairing screen lets the
/// user pick a device this never matches.
bool isColmiRingName(String name) {
  if (name.isEmpty) return false;
  final value = name.trim().toUpperCase();

  if (value.contains('COLMI') || value.contains('YAWELL')) return true;

  // R02_4101, R09_1234, and friends — a letter, digits, then a separator.
  if (RegExp(r'^(R\d{2}|H\d{2})([_\-\s].*)?$').hasMatch(value)) {
    return true;
  }

  return false;
}
