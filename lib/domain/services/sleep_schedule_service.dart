import 'dart:math' as math;
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/sleep.dart';

class SleepSchedule {
  const SleepSchedule({
    required this.bedtime,
    required this.recordedDays,
    required this.shortfallMinutes,
    this.bedtimeSpread,
    this.wakeSpread,
    this.midpointSpread,
  });
  final DateTime bedtime;
  final int recordedDays;
  final int shortfallMinutes;
  final double? bedtimeSpread;
  final double? wakeSpread;
  final double? midpointSpread;
  DateTime get windDown => bedtime.subtract(const Duration(minutes: 45));
}

class SleepScheduleService {
  const SleepScheduleService();
  static int minuteOfDay(DateTime t) => t.hour * 60 + t.minute;
  static double circularDistance(double a, double b) =>
      ((a - b + 720) % 1440 - 720).abs();
  static double? spread(Iterable<double> input) {
    final values = input.toList();
    if (values.length < 4) return null;
    final x = values.fold<double>(0, (s, v) => s + math.cos(v * math.pi / 720));
    final y = values.fold<double>(0, (s, v) => s + math.sin(v * math.pi / 720));
    if (x.abs() + y.abs() < .0001) return 720;
    final mean = (math.atan2(y, x) * 720 / math.pi + 1440) % 1440;
    return math.sqrt(
      values.fold<double>(
            0,
            (s, v) => s + math.pow(circularDistance(v, mean), 2),
          ) /
          values.length,
    );
  }

  SleepSchedule analyze(
    List<DailyMetrics> history, {
    required DateTime now,
    required int goalMinutes,
    int wakeMinutes = 420,
    int? bedtimeOverride,
  }) {
    final today = startOfDay(now);
    final start = DateTime(today.year, today.month, today.day - 6);
    final days = <DateTime, DailyMetrics>{};
    for (final day in history) {
      final date = startOfDay(day.date);
      if (!date.isBefore(start) &&
          !date.isAfter(today) &&
          day.sleep?.isUsable == true) {
        days[date] = day;
      }
    }
    final sessions = days.values.map((d) => d.sleep!).toList();
    var shortfall = 0;
    for (final day in days.values) {
      final main = day.sleep!;
      final naps = day.naps.where((n) => n.napConfirmed && n.isUsable);
      final minutes = unionSleepMinutes([main, ...naps]);
      shortfall += math.max(0, goalMinutes - minutes);
    }
    final bedMinute = (bedtimeOverride ?? (wakeMinutes - goalMinutes)) % 1440;
    var bed = DateTime(
      now.year,
      now.month,
      now.day,
      bedMinute ~/ 60,
      bedMinute % 60,
    );
    if (!bed.isAfter(now)) {
      bed = DateTime(
        now.year,
        now.month,
        now.day + 1,
        bedMinute ~/ 60,
        bedMinute % 60,
      );
    }
    return SleepSchedule(
      bedtime: bed,
      recordedDays: days.length,
      shortfallMinutes: shortfall,
      bedtimeSpread: spread(
        sessions.map((s) => minuteOfDay(s.start).toDouble()),
      ),
      wakeSpread: spread(sessions.map((s) => minuteOfDay(s.end).toDouble())),
      midpointSpread: spread(
        sessions.map(
          (s) => minuteOfDay(s.start.add(s.timeInBed ~/ 2)).toDouble(),
        ),
      ),
    );
  }

  /// Merge actual staged sleep intervals, so overlapping naps never add twice.
  static int unionSleepMinutes(List<SleepSession> sessions) {
    final intervals =
        sessions
            .expand((s) => s.segments.where((p) => p.stage.isAsleep))
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start));
    DateTime? start, end;
    var total = 0;
    for (final p in intervals) {
      if (end == null || p.start.isAfter(end)) {
        if (end != null) total += end.difference(start!).inMinutes;
        start = p.start;
        end = p.end;
      } else if (p.end.isAfter(end)) {
        end = p.end;
      }
    }
    if (end != null) total += end.difference(start!).inMinutes;
    return total;
  }
}
