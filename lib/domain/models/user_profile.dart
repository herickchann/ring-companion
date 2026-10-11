enum BiologicalSex {
  female(0),
  male(1);

  const BiologicalSex(this.protocolValue);

  /// Value the ring expects in its user-preferences packet.
  final int protocolValue;
}

/// Body metrics pushed to the ring so its on-device calorie and distance
/// calculations are correct, and used app-side for score normalisation.
class UserProfile {
  const UserProfile({
    this.heightCm = 175,
    this.weightKg = 70,
    this.age = 30,
    this.sex = BiologicalSex.male,
    this.stepGoal = 8000,
    this.sleepGoalMinutes = 480,
    this.calorieGoal = 500,
    this.bedtimeHour = 23,
    this.bedtimeMinute = 0,
  });

  final int heightCm;
  final int weightKg;
  final int age;
  final BiologicalSex sex;
  final int stepGoal;
  final int sleepGoalMinutes;
  final int calorieGoal;
  final int bedtimeHour;
  final int bedtimeMinute;

  UserProfile copyWith({
    int? heightCm,
    int? weightKg,
    int? age,
    BiologicalSex? sex,
    int? stepGoal,
    int? sleepGoalMinutes,
    int? calorieGoal,
    int? bedtimeHour,
    int? bedtimeMinute,
  }) {
    return UserProfile(
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      age: age ?? this.age,
      sex: sex ?? this.sex,
      stepGoal: stepGoal ?? this.stepGoal,
      sleepGoalMinutes: sleepGoalMinutes ?? this.sleepGoalMinutes,
      calorieGoal: calorieGoal ?? this.calorieGoal,
      bedtimeHour: bedtimeHour ?? this.bedtimeHour,
      bedtimeMinute: bedtimeMinute ?? this.bedtimeMinute,
    );
  }

  /// Age-predicted maximum heart rate, from Tanaka, Monahan & Seals (2001):
  /// 208 − 0.7 × age. Pooled from 351 studies, it holds better than the old
  /// 220 − age, which runs high in the young and low in the old.
  double get predictedMaxHeartRate => 208 - 0.7 * age;

  /// [predictedMaxHeartRate], to the beat, for zone boundaries.
  int get maxHeartRate => predictedMaxHeartRate.round();
}
