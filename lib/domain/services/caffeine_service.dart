import 'dart:math' as math;
import 'package:ring_companion/domain/models/journal_entry.dart';

class CaffeineEstimate {
  const CaffeineEstimate(this.milligrams, this.low, this.high);
  final double milligrams;
  final double low;
  final double high;
}

class CaffeineService {
  const CaffeineService();
  CaffeineEstimate estimate(
    Iterable<JournalEntry> entries,
    DateTime at, {
    double halfLifeHours = 5,
  }) {
    if (!halfLifeHours.isFinite || halfLifeHours < 1.5 || halfLifeHours > 9.5) {
      throw ArgumentError('Half-life assumption must be 1.5–9.5 hours.');
    }
    double remaining(double halfLife) => entries
        .where(
          (e) =>
              e.kind == JournalKind.caffeine &&
              !e.at.isAfter(at) &&
              e.amount != null &&
              e.amount!.isFinite &&
              e.amount! >= 0,
        )
        .fold(
          0.0,
          (sum, e) =>
              sum +
              e.amount! *
                  math.pow(2, -at.difference(e.at).inSeconds / 3600 / halfLife),
        );
    return CaffeineEstimate(
      remaining(halfLifeHours),
      remaining(math.max(1.5, halfLifeHours - 2)),
      remaining(math.min(9.5, halfLifeHours + 2)),
    );
  }

  DateTime cutoff(DateTime bedtime, {double leadHours = 9}) {
    if (!leadHours.isFinite || leadHours < 4 || leadHours > 12) {
      throw ArgumentError('Choose a planning lead of 4–12 hours.');
    }
    return bedtime.subtract(Duration(minutes: (leadHours * 60).round()));
  }
}
