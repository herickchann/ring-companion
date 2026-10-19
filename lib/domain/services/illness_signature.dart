import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/services/baseline_engine.dart';
import 'package:ring_companion/domain/services/robust_stats.dart';
import 'package:ring_companion/domain/services/strain_watch.dart';

/// A run of days marked "Feeling unwell" close enough together to be one
/// illness.
class IllnessEpisode {
  const IllnessEpisode({required this.start, required this.end});

  final DateTime start;
  final DateTime end;
}

/// How one signal behaved around the wearer's past illnesses.
class SignalLead {
  const SignalLead({
    required this.signal,
    required this.moved,
    required this.leadNights,
    required this.typicalPeak,
  });

  final BodySignal signal;

  /// Episodes in which this signal left its usual range at all.
  final int moved;

  /// How many nights before the first marked day it usually first moved.
  /// Zero is the night before feeling unwell; negative is after.
  final int leadNights;

  /// The usual largest change it reached, in its own units, signed.
  final double typicalPeak;
}

/// The wearer's own illness pattern, learned from the days they marked.
class IllnessSignature {
  const IllnessSignature({required this.episodes, required this.leads});

  const IllnessSignature.none(this.episodes) : leads = const [];

  /// Episodes with enough data around them to learn from.
  final int episodes;

  /// Signals that moved in at least one episode, most reliable first.
  final List<SignalLead> leads;

  bool get isReady => episodes >= IllnessLearner.minimumEpisodes;

  /// The signal that most reliably moved earliest — in at least two episodes
  /// and at least half of them, by the first marked day at the latest.
  SignalLead? get earliest {
    if (!isReady) return null;
    final reliable =
        leads
            .where(
              (lead) =>
                  lead.moved >= IllnessLearner.minimumEpisodes &&
                  lead.moved * 2 >= episodes &&
                  lead.leadNights >= 0,
            )
            .toList()
          ..sort(
            (a, b) => b.leadNights != a.leadNights
                ? b.leadNights.compareTo(a.leadNights)
                : b.moved.compareTo(a.moved),
          );
    return reliable.firstOrNull;
  }

  /// What the strain watch should listen for. Half the usual peak: early
  /// enough to be a warning, large enough that an ordinary night rarely
  /// reaches it.
  PersonalWarning? get warning {
    final lead = earliest;
    if (lead == null) return null;
    return PersonalWarning(
      signal: lead.signal,
      threshold: lead.typicalPeak.abs() / 2,
    );
  }
}

/// Learns which signals move first before the wearer feels unwell.
///
/// Each episode is read against a baseline taken from before it began, so
/// the illness cannot quietly become its own reference. The criteria for a
/// signal "moving" are the strain watch's own, which is what lets the
/// learned pattern feed straight back into it.
class IllnessLearner {
  const IllnessLearner([this._baselines = const BaselineEngine()]);

  final BaselineEngine _baselines;

  /// Below this, one bad week would be the whole pattern.
  static const minimumEpisodes = 2;

  /// How far before the first marked day to look.
  static const leadNights = 3;

  /// How far after it.
  static const followNights = 2;

  /// Marked days this many days apart or closer are the same illness — people
  /// forget to mark the middle day.
  static const _sameEpisodeDays = 3;

  static List<IllnessEpisode> episodesFrom(Set<DateTime> unwellDays) {
    final days = unwellDays.map(startOfDay).toList()..sort();
    final episodes = <IllnessEpisode>[];
    for (final day in days) {
      final last = episodes.lastOrNull;
      if (last != null && _daysBetween(last.end, day) <= _sameEpisodeDays) {
        episodes[episodes.length - 1] = IllnessEpisode(
          start: last.start,
          end: day,
        );
      } else {
        episodes.add(IllnessEpisode(start: day, end: day));
      }
    }
    return episodes;
  }

  /// The stretch of history [learn] needs around [episode]: a full baseline
  /// window before the lead nights, through to the follow nights.
  ({DateTime endingAt, int days}) historyFor(
    IllnessEpisode episode, {
    required DateTime today,
  }) {
    final end = _shift(episode.start, followNights);
    return (
      endingAt: end.isAfter(today) ? today : end,
      days: _baselines.windowDays + leadNights + followNights + 1,
    );
  }

  IllnessSignature learn({
    required List<DailyMetrics> history,
    required Set<DateTime> unwellDays,
  }) {
    final episodes = episodesFrom(unwellDays);
    final byDay = {for (final day in history) startOfDay(day.date): day};
    final found = {
      for (final signal in BodySignal.values)
        signal: <({int lead, double peak})>[],
    };

    var analysed = 0;
    for (final episode in episodes) {
      final reference = _shift(episode.start, -leadNights);
      var readable = false;

      for (final signal in BodySignal.values) {
        final baseline = _baselines.compute(
          signal.metric,
          history,
          before: reference,
          skipping: unwellDays,
        );
        if (!baseline.isUsable) continue;

        int? firstOff;
        double? peak;
        for (var lead = leadNights; lead >= -followNights; lead--) {
          final day = byDay[_shift(episode.start, -lead)];
          final reading = SignalReading.of(
            signal,
            day?.metric(signal.metric),
            baseline,
          );
          if (reading == null) continue;
          readable = true;
          if (!reading.isOff) continue;
          firstOff ??= lead;
          if (peak == null || reading.change.abs() > peak.abs()) {
            peak = reading.change;
          }
        }
        if (firstOff != null) found[signal]!.add((lead: firstOff, peak: peak!));
      }
      if (readable) analysed++;
    }

    final leads = [
      for (final MapEntry(key: signal, value: moves) in found.entries)
        if (moves.isNotEmpty)
          SignalLead(
            signal: signal,
            moved: moves.length,
            leadNights: RobustStats.median(
              moves.map((m) => m.lead.toDouble()),
            )!.round(),
            typicalPeak: RobustStats.median(moves.map((m) => m.peak))!,
          ),
    ]..sort((a, b) => b.moved.compareTo(a.moved));

    return IllnessSignature(episodes: analysed, leads: leads);
  }

  static DateTime _shift(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  /// Whole calendar days from [from] to [to], immune to daylight saving.
  static int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
}
