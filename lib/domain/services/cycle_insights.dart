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

/// Reads the sustained temperature shift that follows ovulation.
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
          phase: delta >= shiftThresholdCelsius
              ? CyclePhaseGuess.luteal
              : CyclePhaseGuess.follicular,
        ),
      );
    }

    // A single warm night is noise; a phase needs three consecutive days.
    final smoothed = _smooth(signals);
    final currentPhase = smoothed.last.phase;
    var daysInPhase = 0;
    for (final signal in smoothed.reversed) {
      if (signal.phase != currentPhase) break;
      daysInPhase++;
    }

    return CycleSummary(
      signals: smoothed,
      currentPhase: currentPhase,
      daysInPhase: daysInPhase,
      hasEnoughData: true,
    );
  }

  List<CycleSignal> _smooth(List<CycleSignal> signals) {
    if (signals.length < 3) return signals;
    final result = <CycleSignal>[];
    for (var i = 0; i < signals.length; i++) {
      final window = signals.sublist(
        (i - 1).clamp(0, signals.length - 1),
        (i + 2).clamp(0, signals.length),
      );
      final lutealCount = window
          .where((s) => s.phase == CyclePhaseGuess.luteal)
          .length;
      result.add(
        CycleSignal(
          date: signals[i].date,
          temperatureDelta: signals[i].temperatureDelta,
          phase: lutealCount > window.length / 2
              ? CyclePhaseGuess.luteal
              : CyclePhaseGuess.follicular,
        ),
      );
    }
    return result;
  }
}
