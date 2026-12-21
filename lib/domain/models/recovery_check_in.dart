/// Local, versioned self-report paired with the assessment available at entry.
/// Retrospective corrections are retained but excluded from evaluation.
class RecoveryCheckIn {
  const RecoveryCheckIn({
    required this.recordedAt,
    required this.day,
    required this.fatigue,
    required this.stress,
    required this.unwell,
    required this.context,
    required this.note,
    required this.assessment,
    this.viewedScore,
    this.correctedAt,
  });
  final DateTime recordedAt;
  final DateTime day;
  final int fatigue; // 0 none, 1 mild, 2 moderate, 3 high
  final int stress; // 0 low, 1 medium, 2 high
  final bool unwell;
  final bool? viewedScore;
  final List<String> context;
  final String note;
  final Map<String, dynamic> assessment;
  final DateTime? correctedAt;
  String get key =>
      'recovery-check-in:${day.toIso8601String().split('T').first}';
  Map<String, Object?> toJson() => {
    'version': 1,
    'recordedAt': recordedAt.toUtc().toIso8601String(),
    'utcOffsetMinutes': recordedAt.timeZoneOffset.inMinutes,
    'day': day.toIso8601String(),
    'fatigue': fatigue,
    'stress': stress,
    'unwell': unwell,
    'viewedScore': viewedScore,
    'context': context,
    'note': note,
    'assessment': assessment,
    'correctedAt': correctedAt?.toUtc().toIso8601String(),
  };
  factory RecoveryCheckIn.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Unknown check-in version');
    }
    final fatigue = json['fatigue'] as int;
    final stress = json['stress'] as int;
    if (fatigue < 0 || fatigue > 3 || stress < 0 || stress > 2) {
      throw const FormatException('Invalid check-in ratings');
    }
    return RecoveryCheckIn(
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      day: DateTime.parse(json['day'] as String),
      fatigue: json['fatigue'] as int,
      stress: json['stress'] as int,
      unwell: json['unwell'] as bool,
      viewedScore: json['viewedScore'] as bool?,
      context: (json['context'] as List).cast<String>(),
      note: json['note'] as String,
      assessment: (json['assessment'] as Map).cast<String, dynamic>(),
      correctedAt: DateTime.tryParse(json['correctedAt'] as String? ?? ''),
    );
  }
}
