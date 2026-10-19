import 'dart:math' as math;

import 'package:ring_companion/domain/models/samples.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/heart_rate_quality.dart';

/// How hard a heart rate is working, in the American College of Sports
/// Medicine's bands of heart-rate reserve.
enum EffortBand {
  veryLight('Very light'),
  light('Light'),
  moderate('Moderate'),
  vigorous('Vigorous'),
  nearMaximal('Near maximal');

  const EffortBand(this.label);

  final String label;

  static EffortBand of(double intensity) {
    if (intensity < 0.30) return veryLight;
    if (intensity < 0.40) return light;
    if (intensity < 0.60) return moderate;
    if (intensity < 0.90) return vigorous;
    return nearMaximal;
  }
}

/// One wearer's heart, as the numbers every session is read against.
///
/// A heart rate of 150 means one thing to a twenty-year-old and another to a
/// fifty-year-old, and nothing at all until it is set beside a resting and a
/// maximum. This is that pair, plus what can be worked out from them: how
/// hard an effort was, roughly how many METs it was, and what it cost.
///
/// Every figure starts from published population values and moves toward the
/// wearer's own as the record grows — resting from the nights already
/// baselined, maximum from the hardest efforts actually seen.
class HeartRateProfile {
  const HeartRateProfile({
    required this.restingBpm,
    required this.maxBpm,
    required this.age,
    required this.weightKg,
    required this.sex,
    this.restingIsAssumed = false,
    this.maxIsObserved = false,
  });

  /// Resting heart rate when none has been measured yet. Only a placeholder:
  /// it keeps the arithmetic defined, and [restingIsAssumed] says so.
  static const assumedRestingBpm = 65.0;

  /// How far above the ring's resting figure an awake, upright heart sits.
  ///
  /// The ring's resting rate is the quietest stretch of the *night*, and the
  /// heart dips well below its daytime resting rate in sleep — by something
  /// like a tenth to a fifth. Effort measured from the nocturnal figure
  /// therefore reads high at every level: an easy walk comes out as moderate
  /// exercise. This is reasoning from that dip, not a published constant, and
  /// the 15% is the middle of the range.
  static const awakeRestingFactor = 1.15;

  /// How far above the age-predicted maximum an observed peak may sit and
  /// still be believed. Tanaka's equation has a standard error of about
  /// 10 bpm, so a fit wearer genuinely can beat it; past two and a half of
  /// those it is a motion artefact.
  static const _plausibleHeadroom = 25;

  factory HeartRateProfile.from(
    UserProfile user, {
    double? restingBpm,
    int? observedPeakBpm,
  }) {
    final predicted = user.predictedMaxHeartRate;
    var max = predicted;
    var observed = false;
    if (observedPeakBpm != null &&
        observedPeakBpm > predicted &&
        observedPeakBpm <= predicted + _plausibleHeadroom) {
      max = observedPeakBpm.toDouble();
      observed = true;
    }
    return HeartRateProfile(
      restingBpm: restingBpm ?? assumedRestingBpm,
      maxBpm: math.min(max, HeartRateQuality.maxSampleBpm.toDouble()),
      age: user.age,
      weightKg: user.weightKg,
      sex: user.sex,
      restingIsAssumed: restingBpm == null,
      maxIsObserved: observed,
    );
  }

  final double restingBpm;
  final double maxBpm;
  final int age;
  final int weightKg;
  final BiologicalSex sex;

  final bool restingIsAssumed;
  final bool maxIsObserved;

  /// The resting rate effort is measured from: the ring's nocturnal figure
  /// raised to its awake equivalent. See [awakeRestingFactor].
  double get awakeRestingBpm => restingBpm * awakeRestingFactor;

  /// Beats between awake resting and maximum. Floored so a mismatched pair —
  /// a resting rate that crept up toward the maximum — cannot divide by
  /// something near zero.
  double get reserve => math.max(maxBpm - awakeRestingBpm, 40);

  /// Where [bpm] sits between resting (0) and maximum (1), as a share of
  /// heart-rate reserve. Allowed a little over 1: a peak above the assumed
  /// maximum is information, not an error to hide.
  double intensityOf(num bpm) =>
      ((bpm - awakeRestingBpm) / reserve).clamp(0.0, 1.2).toDouble();

  /// Effort at each of [sorted] — readings in time order — averaged with its
  /// neighbours on either side.
  ///
  /// A single reading from a ring being swung about or gripped is a poor guide
  /// to what the heart was doing: lifting alternates a hard set with standing
  /// about, and at one reading in five minutes the readings land on one or the
  /// other more or less at random. Three of them together are a fair account
  /// of the quarter-hour. The ends use what neighbours they have.
  List<double> smoothedIntensities(List<HeartRateSample> sorted) {
    final raw = [for (final sample in sorted) intensityOf(sample.bpm)];
    return [
      for (var i = 0; i < raw.length; i++)
        () {
          final from = math.max(0, i - 1);
          final to = math.min(raw.length, i + 2);
          var sum = 0.0;
          for (var j = from; j < to; j++) {
            sum += raw[j];
          }
          return sum / (to - from);
        }(),
    ];
  }

  /// The fraction of [maxBpm] that [bpm] is — the figure the energy equation
  /// is validated against.
  double shareOfMax(num bpm) => bpm / maxBpm;

  /// Uth et al. (2004): VO₂max ≈ 15.3 × maximum ÷ resting heart rate, in
  /// ml/kg/min. Their resting rate was taken lying down in the morning, which
  /// is closer to the ring's nocturnal figure than to [awakeRestingBpm], so it
  /// is used as it comes. Fitted on well-trained men with a measured maximum,
  /// and with a predicted one the error widens to about 8% — so this is a
  /// coarse ceiling for converting effort to METs, not a fitness test.
  double get estimatedVo2Max => 15.3 * maxBpm / restingBpm;

  /// The METs a maximal effort would be, bounded to what a person can be.
  double get maximumMets => (estimatedVo2Max / 3.5).clamp(8.0, 20.0);

  /// METs at a given effort. Heart-rate reserve tracks oxygen-uptake reserve
  /// closely (the basis of the ACSM bands), and one MET is 3.5 ml/kg/min, so
  /// the line runs from 1 at rest to [maximumMets] at maximum.
  double estimatedMets(double intensity) =>
      1 + intensity.clamp(0.0, 1.0) * (maximumMets - 1);

  /// Active kilocalories over [minutes] at an average of [averageBpm], by the
  /// Keytel et al. (2005) equation, or null where it does not apply.
  ///
  /// It was fitted between roughly 50% and 90% of maximum heart rate, and
  /// outside that it is worse than useless — at low effort it goes negative.
  /// The caller falls back to the ring's own step-derived energy there.
  ///
  /// The equation gives gross energy. The ring reports active energy, and the
  /// activity goal is an active goal, so the resting share (one kilocalorie
  /// per kilogram per hour) comes off.
  double? activeKilocalories({
    required double averageBpm,
    required double minutes,
  }) {
    final share = shareOfMax(averageBpm);
    if (share < 0.50 || share > 0.95 || minutes <= 0) return null;

    final kilojoulesPerMinute = switch (sex) {
      BiologicalSex.male =>
        -55.0969 + 0.6309 * averageBpm + 0.1988 * weightKg + 0.2017 * age,
      BiologicalSex.female =>
        -20.4022 + 0.4472 * averageBpm - 0.1263 * weightKg + 0.074 * age,
    };
    final grossPerMinute = kilojoulesPerMinute / 4.184;
    final restingPerMinute = weightKg / 60;
    return math.max(0, (grossPerMinute - restingPerMinute) * minutes);
  }
}
