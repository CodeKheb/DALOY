import 'package:daloy/core/domain/station_mapper.dart';
import 'package:daloy/core/models/data_freshness.dart';
import 'package:daloy/core/models/road_condition.dart';
import 'package:daloy/data/dtos/historical_readings_dtos.dart';
import 'package:daloy/data/dtos/latest_reading_dto.dart';
import 'package:daloy/data/dtos/monitoring_point_dto.dart';
import 'package:daloy/data/dtos/threshold_dto.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime.utc(2026, 1, 1, 12);

const point = MonitoringPointDto(
  pointId: 'POINT-001',
  name: 'Monitoring Point 1',
  roadName: 'TBD',
  latitude: 0,
  longitude: 0,
  isActive: false,
);

ThresholdDto thresholds({bool validated = false}) => ThresholdDto(
      version: 1,
      unit: 'cm',
      safeMaxExclusiveCm: 5,
      cautionMaxExclusiveCm: 10,
      warningMaxExclusiveCm: 15,
      isOfficiallyValidated: validated,
    );

LatestReadingDto reading({
  required double level,
  required int measuredAt,
}) =>
    LatestReadingDto(
      pointId: 'POINT-001',
      nodeId: 'NODE-001',
      waterLevelCm: level,
      measuredAt: measuredAt,
      receivedAt: measuredAt + 100,
    );

void main() {
  test('no reading and no thresholds are fully unavailable', () {
    final station = mapStationToDomain(
      point: point,
      latestReading: null,
      thresholds: null,
      freshnessWindowMinutes: 10,
      now: now,
    );

    expect(station.roadCondition, isNull);
    expect(station.displayedCondition, isNull);
    expect(station.freshness, DataFreshness.unavailable);
    expect(station.currentWaterLevelCm, isNull);
    expect(station.formattedWaterLevel, '-- cm');
    expect(station.lastUpdated, isNull);
    expect(station.thresholdsOfficiallyValidated, isNull);
    expect(station.hasSurveyedLocation, isFalse);
    expect(station.municipality, isEmpty);
  });

  test('fresh reading with thresholds classifies and keeps unvalidated flag', () {
    final station = mapStationToDomain(
      point: point,
      latestReading: reading(
        level: 5.8,
        measuredAt: now
            .subtract(const Duration(minutes: 1))
            .millisecondsSinceEpoch,
      ),
      thresholds: thresholds(),
      freshnessWindowMinutes: 10,
      now: now,
    );

    expect(station.freshness, DataFreshness.current);
    expect(station.roadCondition, RoadCondition.caution);
    expect(station.displayedCondition, RoadCondition.caution);
    expect(station.currentWaterLevelCm, 5.8);
    expect(station.formattedWaterLevel, '5.8 cm');
    expect(station.thresholdsOfficiallyValidated, isFalse);
  });

  test('unset window makes freshness unavailable and hides passability', () {
    final station = mapStationToDomain(
      point: point,
      latestReading: reading(
        level: 5.8,
        measuredAt: now.millisecondsSinceEpoch,
      ),
      thresholds: thresholds(),
      freshnessWindowMinutes: null,
      now: now,
    );

    expect(station.freshness, DataFreshness.unavailable);
    // The level is still a real stored measurement...
    expect(station.currentWaterLevelCm, 5.8);
    // ...but no passability status may be presented as current.
    expect(station.displayedCondition, isNull);
  });

  test('stale reading keeps status but is marked stale', () {
    final station = mapStationToDomain(
      point: point,
      latestReading: reading(
        level: 11,
        measuredAt: now
            .subtract(const Duration(minutes: 30))
            .millisecondsSinceEpoch,
      ),
      thresholds: thresholds(),
      freshnessWindowMinutes: 10,
      now: now,
    );

    expect(station.freshness, DataFreshness.stale);
    expect(station.displayedCondition, RoadCondition.notPassable);
  });

  test('confirmed road name and surveyed coordinates are mapped', () {
    final station = mapStationToDomain(
      point: const MonitoringPointDto(
        pointId: 'POINT-002',
        name: 'Road B',
        roadName: 'Main Street',
        latitude: 14.6,
        longitude: 120.9,
        isActive: true,
      ),
      latestReading: null,
      thresholds: null,
      freshnessWindowMinutes: 10,
      now: now,
    );

    expect(station.municipality, 'Main Street');
    expect(station.hasSurveyedLocation, isTrue);
  });

  test('history conversion keeps measuredAt and does not invent a stage', () {
    final reading = mapHistoricalReadingToDomain(
      const HistoricalReadingDto(
        readingId: 'r1',
        pointId: 'POINT-001',
        nodeId: 'NODE-001',
        waterLevelCm: 9,
        measuredAt: 1700000000000,
        receivedAt: 1700000000100,
      ),
    );

    expect(
      reading.timestamp,
      DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
    expect(reading.waterLevelCm, 9);
    expect(reading.stageLabel, isEmpty);
  });
}
