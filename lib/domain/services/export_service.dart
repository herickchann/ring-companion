import 'dart:convert';
import 'dart:io';

import 'package:colmi_portal/data/local/app_database.dart';
import 'package:colmi_portal/domain/models/daily_metrics.dart';
import 'package:colmi_portal/domain/models/sleep.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

enum ExportFormat { csv, json }

/// Writes the local record out to a file the user owns.
///
/// The app keeps everything on device, so export is the only way data leaves
/// it — which makes it a feature rather than an afterthought.
class ExportService {
  const ExportService(this._database);

  final AppDatabase _database;

  Future<File> exportDailyMetrics(
    List<DailyMetrics> history, {
    ExportFormat format = ExportFormat.csv,
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final extension = format == ExportFormat.csv ? 'csv' : 'json';
    final file = File('${directory.path}/colmi-portal-$stamp.$extension');

    final content = format == ExportFormat.csv
        ? _toCsv(history)
        : _toJson(history);
    return file.writeAsString(content);
  }

  Future<void> shareDailyMetrics(
    List<DailyMetrics> history, {
    ExportFormat format = ExportFormat.csv,
  }) async {
    final file = await exportDailyMetrics(history, format: format);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Colmi Portal export',
      ),
    );
  }

  String _toCsv(List<DailyMetrics> history) {
    const headers = [
      'date',
      'resting_heart_rate',
      'average_heart_rate',
      'hrv_ms',
      'stress',
      'spo2_average',
      'spo2_lowest',
      'skin_temperature_c',
      'steps',
      'calories',
      'distance_m',
      'active_minutes',
      'sleep_total_min',
      'sleep_deep_min',
      'sleep_light_min',
      'sleep_rem_min',
      'sleep_awake_min',
      'sleep_efficiency',
      'bedtime',
      'wake_time',
    ];

    final rows = <String>[headers.join(',')];
    for (final day in history) {
      final sleep = day.sleep;
      rows.add(
        [
          _isoDate(day.date),
          _num(day.restingHeartRate),
          _num(day.averageHeartRate),
          _num(day.averageHrv),
          _num(day.averageStress),
          _num(day.averageSpO2),
          day.lowestSpO2?.toString() ?? '',
          _num(day.skinTemperature, decimals: 2),
          '${day.steps}',
          '${day.calories}',
          '${day.distanceMeters}',
          '${day.activeMinutes}',
          sleep == null ? '' : '${sleep.asleepMinutes}',
          sleep == null ? '' : '${sleep.minutesIn(SleepStage.deep)}',
          sleep == null ? '' : '${sleep.minutesIn(SleepStage.light)}',
          sleep == null ? '' : '${sleep.minutesIn(SleepStage.rem)}',
          sleep == null ? '' : '${sleep.awakeMinutes}',
          sleep == null ? '' : sleep.efficiency.toStringAsFixed(3),
          sleep == null ? '' : sleep.start.toIso8601String(),
          sleep == null ? '' : sleep.end.toIso8601String(),
        ].join(','),
      );
    }
    return rows.join('\n');
  }

  String _toJson(List<DailyMetrics> history) {
    return const JsonEncoder.withIndent('  ').convert({
      'exportedAt': DateTime.now().toIso8601String(),
      'source': 'Colmi Portal',
      'days': history.map((day) {
        final sleep = day.sleep;
        return {
          'date': _isoDate(day.date),
          'restingHeartRate': day.restingHeartRate,
          'averageHeartRate': day.averageHeartRate,
          'hrvMs': day.averageHrv,
          'stress': day.averageStress,
          'spO2Average': day.averageSpO2,
          'spO2Lowest': day.lowestSpO2,
          'skinTemperatureC': day.skinTemperature,
          'steps': day.steps,
          'calories': day.calories,
          'distanceMeters': day.distanceMeters,
          'activeMinutes': day.activeMinutes,
          if (sleep != null)
            'sleep': {
              'start': sleep.start.toIso8601String(),
              'end': sleep.end.toIso8601String(),
              'asleepMinutes': sleep.asleepMinutes,
              'inBedMinutes': sleep.inBedMinutes,
              'efficiency': sleep.efficiency,
              'latencyMinutes': sleep.latencyMinutes,
              'wakeEpisodes': sleep.wakeEpisodes,
              'stages': sleep.segments
                  .map(
                    (segment) => {
                      'start': segment.start.toIso8601String(),
                      'stage': segment.stage.name,
                      'minutes': segment.minutes,
                    },
                  )
                  .toList(),
            },
        };
      }).toList(),
    });
  }

  String _isoDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  String _num(double? value, {int decimals = 1}) =>
      value == null ? '' : value.toStringAsFixed(decimals);

  /// Removes every health sample while leaving the paired ring in place.
  Future<void> deleteAllHealthData() => _database.deleteAllHealthData();
}
