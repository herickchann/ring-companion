/// Which physiological stream a sample belongs to. Also the key used for
/// per-stream sync watermarks and baselines.
enum MetricStream {
  heartRate,
  spO2,
  hrv,
  stress,
  temperature,
  activity,
  sleep;

  String get label => switch (this) {
    MetricStream.heartRate => 'Heart rate',
    MetricStream.spO2 => 'Blood oxygen',
    MetricStream.hrv => 'HRV',
    MetricStream.stress => 'Stress',
    MetricStream.temperature => 'Temperature',
    MetricStream.activity => 'Activity',
    MetricStream.sleep => 'Sleep',
  };
}

/// Where a heart-rate reading came from. Log samples are the ring's own
/// periodic measurements; live and manual are user-initiated and much noisier,
/// so resting heart rate is computed from log samples only.
enum HeartRateSource { log, live, manual }

class HeartRateSample {
  const HeartRateSample({
    required this.timestamp,
    required this.bpm,
    this.source = HeartRateSource.log,
  });

  final DateTime timestamp;
  final int bpm;
  final HeartRateSource source;
}

/// The ring reports an hourly min/max pair rather than a point value. Keeping
/// both lets the sleep view draw a desaturation band instead of a flat line.
class SpO2Sample {
  const SpO2Sample({
    required this.timestamp,
    required this.min,
    required this.max,
  });

  final DateTime timestamp;
  final int min;
  final int max;

  /// Midpoint of the reported range, not a measured time average.
  double get average => (min + max) / 2;
}

class HrvSample {
  const HrvSample({required this.timestamp, required this.milliseconds});

  final DateTime timestamp;

  /// Legacy storage name. Vendor statistic and units are unverified.
  final int milliseconds;
  int get vendorValue => milliseconds;
}

class StressSample {
  const StressSample({required this.timestamp, required this.value});

  final DateTime timestamp;
  final int value;
}

class TemperatureSample {
  const TemperatureSample({required this.timestamp, required this.celsius});

  final DateTime timestamp;
  final double celsius;
}

/// How many units of the ring's energy counter make one kilocalorie.
///
/// Nothing in the protocol documentation states the unit, and the reference
/// web client treats the field as kilocalories directly. It is not. Across
/// every interval captured from an R09 the field is a fixed multiple of the
/// step count — 110/37, 277/95, 35/13, all ≈ 2.9 — so it is steps times a
/// per-step constant rather than a measurement of anything.
///
/// Walking burns roughly 0.023 kcal per step for the 70 kg profile pushed to
/// the ring, so 2.9 raw units per step resolves to ≈0.029 kcal per step at
/// this scale — the right order of magnitude. Reading the field as
/// kilocalories overstates energy by about 125x, which is how an hour of
/// badminton came back as five figures.
///
/// Stored values stay in the ring's own units so the record keeps saying what
/// the device said; the conversion happens once, on the way out.
const int ringEnergyUnitsPerKcal = 100;

/// One 15-minute activity bucket.
class ActivityInterval {
  const ActivityInterval({
    required this.timestamp,
    required this.steps,
    required this.calories,
    required this.distanceMeters,
  });

  final DateTime timestamp;
  final int steps;

  /// The ring's raw energy counter for this bucket — **not** kilocalories.
  /// See [ringEnergyUnitsPerKcal], and prefer [kilocalories].
  final int calories;

  final int distanceMeters;

  /// This bucket's energy in kilocalories.
  double get kilocalories => calories / ringEnergyUnitsPerKcal;
}

/// What a stretch of the activity log says about its own bucket length.
///
/// The ring's activity log is hourly: every row on a real R09 sits on the hour,
/// and the protocol numbers its slots in quarter-hours but only ever fills
/// every fourth. Anything that treats a bucket as 15 minutes — a workout's
/// end, a pace in steps a minute — is wrong by a factor of four, so the length
/// is read from the gaps between the rows, and falls back to the hour the
/// protocol actually uses.
extension ActivityIntervalSpan on List<ActivityInterval> {
  static const defaultSpan = Duration(minutes: 60);
  static const _shortest = Duration(minutes: 15);

  /// The usual gap between consecutive rows, never more than an hour and never
  /// less than a quarter of one, or [defaultSpan] where there are too few rows
  /// to tell. Gaps longer than an hour are the ring being off the wrist, not a
  /// bucket, and are left out.
  Duration get bucketSpan {
    if (length < 2) return defaultSpan;
    final times = [for (final interval in this) interval.timestamp]..sort();
    final gaps = <Duration>[
      for (var i = 1; i < times.length; i++)
        if (times[i].difference(times[i - 1]) > Duration.zero &&
            times[i].difference(times[i - 1]) <= defaultSpan)
          times[i].difference(times[i - 1]),
    ]..sort();
    if (gaps.isEmpty) return defaultSpan;
    final median = gaps[gaps.length ~/ 2];
    return median < _shortest ? _shortest : median;
  }
}

/// Raw accelerometer frame from the `0xA1` stream, used for gesture
/// recognition and automatic workout detection.
class AccelerometerSample {
  const AccelerometerSample({
    required this.timestamp,
    required this.x,
    required this.y,
    required this.z,
  });

  final DateTime timestamp;

  /// G-force on each axis, ±4 G range.
  final double x;
  final double y;
  final double z;

  double get magnitude =>
      (x * x + y * y + z * z) <= 0 ? 0 : _sqrt(x * x + y * y + z * z);

  static double _sqrt(double value) {
    if (value <= 0) return 0;
    var guess = value;
    for (var i = 0; i < 12; i++) {
      guess = 0.5 * (guess + value / guess);
    }
    return guess;
  }
}

/// A live value pushed while a real-time session is running.
class LiveReading {
  const LiveReading({
    required this.timestamp,
    this.heartRate,
    this.spO2,
    this.battery,
    this.charging,
    this.steps,
    this.calories,
    this.distanceMeters,
  });

  final DateTime timestamp;
  final int? heartRate;
  final int? spO2;
  final int? battery;
  final bool? charging;
  final int? steps;
  final int? calories;
  final int? distanceMeters;

  LiveReading mergedWith(LiveReading other) {
    return LiveReading(
      timestamp: other.timestamp,
      heartRate: other.heartRate ?? heartRate,
      spO2: other.spO2 ?? spO2,
      battery: other.battery ?? battery,
      charging: other.charging ?? charging,
      steps: other.steps ?? steps,
      calories: other.calories ?? calories,
      distanceMeters: other.distanceMeters ?? distanceMeters,
    );
  }
}

/// Sensor scheduling as currently configured on the ring, read back rather
/// than assumed so Settings reflects device truth.
class RingSensorSettings {
  const RingSensorSettings({
    this.heartRateIntervalMinutes,
    this.spO2Enabled,
    this.stressEnabled,
    this.hrvEnabled,
    this.temperatureEnabled,
    this.stepGoal,
  });

  final int? heartRateIntervalMinutes;
  final bool? spO2Enabled;
  final bool? stressEnabled;
  final bool? hrvEnabled;
  final bool? temperatureEnabled;
  final int? stepGoal;

  RingSensorSettings mergedWith(RingSensorSettings other) {
    return RingSensorSettings(
      heartRateIntervalMinutes:
          other.heartRateIntervalMinutes ?? heartRateIntervalMinutes,
      spO2Enabled: other.spO2Enabled ?? spO2Enabled,
      stressEnabled: other.stressEnabled ?? stressEnabled,
      hrvEnabled: other.hrvEnabled ?? hrvEnabled,
      temperatureEnabled: other.temperatureEnabled ?? temperatureEnabled,
      stepGoal: other.stepGoal ?? stepGoal,
    );
  }
}
