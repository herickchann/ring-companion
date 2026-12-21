/// The moment the ring's clock was moved to [utcOffset].
typedef RingClockSetting = ({DateTime setAt, Duration utcOffset});

/// Turns the wall-clock times in the ring's log into real moments.
///
/// The ring has no idea of time zones: it logs whatever its clock says, and
/// keeps those times when the clock is moved. So a reading has to be dated by
/// the offset the ring was on when it was logged. Dating it by the phone's
/// present offset re-files the whole log hours away from itself after a trip,
/// alongside the copy that was saved before it.
class RingClock {
  const RingClock([this.settings = const []]);

  factory RingClock.fromJson(Map<String, dynamic>? json) => RingClock([
    for (final setting in (json?['settings'] as List?) ?? const [])
      (
        setAt: DateTime.parse(setting['setAt'] as String),
        utcOffset: Duration(minutes: setting['utcOffsetMinutes'] as int),
      ),
  ]);

  /// Changes of offset, oldest first.
  final List<RingClockSetting> settings;

  Duration? get utcOffset => settings.lastOrNull?.utcOffset;

  /// The offset in force at [moment], or null before the record begins.
  Duration? offsetAt(DateTime moment) => settings
      .where((setting) => !setting.setAt.isAfter(moment))
      .lastOrNull
      ?.utcOffset;

  /// This clock after being set at [now], in the phone's local time.
  RingClock setTo(DateTime now) => now.timeZoneOffset == utcOffset
      ? this
      : RingClock([...settings, (setAt: now, utcOffset: now.timeZoneOffset)]);

  /// When the ring's clock read [minuteOfDay] minutes past midnight on [day].
  ///
  /// Travelling west repeats some hours. The ring writes over its older entry
  /// as it lives them again, so the latest setting that fits is the right one.
  /// Travelling east skips some, and the slot the clock landed in can begin in
  /// the skipped part; it still belongs to the setting that landed there.
  DateTime resolve(DateTime day, int minuteOfDay, {DateTime? now}) {
    if (settings.isEmpty) {
      return DateTime(day.year, day.month, day.day, 0, minuteOfDay);
    }
    final reading = DateTime.utc(day.year, day.month, day.day, 0, minuteOfDay);
    var until = now ?? DateTime.now();
    for (var i = settings.length - 1; i >= 0; i--) {
      final setAt = settings[i].setAt;
      final moment = reading.subtract(settings[i].utcOffset);
      final loggedSince =
          i == 0 ||
          !moment.isBefore(setAt) ||
          !reading.subtract(settings[i - 1].utcOffset).isBefore(setAt);
      if (loggedSince && !moment.isAfter(until)) return moment.toLocal();
      until = setAt;
    }
    return reading.subtract(settings.last.utcOffset).toLocal();
  }

  Map<String, Object?> toJson() => {
    'settings': [
      for (final setting in settings)
        {
          'setAt': setting.setAt.toUtc().toIso8601String(),
          'utcOffsetMinutes': setting.utcOffset.inMinutes,
        },
    ],
  };
}
