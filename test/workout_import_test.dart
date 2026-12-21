import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/workout_kind.dart';
import 'package:ring_companion/domain/services/health_sync_service.dart';
import 'package:ring_companion/domain/services/workout_detector.dart';

DetectedWorkout workout(
  DateTime start,
  int minutes,
  WorkoutOrigin origin, {
  bool confirmed = false,
}) => DetectedWorkout(
  start: start,
  end: start.add(Duration(minutes: minutes)),
  kind: WorkoutKind.run,
  steps: 0,
  calories: 0,
  origin: origin,
  confirmed: confirmed,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  final day = DateTime(2026, 2, 13);
  final start = DateTime(2026, 2, 13, 18);

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    await db.close();
  });

  test(
    'Import replaces a ring guess and stays single on re-import and ring sync',
    () async {
      final guess = workout(
        start.add(const Duration(minutes: 3)),
        25,
        WorkoutOrigin.steps,
      );
      final imported = workout(
        start,
        30,
        WorkoutOrigin.imported,
        confirmed: true,
      );
      final other = workout(
        imported.end,
        20,
        WorkoutOrigin.imported,
        confirmed: true,
      );
      await db.replaceWorkoutsForDay(day, [guess]);

      expect(
        await db.importHealthWorkouts([
          (key: 'watch:A', workout: imported),
          (key: 'another-app:A', workout: imported),
          (key: 'watch:B', workout: other),
        ]),
        2,
      );
      expect(
        await db.importHealthWorkouts([(key: 'watch:A', workout: imported)]),
        0,
      );
      await db.replaceWorkoutsForDay(day, [guess]);
      expect((await db.workoutsForDay(day)).map((item) => item.origin), [
        WorkoutOrigin.imported,
        WorkoutOrigin.imported,
      ]);
    },
  );

  test(
    'A recorded workout is kept, even when an import has an earlier start',
    () async {
      final imported = workout(
        start,
        35,
        WorkoutOrigin.imported,
        confirmed: true,
      );
      final recorded = workout(
        start.add(const Duration(minutes: 3)),
        30,
        WorkoutOrigin.recorded,
      );
      await db.saveRecordedWorkout(recorded);
      expect(
        await db.importHealthWorkouts([(key: 'watch:A', workout: imported)]),
        0,
      );
      expect(
        (await db.workoutsForDay(day)).single.origin,
        WorkoutOrigin.recorded,
      );
    },
  );

  test(
    'An import suppresses ring detections across midnight and preserves dismissal',
    () async {
      final nearMidnight = DateTime(2026, 2, 13, 23, 50);
      final nextDay = DateTime(2026, 2, 14);
      final imported = workout(
        nearMidnight,
        40,
        WorkoutOrigin.imported,
        confirmed: true,
      );
      final guess = workout(nextDay, 20, WorkoutOrigin.steps);
      final input = [(key: 'watch:A', workout: imported)];
      await db.importHealthWorkouts(input);
      expect(await db.excludeCrossMidnightImports(nextDay, [guess]), isEmpty);
      await db.replaceWorkoutsForDay(nextDay, [guess]);
      expect(await db.workoutsForDay(nextDay), isEmpty);
      await db.dismissWorkout(nearMidnight);
      expect(await db.importHealthWorkouts(input), 0);
      expect(await db.workoutsForDay(day), isEmpty);
    },
  );

  test(
    'Apple Health imports external workouts and filters RingBuddy mirrors',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final health = _WorkoutHealth([
        _point('our-workout', 'com.anotherbyte.ringCompanion', yesterday),
        _point(
          'watch-workout',
          'com.example.watch',
          yesterday.add(const Duration(hours: 1)),
        ),
      ]);
      final service = HealthSyncService(db, health: health);
      expect(await service.importWorkouts(), 1);
      expect(await service.importWorkouts(), 0);
      final rows = await db.workoutsBetween(
        yesterday.subtract(const Duration(hours: 1)),
        yesterday.add(const Duration(hours: 2)),
      );
      expect(rows.single.kind, WorkoutKind.run);
      expect(rows.single.origin, WorkoutOrigin.imported);
      expect(rows.single.confirmed, isTrue);
    },
  );

  test(
    'Health Connect exercises enter the same deduplicated workout history',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      const channel = MethodChannel(
        'com.anotherbyte.ring_companion/workout_import',
      );
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'read');
        return [
          {
            'uuid': 'exercise-A',
            'source': 'com.example.fit',
            'start': yesterday.millisecondsSinceEpoch,
            'end': yesterday
                .add(const Duration(minutes: 45))
                .millisecondsSinceEpoch,
            'kind': 'cycle',
          },
        ];
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final service = HealthSyncService(db, health: _WorkoutHealth([]));
      expect(await service.importWorkouts(), 1);
      expect(await service.importWorkouts(), 0);
      final rows = await db.workoutsBetween(
        yesterday.subtract(const Duration(hours: 1)),
        yesterday.add(const Duration(hours: 2)),
      );
      expect(rows.single.origin, WorkoutOrigin.imported);
      expect(rows.single.kind, WorkoutKind.cycle);
    },
  );
}

HealthDataPoint _point(String id, String source, DateTime start) =>
    HealthDataPoint(
      uuid: id,
      value: WorkoutHealthValue(
        workoutActivityType: HealthWorkoutActivityType.RUNNING,
      ),
      type: HealthDataType.WORKOUT,
      unit: HealthDataUnit.UNKNOWN_UNIT,
      dateFrom: start,
      dateTo: start.add(const Duration(minutes: 30)),
      sourcePlatform: HealthPlatformType.appleHealth,
      sourceDeviceId: '',
      sourceId: source,
      sourceName: source,
    );

class _WorkoutHealth extends Fake implements Health {
  _WorkoutHealth(this.points);
  final List<HealthDataPoint> points;

  @override
  Future<void> configure() async {}

  @override
  Future<bool?> hasPermissions(
    List<HealthDataType> types, {
    List<HealthDataAccess>? permissions,
  }) async {
    expect(types, [HealthDataType.WORKOUT]);
    expect(permissions, [HealthDataAccess.READ]);
    return true;
  }

  @override
  Future<List<HealthDataPoint>> getHealthDataFromTypes({
    required List<HealthDataType> types,
    Map<HealthDataType, HealthDataUnit>? preferredUnits,
    required DateTime startTime,
    required DateTime endTime,
    List<RecordingMethod> recordingMethodsToFilter = const [],
  }) async {
    expect(types, [HealthDataType.WORKOUT]);
    return points;
  }
}
