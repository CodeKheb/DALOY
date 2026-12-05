import 'package:daloy/config/app_theme.dart';
import 'package:daloy/core/domain/station_mapper.dart';
import 'package:daloy/core/models/data_freshness.dart';
import 'package:daloy/core/models/monitoring_station.dart';
import 'package:daloy/core/models/road_condition.dart';
import 'package:daloy/data/dtos/historical_readings_dtos.dart';
import 'package:daloy/data/dtos/latest_reading_dto.dart';
import 'package:daloy/data/dtos/monitoring_point_dto.dart';
import 'package:daloy/data/dtos/threshold_dto.dart';
import 'package:daloy/data/repositories/station_repository.dart';
import 'package:daloy/features/history/screens/history_screen.dart';
import 'package:daloy/features/home/screens/home_screen.dart';
import 'package:daloy/features/search/screens/search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      freshnessWindowSeconds: 10,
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
            .subtract(const Duration(seconds: 5))
            .millisecondsSinceEpoch,
      ),
      thresholds: thresholds(),
      freshnessWindowSeconds: 10,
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
      freshnessWindowSeconds: null,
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
            .subtract(const Duration(seconds: 15))
            .millisecondsSinceEpoch,
      ),
      thresholds: thresholds(),
      freshnessWindowSeconds: 10,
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
      freshnessWindowSeconds: 10,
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

  group('Station natural ordering (1, 2, 3)', () {
    MonitoringStation buildStation(String id, String name) => MonitoringStation(
          id: id,
          name: name,
          municipality: '',
          latitude: 0,
          longitude: 0,
          roadCondition: RoadCondition.safe,
          freshness: DataFreshness.stale,
          currentWaterLevelCm: 1.0,
          cautionThresholdCm: 5.0,
          dangerThresholdCm: 10.0,
          thresholdsOfficiallyValidated: false,
          waterStage: 'Safe',
          trend: 'Unknown',
          rateOfRiseCmPerHour: 0,
          lastUpdated: now.subtract(const Duration(hours: 3)),
        );

    test('sortMonitoringStations orders 2, 1, 3 into 1, 2, 3 and handles 10',
        () {
      final unsorted = [
        buildStation('POINT-002', 'Monitoring Point 2'),
        buildStation('POINT-010', 'Monitoring Point 10'),
        buildStation('POINT-001', 'Monitoring Point 1'),
        buildStation('POINT-003', 'Monitoring Point 3'),
      ];

      final sorted = sortMonitoringStations(unsorted);
      expect(
        sorted.map((s) => s.id).toList(),
        ['POINT-001', 'POINT-002', 'POINT-003', 'POINT-010'],
      );
    });

    testWidgets(
      'HomeScreen, HistoryScreen, and SearchScreen render points in 1, 2, 3 order',
      (tester) async {
        final unsorted = [
          buildStation('POINT-002', 'Monitoring Point 2'),
          buildStation('POINT-001', 'Monitoring Point 1'),
          buildStation('POINT-003', 'Monitoring Point 3'),
        ];

        Future<void> verifyOrder(Widget screen) async {
          tester.view.physicalSize = const Size(420, 1400);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                stationsProvider.overrideWith((ref) => Stream.value(unsorted)),
                connectivityProvider.overrideWith((ref) => Stream.value(true)),
              ],
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: screen,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final y1 = tester.getTopLeft(find.text('Monitoring Point 1')).dy;
          final y2 = tester.getTopLeft(find.text('Monitoring Point 2')).dy;
          final y3 = tester.getTopLeft(find.text('Monitoring Point 3')).dy;
          expect(y1, lessThan(y2));
          expect(y2, lessThan(y3));
        }

        await verifyOrder(const HomeScreen());
        await verifyOrder(const HistoryScreen());
        await verifyOrder(const SearchScreen());
      },
    );
  });
}
