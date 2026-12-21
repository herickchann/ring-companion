import 'package:ring_companion/data/repositories/recovery_repository.dart';
import 'package:ring_companion/domain/services/recovery_evaluation.dart';
import 'package:ring_companion/data/colmi/debug_trace.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Rect;

import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/sleep.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';
import 'package:ring_companion/domain/services/workout_features.dart';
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

  /// Writes the export, as one file for JSON and up to two for CSV.
  ///
  /// The charge log goes out with the rest because it is the only record of
  /// what the ring has claimed about its own battery over time, and that
  /// claim is the thing most worth checking: this firmware answers 100 for
  /// long stretches, and a flat column here is the difference between a ring
  /// that never moves and an app that stopped asking.
  Future<List<File>> exportDailyMetrics(
    List<DailyMetrics> history, {
    ExportFormat format = ExportFormat.csv,
    Directory? outputDirectory,
  }) async {
    final directory =
        outputDirectory ?? await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().toIso8601String().split('T').first;
    final battery = await _database.allBatteryReadings();
    final workouts = await _database.workoutsBetween(
      DateTime(2000),
      DateTime.now().add(const Duration(days: 1)),
    );

    if (format == ExportFormat.json) {
      final file = File('${directory.path}/ringbuddy-$stamp.json');
      final metadata = await exportMetadata();
      await file.writeAsString(_toJson(history, battery, workouts, metadata));
      return [file];
    }

    // Two series of different shapes — one row per day, one row per change in
    // reported charge. Sharing a sheet would mean padding one of them with
    // empty columns the whole way down, so they go out as two files.
    final files = <File>[
      await File(
        '${directory.path}/ringbuddy-$stamp.csv',
      ).writeAsString(_toCsv(history)),
    ];
    if (battery.isNotEmpty) {
      files.add(
        await File(
          '${directory.path}/ringbuddy-battery-$stamp.csv',
        ).writeAsString(_batteryCsv(battery)),
      );
    }
    // One row per session, with the measurements it was recognised by. This is
    // the file to take elsewhere: labelled sessions and their features are
    // exactly what any other classifier would need to be trained on.
    if (workouts.isNotEmpty) {
      files.add(
        await File(
          '${directory.path}/ringbuddy-workouts-$stamp.csv',
        ).writeAsString(_workoutsCsv(workouts)),
      );
    }
    final metadata = await exportMetadata();
    files.add(
      await File(
        '${directory.path}/ringbuddy-context-$stamp.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(metadata)),
    );
    return files;
  }

  Future<Map<String, Object?>> exportMetadata() async => {
    'formatVersion': 3,
    'recoveryEvaluation': const RecoveryEvaluation().summarize(
      await RecoveryRepository(_database).entries(),
    ),
    'journalExperimentsAndEdits': [
      for (final row in await (_database.select(
        _database.localDocuments,
      )..where((t) => t.healthData.equals(true))).get())
        {
          'key': row.key,
          'updatedAt': row.updatedAt.toUtc().toIso8601String(),
          'value': jsonDecode(row.payload),
        },
    ],
    'sampleEvidence': [
      for (final row in await _database.select(_database.sampleEvidence).get())
        {
          'stream': row.stream,
          'timestamp': row.timestamp.toUtc().toIso8601String(),
          'observedAt': row.observedAt.toUtc().toIso8601String(),
          'observedFirmware': row.firmware,
          'hardware': row.hardware,
          'definition': row.definition,
        },
    ],
    'syncCoverage': [
      for (final row in await _database.select(_database.syncCoverage).get())
        {
          'stream': row.stream,
          'requestedDay': _isoDate(row.requestedDay),
          'outcome': row.outcome,
          'observedAt': row.observedAt.toUtc().toIso8601String(),
        },
    ],
    'scoreSnapshots': [
      for (final row in await _database.select(_database.scoreSnapshots).get())
        {
          'date': _isoDate(row.date),
          'kind': row.kind,
          'algorithm': row.algorithm,
          'recordedAt': row.recordedAt.toUtc().toIso8601String(),
          'score': jsonDecode(row.payload),
        },
    ],
    'definitions': {
      'ringHrv': 'Unverified vendor scalar; not RMSSD or SDNN',
      'oxygen':
          'Hourly min/max ranges; midpoint is not a time-weighted average',
      'firmware':
          'Firmware observed during sync, not independently verified at measurement time',
      'coverage': 'Transfer outcomes do not prove wear or sensor accuracy',
    },
  };

  Future<void> shareDailyMetrics(
    List<DailyMetrics> history, {
    ExportFormat format = ExportFormat.csv,
    Rect? sharePositionOrigin,
  }) async {
    final files = await exportDailyMetrics(history, format: format);
    await SharePlus.instance.share(
      ShareParams(
        files: [for (final file in files) XFile(file.path)],
        subject: 'RingBuddy export',
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  /// Every change in the charge the ring reported, oldest first.
  String _batteryCsv(List<BatteryReadingRow> readings) {
    final rows = <String>['timestamp,level,charging'];
    for (final reading in readings) {
      rows.add(
        [
          reading.timestamp.toIso8601String(),
          '${reading.level}',
          reading.charging ? '1' : '0',
        ].join(','),
      );
    }
    return rows.join('\n');
  }

  String _toCsv(List<DailyMetrics> history) {
    const headers = [
      'date',
      'resting_heart_rate',
      'average_heart_rate',
      'ring_hrv_vendor_units',
      'stress',
      'spo2_range_midpoint',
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
          day.activityIntervals.isEmpty ? '' : '${day.steps}',
          day.activityIntervals.isEmpty ? '' : '${day.calories}',
          day.activityIntervals.isEmpty ? '' : '${day.distanceMeters}',
          day.activityIntervals.isEmpty ? '' : '${day.activeMinutes}',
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

  static const _featureKeys = [
    Feature.duration,
    Feature.cadence,
    Feature.burstiness,
    Feature.meanIntensity,
    Feature.peakIntensity,
    Feature.spread,
    Feature.met,
    Feature.recovery,
    Feature.startHour,
    Feature.heartRateSamples,
    Feature.motionEnergy,
    Feature.motionFrequency,
    Feature.motionRegularity,
    Feature.motionBurstiness,
  ];

  String _workoutsCsv(List<DetectedWorkout> workouts) {
    final rows = <String>[
      [
        'start',
        'end',
        'kind',
        'confirmed',
        'origin',
        'confidence',
        'steps',
        'kcal',
        'kcal_from_heart_rate',
        'avg_hr',
        'peak_hr',
        ..._featureKeys,
      ].join(','),
    ];
    for (final w in workouts) {
      rows.add(
        [
          w.start.toIso8601String(),
          w.end.toIso8601String(),
          w.kind.name,
          w.confirmed,
          w.origin.name,
          _num(w.confidence, decimals: 2),
          w.steps,
          w.calories,
          w.caloriesFromHeartRate,
          w.averageHeartRate ?? '',
          w.peakHeartRate ?? '',
          for (final key in _featureKeys) _num(w.features[key], decimals: 3),
        ].join(','),
      );
    }
    return rows.join('\n');
  }

  String _toJson(
    List<DailyMetrics> history,
    List<BatteryReadingRow> battery,
    List<DetectedWorkout> workouts,
    Map<String, Object?> metadata,
  ) {
    return const JsonEncoder.withIndent('  ').convert({
      'exportedAt': DateTime.now().toIso8601String(),
      'source': 'RingBuddy',
      'context': metadata,
      'batteryReadings': [
        for (final reading in battery)
          {
            'timestamp': reading.timestamp.toIso8601String(),
            'level': reading.level,
            'charging': reading.charging,
          },
      ],
      'workouts': [
        for (final w in workouts)
          {
            'start': w.start.toIso8601String(),
            'end': w.end.toIso8601String(),
            'kind': w.kind.name,
            'confirmed': w.confirmed,
            'origin': w.origin.name,
            'confidence': w.confidence,
            'steps': w.steps,
            'calories': w.calories,
            'caloriesFromHeartRate': w.caloriesFromHeartRate,
            'averageHeartRate': w.averageHeartRate,
            'peakHeartRate': w.peakHeartRate,
            'features': w.features.values,
          },
      ],
      'metricDefinitions': {
        'ringHrv':
            'Vendor scalar; statistic and units unverified; not RMSSD/SDNN',
        'oxygen':
            'Hourly min/max range; midpoint is not a time-weighted average',
      },
      'days': history.map((day) {
        final sleep = day.sleep;
        return {
          'date': _isoDate(day.date),
          'restingHeartRate': day.restingHeartRate,
          'averageHeartRate': day.averageHeartRate,
          'ringHrvVendorUnits': day.averageHrv,
          'stress': day.averageStress,
          'spO2RangeMidpoint': day.averageSpO2,
          'spO2Lowest': day.lowestSpO2,
          'skinTemperatureC': day.skinTemperature,
          'steps': day.activityIntervals.isEmpty ? null : day.steps,
          'calories': day.activityIntervals.isEmpty ? null : day.calories,
          'distanceMeters': day.activityIntervals.isEmpty
              ? null
              : day.distanceMeters,
          'activeMinutes': day.activityIntervals.isEmpty
              ? null
              : day.activeMinutes,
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
  Future<void> deleteAllHealthData({Directory? directory}) async {
    await _database.deleteAllHealthData();
    await DebugTrace.close();
    final root = directory ?? await getApplicationDocumentsDirectory();
    for (final entry in root.listSync()) {
      if (entry is File &&
          entry.uri.pathSegments.last.startsWith('ringbuddy-') &&
          (entry.path.endsWith('.json') || entry.path.endsWith('.csv'))) {
        await entry.delete();
      }
    }
    final captures = Directory('${root.path}/diagnostics');
    if (await captures.exists()) await captures.delete(recursive: true);
    await DebugTrace.deleteCapture();
  }
}
