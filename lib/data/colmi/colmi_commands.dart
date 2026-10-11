import 'dart:typed_data';

import 'package:colmi_portal/data/colmi/colmi_constants.dart';
import 'package:colmi_portal/data/colmi/colmi_frames.dart';
import 'package:colmi_portal/domain/models/ring_alarm.dart';
import 'package:colmi_portal/domain/models/user_profile.dart';

int _toBcd(int value) => ((value ~/ 10) << 4) | (value % 10);

/// Every outbound packet the app can send, in one place.
///
/// V1 builders return a 16-byte checksummed packet; V2 builders return a
/// variable-length big-data frame. The client routes them by transport.
class ColmiCommands {
  ColmiCommands._();

  // ---------------------------------------------------------------- session

  /// Sets the ring's clock. Must be sent on every connect, before any history
  /// request — every historical response is dated relative to the ring's own
  /// clock, so a drifted ring silently misattributes whole days of data.
  static Uint8List setDateTime(DateTime now, {bool english = true}) {
    final local = now.toLocal();
    if (local.year < 2000) {
      throw ArgumentError.value(local.year, 'now', 'year must be >= 2000');
    }
    return ColmiV1Codec.build(ColmiCommand.setDateTime, [
      _toBcd(local.year % 100),
      _toBcd(local.month),
      _toBcd(local.day),
      _toBcd(local.hour),
      _toBcd(local.minute),
      _toBcd(local.second),
      english ? 1 : 0,
    ]);
  }

  static Uint8List battery() => ColmiV1Codec.build(ColmiCommand.battery);

  static Uint8List packetSize() =>
      ColmiV1Codec.build(ColmiCommand.packetSize, [0x02]);

  /// Shown on the ring's display when a notification arrives.
  static Uint8List phoneName(String name) {
    final bytes = name.codeUnits.take(13).toList();
    return ColmiV1Codec.build(ColmiCommand.phoneName, [0x02, ...bytes]);
  }

  /// Height, weight, age and sex drive the ring's own calorie and distance
  /// maths, so this has to be pushed or every derived figure is wrong.
  static Uint8List userProfile(UserProfile profile) {
    return ColmiV1Codec.build(ColmiCommand.preferences, [
      ColmiPrefOp.write,
      profile.heightCm.clamp(80, 250),
      profile.weightKg.clamp(20, 250),
      profile.age.clamp(5, 120),
      profile.sex.protocolValue,
    ]);
  }

  static Uint8List setGoals({required int stepGoal}) {
    final goal = stepGoal.clamp(1000, 100000);
    return ColmiV1Codec.build(ColmiCommand.goals, [
      ColmiPrefOp.write,
      (goal >> 8) & 0xff,
      goal & 0xff,
    ]);
  }

  static Uint8List readGoals() =>
      ColmiV1Codec.build(ColmiCommand.goals, [ColmiPrefOp.read]);

  // ------------------------------------------------------------ ring control

  /// Vibrates the ring so it can be found. `0x55 0xAA` is the magic payload.
  static Uint8List findDevice() =>
      ColmiV1Codec.build(ColmiCommand.findDevice, [0x55, 0xaa]);

  static Uint8List powerOff() =>
      ColmiV1Codec.build(ColmiCommand.powerOff, [0x01]);

  static Uint8List factoryReset() =>
      ColmiV1Codec.build(ColmiCommand.factoryReset, [0x01]);

  static Uint8List pushNotification(String title, String body) {
    final text = '$title: $body';
    return ColmiV1Codec.build(
      ColmiCommand.notification,
      [0x01, ...text.codeUnits.take(13)],
    );
  }

  // ------------------------------------------------------------- live sensors

  static Uint8List startRealtimeHeartRate() =>
      ColmiV1Codec.build(ColmiCommand.realtimeHeartRate, [0x01]);

  static Uint8List continueRealtimeHeartRate() =>
      ColmiV1Codec.build(ColmiCommand.realtimeHeartRate, [0x03]);

  static Uint8List stopRealtimeHeartRate() =>
      ColmiV1Codec.build(ColmiCommand.realtimeHeartRate, [0x02]);

  static Uint8List startManualMeasurement(int reading) =>
      ColmiV1Codec.build(ColmiCommand.manualHeartRate, [
        reading,
        ColmiRealtimeReading.actionStart,
      ]);

  static Uint8List continueManualMeasurement(int reading) =>
      ColmiV1Codec.build(ColmiCommand.manualHeartRate, [
        reading,
        ColmiRealtimeReading.actionContinue,
      ]);

  static Uint8List stopManualMeasurement(int reading) =>
      ColmiV1Codec.build(ColmiCommand.manualHeartRateStop, [reading, 0, 0]);

  static Uint8List startRawSensor() =>
      ColmiV1Codec.build(ColmiCommand.rawSensor, [0x04, 0x04]);

  static Uint8List stopRawSensor() =>
      ColmiV1Codec.build(ColmiCommand.rawSensor, [0x02]);

  // ------------------------------------------------------- sensor scheduling

  static Uint8List readAutoHeartRateInterval() =>
      ColmiV1Codec.build(ColmiCommand.autoHeartRatePref, [ColmiPrefOp.read]);

  /// `minutes` of 0 disables periodic heart-rate logging entirely.
  static Uint8List setAutoHeartRateInterval(int minutes) =>
      ColmiV1Codec.build(ColmiCommand.autoHeartRatePref, [
        ColmiPrefOp.write,
        minutes > 0 ? 0x01 : 0x00,
        minutes.clamp(0, 60),
      ]);

  static Uint8List readAutoSpO2() =>
      ColmiV1Codec.build(ColmiCommand.autoSpO2Pref, [ColmiPrefOp.read]);

  static Uint8List setAutoSpO2(bool enabled) => ColmiV1Codec.build(
        ColmiCommand.autoSpO2Pref,
        [ColmiPrefOp.write, enabled ? 0x01 : 0x00],
      );

  static Uint8List readAutoStress() =>
      ColmiV1Codec.build(ColmiCommand.autoStressPref, [ColmiPrefOp.read]);

  static Uint8List setAutoStress(bool enabled) => ColmiV1Codec.build(
        ColmiCommand.autoStressPref,
        [ColmiPrefOp.write, enabled ? 0x01 : 0x00],
      );

  static Uint8List readAutoHrv() =>
      ColmiV1Codec.build(ColmiCommand.autoHrvPref, [ColmiPrefOp.read]);

  static Uint8List setAutoHrv(bool enabled) => ColmiV1Codec.build(
        ColmiCommand.autoHrvPref,
        [ColmiPrefOp.write, enabled ? 0x01 : 0x00],
      );

  /// Temperature preferences carry an extra `0x03` selector byte the other
  /// auto-* commands do not.
  static Uint8List readAutoTemperature() => ColmiV1Codec.build(
        ColmiCommand.autoTemperaturePref,
        [0x03, ColmiPrefOp.read],
      );

  static Uint8List setAutoTemperature(bool enabled) => ColmiV1Codec.build(
        ColmiCommand.autoTemperaturePref,
        [0x03, ColmiPrefOp.write, enabled ? 0x01 : 0x00],
      );

  // --------------------------------------------------------------- history

  /// One day of activity buckets — hourly in practice, though indexed in
  /// quarter-hours. `daysAgo` 0 is today.
  static Uint8List syncActivity(int daysAgo) => ColmiV1Codec.build(
        ColmiCommand.syncActivity,
        [daysAgo, 0x0f, 0x00, 0x5f, 0x01],
      );

  /// One day of 5-minute heart-rate samples. The ring wants a little-endian
  /// Unix timestamp of local midnight for the requested day.
  static Uint8List syncHeartRate(DateTime midnightLocal) {
    final seconds = midnightLocal.millisecondsSinceEpoch ~/ 1000 +
        midnightLocal.timeZoneOffset.inSeconds;
    final data = Uint8List(4);
    ByteData.sublistView(data).setUint32(0, seconds, Endian.little);
    return ColmiV1Codec.build(ColmiCommand.syncHeartRate, data);
  }

  static Uint8List syncStress() =>
      ColmiV1Codec.build(ColmiCommand.syncStress);

  static Uint8List syncHrv(int daysAgo) {
    final data = Uint8List(4);
    ByteData.sublistView(data).setUint32(0, daysAgo, Endian.little);
    return ColmiV1Codec.build(ColmiCommand.syncHrv, data);
  }

  static Uint8List syncSleep() =>
      ColmiV2Codec.historyRequest(ColmiBigDataType.sleep);

  static Uint8List syncSpO2() =>
      ColmiV2Codec.historyRequest(ColmiBigDataType.spO2);

  static Uint8List syncTemperature() => ColmiV2Codec.temperatureRequest();

  // ---------------------------------------------------------------- alarms

  static Uint8List readAlarms() => ColmiV2Codec.build(
        ColmiBigDataType.alarm,
        [ColmiAlarmOp.read],
      );

  static Uint8List writeAlarms(List<RingAlarm> alarms) => ColmiV2Codec.build(
        ColmiBigDataType.alarm,
        encodeAlarmPayload(alarms),
      );

  /// Payload layout per alarm: enabled|weekday mask, hour, minute.
  static List<int> encodeAlarmPayload(List<RingAlarm> alarms) {
    final payload = <int>[ColmiAlarmOp.write, alarms.length];
    for (final alarm in alarms) {
      var mask = alarm.weekdayMask & 0x7f;
      if (alarm.enabled) mask |= ColmiAlarmOp.flagEnabled;
      payload.addAll([mask, alarm.hour, alarm.minute]);
    }
    return payload;
  }
}
