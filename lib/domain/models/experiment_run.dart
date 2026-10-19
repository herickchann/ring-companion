class ExperimentRun {
  const ExperimentRun({
    required this.id,
    required this.habit,
    required this.metric,
    required this.start,
    this.durationDays = 14,
    this.baselineDays = 14,
    this.adherentDays = const [],
    this.stopped = false,
  });
  final String id, habit, metric;
  final DateTime start;
  final int durationDays, baselineDays;
  final List<String> adherentDays;
  final bool stopped;
  DateTime get end =>
      DateTime(start.year, start.month, start.day + durationDays);
  Map<String, Object?> toJson() => {
    'id': id,
    'habit': habit,
    'metric': metric,
    'start': start.toIso8601String(),
    'durationDays': durationDays,
    'baselineDays': baselineDays,
    'adherentDays': adherentDays,
    'stopped': stopped,
    'version': 1,
  };
  factory ExperimentRun.fromJson(Map<String, dynamic> json) => ExperimentRun(
    id: json['id'] as String,
    habit: json['habit'] as String,
    metric: json['metric'] as String,
    start: DateTime.parse(json['start'] as String),
    durationDays: json['durationDays'] as int? ?? 14,
    baselineDays: json['baselineDays'] as int? ?? 14,
    adherentDays: (json['adherentDays'] as List? ?? []).cast<String>(),
    stopped: json['stopped'] as bool? ?? false,
  );
}
