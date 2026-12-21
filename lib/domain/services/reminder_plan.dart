class PlannedReminder {
  const PlannedReminder(this.id, this.at, this.title, this.body);
  final int id;
  final DateTime at;
  final String title, body;
}

/// One-week horizon. Local calendar construction preserves DST transitions.
List<PlannedReminder> planReminders({
  required DateTime now,
  required int bedtimeMinutes,
  required bool bedtimeEnabled,
  required bool caffeineEnabled,
  double caffeineLeadHours = 9,
}) {
  final reminders = <PlannedReminder>[];
  for (var i = 0; i < 7; i++) {
    final bed = DateTime(
      now.year,
      now.month,
      now.day + i,
      bedtimeMinutes ~/ 60,
      bedtimeMinutes % 60,
    );
    final windDown = bed.subtract(const Duration(minutes: 45));
    final cutoff = bed.subtract(
      Duration(minutes: (caffeineLeadHours * 60).round()),
    );
    if (bedtimeEnabled && windDown.isAfter(now)) {
      reminders.add(
        PlannedReminder(500 + i, windDown, 'Wind down', 'Almost time for bed.'),
      );
    }
    if (caffeineEnabled && cutoff.isAfter(now)) {
      reminders.add(
        PlannedReminder(
          700 + i,
          cutoff,
          'Your caffeine planning cutoff',
          'Time for your last coffee, if you want to sleep on schedule.',
        ),
      );
    }
  }
  return reminders;
}
