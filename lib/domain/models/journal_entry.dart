enum JournalKind {
  caffeine,
  meal,
  period,
  energy,
  rested,
  dayType,
  breathing;

  String get label => switch (this) {
    caffeine => 'Caffeine',
    meal => 'Meal',
    period => 'Period start',
    energy => 'Energy',
    rested => 'Feeling rested',
    dayType => 'Day type',
    breathing => 'Breathing session',
  };
}

class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.kind,
    required this.at,
    this.amount,
    this.note = '',
    required this.utcOffsetMinutes,
  });
  final String id;
  final JournalKind kind;
  final DateTime at;
  final double? amount;
  final String note;
  final int utcOffsetMinutes;
  DateTime get recordedDay {
    final clock = at.toUtc().add(Duration(minutes: utcOffsetMinutes));
    return DateTime(clock.year, clock.month, clock.day);
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'at': at.toUtc().toIso8601String(),
    'amount': amount,
    'note': note,
    'utcOffsetMinutes': utcOffsetMinutes,
    'version': 1,
  };
  factory JournalEntry.fromJson(Map<String, dynamic> json) => JournalEntry(
    id: json['id'] as String,
    kind: JournalKind.values.byName(json['kind'] as String),
    at: DateTime.parse(json['at'] as String),
    amount: (json['amount'] as num?)?.toDouble(),
    note: json['note'] as String? ?? '',
    utcOffsetMinutes: json['utcOffsetMinutes'] as int? ?? 0,
  );
}
