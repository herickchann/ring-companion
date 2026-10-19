import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';

enum CyclePhaseGuess { follicular, luteal, unknown }

class CycleSignal {
  const CycleSignal({
    required this.date,
    required this.temperatureDelta,
    required this.phase,
  });

  final DateTime date;

  /// Skin temperature relative to the personal baseline, in °C.
  final double temperatureDelta;
  final CyclePhaseGuess phase;
}

class CycleSummary {
  const CycleSummary({
    required this.signals,
    required this.currentPhase,
    required this.daysInPhase,
    required this.hasEnoughData,
  });

  final List<CycleSignal> signals;
  final CyclePhaseGuess currentPhase;
  final int daysInPhase;
  final bool hasEnoughData;
}

/// Descriptive skin-temperature history. No phase or ovulation inference.
///
/// This is a pattern in your own temperature record, not a medical
/// assessment, and it says nothing about fertility. It is opt-in, and the app
/// says plainly when there isn't enough history to show anything.
class CycleInsights {
  const CycleInsights({this.shiftThresholdCelsius = 0.15});

  /// A sustained rise of roughly this much marks the luteal shift.
  final double shiftThresholdCelsius;

  /// Days of temperature history needed before any pattern is shown.
  static const requiredDays = 21;

  CycleSummary analyse({
    required List<DailyMetrics> history,
    required MetricBaseline temperatureBaseline,
  }) {
    final withTemperature =
        history.where((day) => day.skinTemperature != null).toList()
          ..sort((a, b) => a.date.compareTo(b.date));

    if (withTemperature.length < requiredDays ||
        !temperatureBaseline.isUsable) {
      return const CycleSummary(
        signals: [],
        currentPhase: CyclePhaseGuess.unknown,
        daysInPhase: 0,
        hasEnoughData: false,
      );
    }

    final signals = <CycleSignal>[];
    for (final day in withTemperature) {
      final delta = day.skinTemperature! - temperatureBaseline.typical;
      signals.add(
        CycleSignal(
          date: day.date,
          temperatureDelta: delta,
          phase: CyclePhaseGuess.unknown,
        ),
      );
    }

    return CycleSummary(
      signals: signals,
      currentPhase: CyclePhaseGuess.unknown,
      daysInPhase: 0,
      hasEnoughData: true,
    );
  }
}
