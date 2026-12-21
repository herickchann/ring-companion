import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/day_tag.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/services/baseline_engine.dart';

/// Candidate deviations. These signs are not specific to illness; oxygen
/// range summaries remain descriptive and are excluded from verdicts.
enum BodySignal {
  temperature(BaselineMetric.skinTemperature, 'temperature', rises: true),
  restingHeartRate(
    BaselineMetric.restingHeartRate,
    'resting heart rate',
    rises: true,
  ),
  hrv(BaselineMetric.hrv, 'HRV', rises: false),
  spO2(BaselineMetric.spO2, 'blood oxygen', rises: false);

  const BodySignal(this.metric, this.label, {required this.rises});

  final String metric;

  /// For the middle of a sentence.
  final String label;

  /// Whether strain pushes this signal up rather than down.
  final bool rises;

  String get title => BaselineMetric.labelOf(metric);

  /// The smallest change worth reacting to, whatever the spread says.
  ///
  /// The baseline's spread is floored, but those floors are set for scoring,
  /// where a small deviation should cost a few points. Calling a night off
  /// your usual is a bigger claim. Finger temperature shifts a few tenths
  /// with a warm duvet, so less than 0.3 °C is not evidence of anything; the
  /// others are set at roughly what a single heavy evening produces.
  double minimumChange(double typical) => switch (this) {
    BodySignal.temperature => 0.3,
    BodySignal.restingHeartRate => 3,
    BodySignal.hrv => typical * 0.12,
    BodySignal.spO2 => 1,
  };

  /// "up 0.4 °C", "down 9 ms".
  String describe(double change) {
    final size = change.abs();
    final amount = switch (this) {
      BodySignal.temperature => '${size.toStringAsFixed(1)} °C',
      BodySignal.restingHeartRate => '${size.round()} bpm',
      BodySignal.hrv => '${size.round()} units',
      BodySignal.spO2 => '${size.toStringAsFixed(1)} points',
    };
    return '${change >= 0 ? 'up' : 'down'} $amount';
  }
}

/// One signal on one night, against the usual of the weeks before it.
class SignalReading {
  const SignalReading({
    required this.signal,
    required this.value,
    required this.typical,
    required this.strainZ,
    required this.isOff,
  });

  /// Reads [value] against [baseline], or null when the baseline cannot yet
  /// say what usual is.
  static SignalReading? of(
    BodySignal signal,
    double? value,
    MetricBaseline baseline,
  ) {
    if (value == null || !value.isFinite || !baseline.isUsable) return null;
    final direction = signal.rises ? 1 : -1;
    final strainZ = baseline.zScore(value) * direction;
    final strainChange = (value - baseline.typical) * direction;
    return SignalReading(
      signal: signal,
      value: value,
      typical: baseline.typical,
      strainZ: strainZ,
      isOff:
          strainZ >= offZ &&
          strainChange >= signal.minimumChange(baseline.typical),
    );
  }

  /// A reading this many spreads from usual, in the direction strain pushes
  /// it, counts as off. One is deliberately modest: no single signal is
  /// trusted on its own, and the agreement between them is the real test.
  static const offZ = 1.0;

  final BodySignal signal;
  final double value;
  final double typical;

  /// Distance from usual in spreads, positive in the direction of strain.
  final double strainZ;
  final bool isOff;

  double get change => value - typical;

  /// "temperature up 0.4 °C".
  String get described => '${signal.label} ${signal.describe(change)}';
}

/// What the wearer's own history says to listen for: the signal that moved
/// first before past days marked unwell, and how far it went.
class PersonalWarning {
  const PersonalWarning({required this.signal, required this.threshold});

  final BodySignal signal;

  /// Historical descriptive threshold. Never used to override corroboration.
  final double threshold;
}

/// One night, signal by signal.
class NightAssessment {
  const NightAssessment({
    required this.date,
    required this.readings,
    required this.setAside,
    required this.isStrained,
    required this.matchesPattern,
  });

  /// The day the night ended on.
  final DateTime date;

  /// Every signal that could be read against a usual, counted or not.
  final List<SignalReading> readings;

  /// Signals read but left out of the verdict, because something other than
  /// strain explains them — temperature during the raised phase of a cycle.
  final Set<BodySignal> setAside;

  final bool isStrained;

  /// Retained for historical presentation; current assessments never use a
  /// personal illness pattern to establish strain.
  final bool matchesPattern;

  List<SignalReading> get counted =>
      readings.where((r) => !setAside.contains(r.signal)).toList();

  List<SignalReading> get off => counted.where((r) => r.isOff).toList();

  /// Two signals is the least that can agree with each other.
  bool get isReadable =>
      counted.any((r) => r.signal == BodySignal.restingHeartRate) &&
      counted.any((r) => r.signal == BodySignal.temperature);

  SignalReading? reading(BodySignal signal) =>
      readings.where((r) => r.signal == signal).firstOrNull;
}

enum StrainLevel {
  /// Not enough recent nights, or not enough history, to say.
  unknown,
  clear,

  /// Last night was off, but only last night.
  watch,

  /// Two or more nights running.
  strained,

  /// Back within range after a strained run.
  settling,
}

class StrainReport {
  const StrainReport({
    required this.level,
    required this.nights,
    required this.streak,
    required this.headline,
    required this.caption,
    required this.sentence,
  });

  final StrainLevel level;

  /// The last [StrainWatch.nights] nights, newest first, readable or not.
  final List<NightAssessment> nights;

  /// Strained nights running, up to and including the latest readable one.
  final int streak;

  final String headline;

  /// A few words for a card.
  final String caption;
  final String sentence;

  NightAssessment? get latest => nights.where((n) => n.isReadable).firstOrNull;

  int get readableNights => nights.where((n) => n.isReadable).length;
  int get strainedNights => nights.where((n) => n.isStrained).length;

  /// Worth interrupting Today for.
  bool get isNotable =>
      level == StrainLevel.watch ||
      level == StrainLevel.strained ||
      level == StrainLevel.settling;
}

/// Descriptive cross-signal anomalies, not illness predictions. Require
/// temperature plus cardiac corroboration and complete calendar continuity.
/// Thresholds are engineering hypotheses awaiting exact-device validation.
class StrainWatch {
  const StrainWatch([this._baselines = const BaselineEngine()]);
  static const algorithm = 'strain-v2';

  final BaselineEngine _baselines;

  /// How many nights the watch looks back over.
  static const nights = 7;

  static const minimumSignals = 2;

  /// A run this long that ended within this many nights still reads as
  /// settling rather than simply clear.
  static const _settlingNights = 2;

  /// Tags for things that produce the same overnight signature as strain.
  static const _lookalikes = [
    DayTagKind.alcohol,
    DayTagKind.lateMeal,
    DayTagKind.hardSession,
    DayTagKind.stressful,
    DayTagKind.travel,
    DayTagKind.caffeine,
  ];

  /// Days of history [assess] needs: the nights it reads and a full baseline
  /// window behind the oldest of them.
  int get historyDays => nights + _baselines.windowDays;

  /// Reads the last [nights] nights of [history] (newest first, ending today).
  ///
  /// [unwellDays] are kept out of every baseline. [raisedTemperatureDays] are
  /// nights whose temperature a cycle phase explains. [tags] maps each day to
  /// what it was marked with.
  StrainReport assess({
    required List<DailyMetrics> history,
    Set<DateTime> unwellDays = const {},
    Set<DateTime> raisedTemperatureDays = const {},
    Map<DateTime, Set<DayTagKind>> tags = const {},
    DateTime? asOf,
  }) {
    final byDay = <DateTime, DailyMetrics>{};
    for (final day in history) {
      byDay.putIfAbsent(startOfDay(day.date), () => day);
    }
    final anchor = startOfDay(
      asOf ??
          (byDay.isEmpty
              ? DateTime.now()
              : byDay.keys.reduce((a, b) => a.isAfter(b) ? a : b)),
    );
    final window = [
      for (var i = 0; i < nights; i++)
        DateTime(anchor.year, anchor.month, anchor.day - i),
    ];
    final assessed = [
      for (final date in window)
        // Calendar gaps stay gaps; old observations cannot move into today.
        // The baseline engine excludes the evaluated day and all future days.
        _assessNight(
          byDay[date] ?? DailyMetrics(date: date),
          history,
          unwellDays: unwellDays,
          temperatureExplained: raisedTemperatureDays.contains(date),
        ),
    ];

    // Only the requested calendar night's assessment counts as current.
    final latestIndex = assessed
        .take(1)
        .toList()
        .indexWhere((night) => night.isReadable);
    if (latestIndex < 0) {
      final learning = assessed.every((night) => night.readings.isEmpty);
      return StrainReport(
        level: StrainLevel.unknown,
        nights: assessed,
        streak: 0,
        headline: 'Not enough recent signals',
        caption: learning ? 'Learning your usual' : 'No recent nights',
        sentence: learning
            ? 'This compares each night against your usual, which takes '
                  'about a week of nights to learn.'
            : 'The latest night needs usable resting heart rate and temperature. Wear '
                  'the ring snugly overnight and sync in the morning.',
      );
    }

    final readable = <NightAssessment>[];
    for (final night in assessed.skip(latestIndex)) {
      if (!night.isReadable) break;
      if (readable.isNotEmpty &&
          startOfDay(readable.last.date) !=
              DateTime(night.date.year, night.date.month, night.date.day + 1)) {
        break;
      }
      readable.add(night);
    }
    final streak = readable.takeWhile((night) => night.isStrained).length;
    final latest = readable.first;
    final setAsideNote = latest.setAside.contains(BodySignal.temperature)
        ? ' Temperature was left out, since you are in the raised phase of '
              'your cycle.'
        : '';

    if (streak > 0) {
      final run = readable.take(streak).toList();
      final explanation = _explanation(run, tags, unwellDays);
      final changes = _join(latest.off.map((r) => r.described));
      final pattern = latest.matchesPattern
          ? ' That is how your past days marked unwell began.'
          : '';

      if (streak == 1) {
        return StrainReport(
          level: StrainLevel.watch,
          nights: assessed,
          streak: streak,
          headline: 'One night off your usual',
          caption: 'Last night was off your usual',
          sentence:
              'Last night: $changes.$pattern One '
              'night cannot establish a cause — '
              '${explanation ?? 'a late meal, alcohol or a hard day can do '
                      'it'} — so see whether tonight settles.$setAsideNote',
        );
      }

      return StrainReport(
        level: StrainLevel.strained,
        nights: assessed,
        streak: streak,
        headline: 'Persistent changes from your usual',
        caption: 'Off your usual for $streak nights',
        sentence:
            '${_capitalised(_numberWord(streak))} nights running, your '
            'overnight signals have been off your usual. Last night: '
            '$changes.$pattern '
            '${explanation == null ? 'Alcohol, hard training or an oncoming '
                      'illness can all do this, so an easier day and an early '
                      'night may help.' : '${_capitalised(explanation)}.'}'
            '$setAsideNote',
      );
    }

    final clearRun = readable.takeWhile((night) => !night.isStrained).length;
    final priorRun = readable
        .skip(clearRun)
        .takeWhile((night) => night.isStrained)
        .length;
    final priorSignals = {
      for (final night in readable.skip(clearRun).take(priorRun))
        for (final reading in night.off) reading.signal,
    };
    final comparable = readable
        .take(clearRun)
        .every(
          (night) => priorSignals.every(
            (signal) => night.counted.any((r) => r.signal == signal),
          ),
        );
    if (priorRun >= 2 && clearRun <= _settlingNights && !comparable) {
      return StrainReport(
        level: StrainLevel.unknown,
        nights: assessed,
        streak: 0,
        headline: 'Recovery is not yet clear',
        caption: 'Some earlier signals are missing',
        sentence:
            'A signal that changed earlier is unavailable. Missing readings cannot establish a return to your usual range.',
      );
    }
    if (priorRun >= 2 && clearRun <= _settlingNights && comparable) {
      return StrainReport(
        level: StrainLevel.settling,
        nights: assessed,
        streak: 0,
        headline: 'Settling back to your usual',
        caption: 'Back within your usual range',
        sentence:
            'After ${_numberWord(priorRun)} strained nights, '
            '${clearRun == 1 ? 'last night was' : 'the last two nights were'} '
            'back within your usual range.$setAsideNote',
      );
    }

    return StrainReport(
      level: StrainLevel.clear,
      nights: assessed,
      streak: 0,
      headline: 'Within your usual range',
      caption: 'Within your usual range',
      sentence: latest.off.isEmpty
          ? 'The signals used in this comparison sat within your usual '
                'range.$setAsideNote'
          : 'Last night your ${_join(latest.off.map((r) => r.signal.label))} was off your '
                'usual, but independent signals did not agree; this is '
                'not enough to identify a cause.$setAsideNote',
    );
  }

  NightAssessment _assessNight(
    DailyMetrics day,
    List<DailyMetrics> history, {
    required Set<DateTime> unwellDays,
    required bool temperatureExplained,
  }) {
    final readings = [
      for (final signal in BodySignal.values)
        ?SignalReading.of(
          signal,
          day.metric(signal.metric),
          _baselines.compute(
            signal.metric,
            history,
            before: day.date,
            skipping: unwellDays,
          ),
        ),
    ];
    // Hourly oxygen range midpoints are not validated saturation observations.
    final setAside = {
      BodySignal.spO2,
      if (temperatureExplained) BodySignal.temperature,
    };

    final counted = readings.where((r) => !setAside.contains(r.signal));
    final off = counted.where((r) => r.isOff).toList();
    final readable =
        counted.any((r) => r.signal == BodySignal.restingHeartRate) &&
        counted.any((r) => r.signal == BodySignal.temperature);
    // Cardiac indices are correlated: require a temperature change as well.
    // Learned illness patterns remain descriptive and never override this gate.
    final corroborated =
        off.any((r) => r.signal == BodySignal.temperature) &&
        off.any(
          (r) =>
              r.signal == BodySignal.restingHeartRate ||
              r.signal == BodySignal.hrv,
        );
    const matchesPattern = false;

    return NightAssessment(
      date: day.date,
      readings: readings,
      setAside: setAside,
      isStrained: readable && corroborated,
      matchesPattern: matchesPattern,
    );
  }

  /// A clause naming what the wearer marked around a strained run, or null
  /// when they marked nothing that explains it.
  ///
  /// A night belongs to the day it ended on, so what shaped it was marked on
  /// the day before: the evening's drinks are tagged on the evening.
  String? _explanation(
    List<NightAssessment> run,
    Map<DateTime, Set<DayTagKind>> tags,
    Set<DateTime> unwellDays,
  ) {
    final days = {
      for (final night in run) ...[
        startOfDay(night.date),
        DateTime(night.date.year, night.date.month, night.date.day - 1),
      ],
    };
    if (days.any(unwellDays.contains)) {
      return 'that matches the days you marked as feeling unwell';
    }
    final marked = {for (final day in days) ...?tags[day]};
    final found = _lookalikes.where(marked.contains).toList();
    if (found.isEmpty) return null;
    final labels = _join(found.map((kind) => '“${kind.label}”'));
    return run.length == 1
        ? 'you tagged $labels, which may accompany these changes'
        : 'you tagged $labels around these nights, which may accompany these changes';
  }

  static String _join(Iterable<String> parts) {
    final list = parts.toList();
    if (list.length <= 1) return list.join();
    return '${list.sublist(0, list.length - 1).join(', ')} '
        'and ${list.last}';
  }

  static String _capitalised(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  static String _numberWord(int count) => switch (count) {
    2 => 'two',
    3 => 'three',
    4 => 'four',
    5 => 'five',
    6 => 'six',
    7 => 'seven',
    _ => '$count',
  };
}
