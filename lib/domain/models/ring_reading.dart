class RingReading {
  const RingReading({
    this.heartRate,
    this.steps,
    this.battery,
    this.spO2,
    required this.timestamp,
    this.calories,
    this.distanceMeters,
    this.timeIndex,
  });

  final int? heartRate;
  final int? steps;
  final int? battery;
  final int? spO2;
  final DateTime timestamp;
  final int? calories;
  final int? distanceMeters;
  final int? timeIndex;

  RingReading copyWith({
    int? heartRate,
    int? steps,
    int? battery,
    int? spO2,
    DateTime? timestamp,
    int? calories,
    int? distanceMeters,
    int? timeIndex,
  }) {
    return RingReading(
      heartRate: heartRate ?? this.heartRate,
      steps: steps ?? this.steps,
      battery: battery ?? this.battery,
      spO2: spO2 ?? this.spO2,
      timestamp: timestamp ?? this.timestamp,
      calories: calories ?? this.calories,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      timeIndex: timeIndex ?? this.timeIndex,
    );
  }
}

class RingActivityInterval {
  const RingActivityInterval({
    required this.timeIndex,
    required this.steps,
    required this.calories,
    required this.distanceMeters,
  });

  final int timeIndex;
  final int steps;
  final int calories;
  final int distanceMeters;
}

class RingDailySummary {
  const RingDailySummary({
    required this.date,
    required this.totalSteps,
    required this.calories,
    required this.distanceMeters,
    required this.battery,
    this.avgHeartRate,
    this.avgSpO2,
  });

  final DateTime date;
  final int totalSteps;
  final int calories;
  final int distanceMeters;
  final int? battery;
  final int? avgHeartRate;
  final int? avgSpO2;
}

class ComputedScores {
  const ComputedScores({
    required this.date,
    required this.readiness,
    required this.sleepEstimate,
    required this.activityScore,
    required this.readinessLabel,
  });

  final DateTime date;
  final int readiness;
  final int sleepEstimate;
  final int activityScore;
  final String readinessLabel;
}

enum RingConnectionState {
  disconnected,
  scanning,
  connecting,
  connected,
  reconnecting,
}
