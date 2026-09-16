class RingAlarm {
  const RingAlarm({
    required this.hour,
    required this.minute,
    this.enabled = true,
    this.weekdayMask = 0x7f,
    this.label = '',
  });

  final int hour;
  final int minute;
  final bool enabled;

  /// Bit 0 = Monday through bit 6 = Sunday. 0x7F is every day.
  final int weekdayMask;
  final String label;

  bool repeatsOn(int weekday) => (weekdayMask >> (weekday - 1)) & 1 == 1;

  bool get repeatsDaily => weekdayMask & 0x7f == 0x7f;

  RingAlarm copyWith({
    int? hour,
    int? minute,
    bool? enabled,
    int? weekdayMask,
    String? label,
  }) {
    return RingAlarm(
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      enabled: enabled ?? this.enabled,
      weekdayMask: weekdayMask ?? this.weekdayMask,
      label: label ?? this.label,
    );
  }
}
