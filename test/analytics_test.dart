import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/domain/models/battery_report.dart';
import 'package:ring_companion/domain/models/daily_metrics.dart';
import 'package:ring_companion/domain/models/scores.dart';
import 'package:ring_companion/domain/models/user_profile.dart';
import 'package:ring_companion/domain/services/correlation_engine.dart';
import 'package:ring_companion/domain/services/score_engine.dart';
import 'package:ring_companion/data/local/app_database.dart';

void main() {
  final now = DateTime(2026, 10, 13, 10);
  test('Low first reading still alerts, even without a previous plateau', () {
    final report = BatteryReport.from(
      level: 3,
      readAt: now,
      charging: false,
      history: [],
    );
    expect(report.needsAttention, isTrue);
    expect(report.isStale(now: now), isFalse);
    expect(report.isStale(now: now.add(const Duration(minutes: 16))), isTrue);
  });
  test('Unknown battery is not empty battery', () {
    const report = BatteryReport();
    expect(report.level, isNull);
    expect(report.needsAttention, isFalse);
    expect(report.runFraction(), isNull);
  });
  test('Charging suppresses low battery; charge start does not drift', () {
    final before = now.subtract(const Duration(hours: 1));
    final report = BatteryReport.from(
      level: 10,
      readAt: now,
      charging: true,
      history: [BatteryReadingRow(timestamp: before, level: 5, charging: true)],
    );
    expect(report.needsAttention, isFalse);
    expect(report.lastChargeAt, before);
  });
  test('No recorded movement is missing, not zero in averages', () {
    final day = DailyMetrics(date: now);
    expect(day.metric(BaselineMetric.steps), isNull);
    expect(day.metric(BaselineMetric.calories), isNull);
    expect(day.hasAnyData, isFalse);
  });
  test('Lagged correlation matches calendar dates, not adjacent records', () {
    final history = [
      DailyMetrics(
        date: DateTime(2026, 10, 1),
        averageHrv: 40,
        restingHeartRate: 60,
      ),
      DailyMetrics(
        date: DateTime(2026, 10, 3),
        averageHrv: 50,
        restingHeartRate: 55,
      ),
      DailyMetrics(
        date: DateTime(2026, 10, 4),
        averageHrv: 60,
        restingHeartRate: 50,
      ),
    ];
    final pair = const CorrelationEngine().correlate(
      history,
      BaselineMetric.hrv,
      BaselineMetric.restingHeartRate,
      lagDays: 1,
    );
    expect(pair.sampleCount, 1);
    expect(pair.points.single, (x: 50.0, y: 50.0));
    expect(pair.isMeaningful, isFalse);
  });
  test('Repeated days and nonfinite metrics do not inflate sample count', () {
    final day = DailyMetrics(date: now, averageHrv: 40, restingHeartRate: 60);
    final pair = const CorrelationEngine().correlate(
      [
        day,
        day,
        DailyMetrics(
          date: DateTime(2026, 10, 12),
          averageHrv: double.nan,
          restingHeartRate: 60,
        ),
      ],
      BaselineMetric.hrv,
      BaselineMetric.restingHeartRate,
    );
    expect(pair.sampleCount, 1);
  });
  test('Constant metrics cannot invent a relationship', () {
    final history = List.generate(
      20,
      (i) => DailyMetrics(
        date: DateTime(2026, 10, i + 1),
        averageHrv: 42,
        restingHeartRate: 55,
      ),
    );
    final pair = const CorrelationEngine().correlate(
      history,
      BaselineMetric.hrv,
      BaselineMetric.restingHeartRate,
    );
    expect(pair.coefficient, 0);
    expect(pair.isMeaningful, isFalse);
  });
  test('Journal comparison needs sufficient days in both groups', () {
    final result = const CorrelationEngine().tagImpact(
      history: List.generate(
        11,
        (i) => DailyMetrics(
          date: DateTime(2026, 10, i + 1),
          averageHrv: 40 + i.toDouble(),
        ),
      ),
      metric: BaselineMetric.hrv,
      tag: 'caffeine',
      taggedDays: {for (var i = 1; i <= 10; i++) DateTime(2026, 10, i)},
    );
    expect(result?.isMeaningful, isFalse);
    expect(result?.untaggedDays, 1);
  });
  test('Old history cannot create a readiness score for an empty day', () {
    final day = DailyMetrics(date: now);
    final emptySleep = DailyScore.unavailable(
      kind: ScoreKind.sleep,
      date: now,
      availability: ScoreAvailability.noData,
    );
    final result = const ScoreEngine().readinessScore(
      today: day,
      yesterday: null,
      recent: [],
      baselines: {},
      profile: const UserProfile(),
      sleep: emptySleep,
      nightsRecorded: 30,
    );
    expect(result.isReady, isFalse);
    expect(result.availability, ScoreAvailability.noData);
  });
  test('Empty activity remains unscored', () {
    expect(
      const ScoreEngine()
          .activityScore(
            today: DailyMetrics(date: now),
            recent: [],
            profile: const UserProfile(),
          )
          .isReady,
      isFalse,
    );
  });
  test('Local day boundary uses next calendar midnight', () {
    final day = DateTime(2026, 11, 1, 15);
    expect(endOfDay(day), DateTime(2026, 11, 2));
  });
}
