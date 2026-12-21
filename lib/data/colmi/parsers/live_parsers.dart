import 'dart:math' as math;
import 'dart:typed_data';

import 'package:ring_companion/data/colmi/colmi_constants.dart';
import 'package:ring_companion/domain/models/samples.dart';

/// Parsed side effects from an unsolicited `0x73` device notification.
class RingDeviceNotification {
  const RingDeviceNotification({
    this.reading,
    this.refreshHeartRate = false,
    this.refreshActivity = false,
    this.refreshSpO2 = false,
  });

  final LiveReading? reading;
  final bool refreshHeartRate;
  final bool refreshActivity;
  final bool refreshSpO2;
}

/// Decoders for unsolicited and live-session packets on the V1 service.
class LivePacketParsers {
  const LivePacketParsers();

  bool _isPlausibleBpm(int bpm) =>
      bpm >= ColmiLimits.minPlausibleBpm && bpm <= ColmiLimits.maxPlausibleBpm;

  /// Battery inside a `0x73` device notification.
  ///
  /// A notification frame is `[0x73, subtype, ...data]`, so the level sits one
  /// byte later than in a `0x03` reply. Reusing the `0x03` decoder here read
  /// the subtype — `0x0C`, decimal 12 — as the charge level, and the real
  /// level as the charging flag. Every unsolicited battery report therefore
  /// pinned the ring at 12%.
  LiveReading? batteryNotification(Uint8List packet) {
    if (packet.length < 4) return null;
    final level = packet[2] & 0xff;
    if (level > 100) return null;
    return LiveReading(
      timestamp: DateTime.now(),
      battery: level,
      charging: packet[3] == 0x01,
    );
  }

  /// `0x03` — battery level and charging flag, as a direct reply.
  LiveReading? battery(Uint8List packet) {
    if (packet.length < 3) return null;
    final level = packet[1] & 0xff;
    if (level > 100) return null;
    return LiveReading(
      timestamp: DateTime.now(),
      battery: level,
      charging: packet[2] == 0x01,
    );
  }

  /// `0x69` — one-shot manual measurement. Byte 2 is an error code; anything
  /// non-zero means the ring could not get a reading, which is common when the
  /// ring is loose, and must not be recorded as data.
  LiveReading? manualMeasurement(Uint8List packet) {
    if (packet.length < 7) return null;
    final reading = packet[1];
    final errorCode = packet[2];
    if (errorCode != 0) return null;

    // Firmware disagrees about where the figure lives. The documented slot is
    // byte 3, and that is what the reference client reads — but on
    // RT09_3.10.22 byte 3 stays 0 forever and the real value arrives at byte
    // 6, with byte 7 as a status flag. A packet captured mid-measurement:
    //
    //   69 01 00 00 00 00 5f 03 ...   ->  0x5f = 95 bpm
    //           ^^ byte 3, always 0    ^^ byte 6, the reading
    //
    // Reading only byte 3 means `value == 0` on every packet, so the session
    // never produces a reading and the screen sits on "Searching for pulse…"
    // indefinitely.
    //
    // The fallback is consulted only when the documented slot is empty. It
    // used to be tried whenever byte 3 held something implausible, which is
    // backwards: byte 3 is the slot every reference client reads, so a value
    // there that fails the range check is a bad measurement to discard, not a
    // reason to go hunting for a better-looking byte elsewhere in the packet.
    final documented = packet[3] & 0xff;
    final value = documented != 0 ? documented : packet[6] & 0xff;

    if (reading == ColmiRealtimeReading.heartRate) {
      if (!_isPlausibleBpm(value)) return null;
      return LiveReading(timestamp: DateTime.now(), heartRate: value);
    }
    if (reading == ColmiRealtimeReading.spO2) {
      // Tighter than 1..100: byte 6 is a guess at this firmware's layout, and
      // a status byte that happens to be small must not be recorded as a
      // catastrophic oxygen reading. Nothing below 70 is credible from a
      // consumer ring anyway.
      if (value < 70 || value > 100) return null;
      return LiveReading(timestamp: DateTime.now(), spO2: value);
    }
    return null;
  }

  /// `0x1E` — continuous heart-rate stream (Gadgetbridge / QRing path). BPM is
  /// in byte 1. Bytes 1–3 are start/continue/stop echoes and must be ignored.
  LiveReading? realtimeHeartRate(Uint8List packet) {
    if (packet.length < 2) return null;
    final bpm = packet[1] & 0xff;
    if (bpm <= 3) return null;
    if (!_isPlausibleBpm(bpm)) return null;
    return LiveReading(timestamp: DateTime.now(), heartRate: bpm);
  }

  /// `0x73` — unsolicited device notifications (NotifyType in byte 1).
  RingDeviceNotification? deviceNotification(Uint8List packet) {
    if (packet.length < 2) return null;
    final subtype = packet[1] & 0xff;
    switch (subtype) {
      // "New heart-rate data is available", and nothing more. The packet
      // carries no reading: Gadgetbridge's handler for this sub-type only
      // logs it, and the QRing protocol notes describe the whole 0x73 family
      // as notifications rather than measurements.
      //
      // Reading byte 2 as a BPM and filing it as a logged sample — which is
      // what this did — invented a heart rate every time the ring announced
      // new data, timestamped it at the moment the packet arrived, and put it
      // straight into the overnight pool that resting heart rate is computed
      // from. The correct response is the one returned here: go and fetch the
      // real 0x15 log.
      case ColmiNotificationType.newHeartRateData:
        return const RingDeviceNotification(refreshHeartRate: true);
      case ColmiNotificationType.newSpO2Data:
        return const RingDeviceNotification(refreshSpO2: true);
      case ColmiNotificationType.newStepsData:
        return RingDeviceNotification(
          reading: liveActivity(packet),
          refreshActivity: true,
        );
      case ColmiNotificationType.batteryLevel:
        return RingDeviceNotification(reading: batteryNotification(packet));
      case ColmiNotificationType.liveActivity:
        return RingDeviceNotification(reading: liveActivity(packet));
      default:
        return null;
    }
  }

  /// `0x73` / `0x12` — running step, calorie and distance totals, as
  /// big-endian 24-bit counters.
  ///
  /// The energy counter used to be divided by ten here while the history log
  /// was not divided at all, so the same quantity had two different units
  /// depending on which packet delivered it. Both now use
  /// [ringEnergyUnitsPerKcal].
  LiveReading? liveActivity(Uint8List packet) {
    if (packet.length < 11) return null;
    final steps = (packet[2] << 16) | (packet[3] << 8) | packet[4];
    final calories =
        ((packet[5] << 16) | (packet[6] << 8) | packet[7]) ~/
        ringEnergyUnitsPerKcal;
    final distance = (packet[8] << 16) | (packet[9] << 8) | packet[10];
    return LiveReading(
      timestamp: DateTime.now(),
      steps: steps,
      calories: calories,
      distanceMeters: distance,
    );
  }

  /// `0xA1` / `0x03` — raw accelerometer. Three 12-bit signed axes at ±4 G,
  /// each sent as its upper eight bits followed by its lower four.
  ///
  /// The same stream interleaves oxygen and pulse frames under other
  /// sub-types. `0x04` is the start command, not a motion frame.
  AccelerometerSample? accelerometer(Uint8List packet) {
    if (packet.length < 8) return null;
    if (packet[1] != ColmiRawSensorType.accelerometer) return null;

    int axis(int high, int low) {
      final raw = (packet[high] << 4) | (packet[low] & 0x0f);
      return raw.toSigned(12);
    }

    // 12 signed bits across ±4 G is 512 counts to the g.
    const scale = 1 / 512.0;
    return AccelerometerSample(
      timestamp: DateTime.now(),
      x: axis(6, 7) * scale,
      y: axis(2, 3) * scale,
      z: axis(4, 5) * scale,
    );
  }

  /// `0x16` — periodic heart-rate interval. Echoes of our own writes carry
  /// `PREF_WRITE` in byte 1 and hold no state.
  RingSensorSettings? heartRateInterval(Uint8List packet) {
    if (packet.length < 4) return null;
    if (packet[1] == ColmiPrefOp.write) return null;
    final enabled = packet[2] == 0x01;
    return RingSensorSettings(
      heartRateIntervalMinutes: enabled ? packet[3] : 0,
    );
  }

  RingSensorSettings spO2Setting(Uint8List packet) =>
      RingSensorSettings(spO2Enabled: packet[2] == 0x01);

  RingSensorSettings stressSetting(Uint8List packet) =>
      RingSensorSettings(stressEnabled: packet[2] == 0x01);

  RingSensorSettings hrvSetting(Uint8List packet) =>
      RingSensorSettings(hrvEnabled: packet[2] == 0x01);

  /// Temperature preferences carry an extra selector byte, so the flag sits
  /// one position further along than the other auto-* responses.
  RingSensorSettings? temperatureSetting(Uint8List packet) {
    if (packet.length < 4) return null;
    if (packet[1] != 0x03) return null;
    return RingSensorSettings(temperatureEnabled: packet[3] == 0x01);
  }

  /// `0x21` — goal read-back. Steps are a little-endian 24-bit value.
  RingSensorSettings? goals(Uint8List packet) {
    if (packet.length < 5) return null;
    final steps = packet[2] | (packet[3] << 8) | (packet[4] << 16);
    if (steps <= 0) return null;
    return RingSensorSettings(stepGoal: math.min(steps, 100000));
  }
}
