import 'dart:async';

import 'package:daloy/core/domain/road_graph.dart';
import 'package:daloy/core/location/location_service.dart';
import 'package:daloy/core/models/data_freshness.dart';
import 'package:daloy/core/models/monitoring_station.dart';
import 'package:daloy/core/models/road_condition.dart';
import 'package:daloy/core/models/route_result.dart';
import 'package:daloy/data/repositories/station_repository.dart';
import 'package:daloy/features/map/providers/route_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

class _FakeLocationService implements LocationService {
  LocationPermissionResult permissionResult;
  LatLng? initialFix;
  final StreamController<LatLng> streamController =
      StreamController<LatLng>.broadcast();

  _FakeLocationService({
    this.permissionResult = const LocationPermissionResult(
      status: LocationPermissionStatus.granted,
    ),
    this.initialFix,
  });

  @override
  Future<LocationPermissionResult> ensurePermission() async => permissionResult;

  @override
  Future<LatLng?> getCurrentPosition() async => initialFix;

  @override
  Stream<LatLng> watchPosition({int distanceFilterMeters = 5}) =>
      streamController.stream;
}

MonitoringStation _station({
  required String id,
  required LatLng point,
  required RoadCondition condition,
}) {
  return MonitoringStation(
    id: id,
    name: 'Station $id',
    municipality: 'Balanga City',
    latitude: point.latitude,
    longitude: point.longitude,
    roadCondition: condition,
    freshness: DataFreshness.current,
    currentWaterLevelCm: condition == RoadCondition.notPassable ? 25.0 : 2.0,
    cautionThresholdCm: 5.0,
    dangerThresholdCm: 10.0,
    thresholdsOfficiallyValidated: false,
    waterStage: 'Test',
    trend: 'Stable',
    rateOfRiseCmPerHour: 0.0,
    lastUpdated: DateTime(2026, 11, 26, 12, 0),
  );
}

void main() {
  const south = LatLng(14.6880, 120.5470);
  const midDirect = LatLng(14.6890, 120.5470);
  const north = LatLng(14.6900, 120.5470);
  const midDetour = LatLng(14.6890, 120.5485);

  late RoadGraph graph;

  setUp(() {
    graph = RoadGraph.fromPolylines(const [
      RoadPolylineInput(
        name: 'Direct Road',
        points: [south, midDirect, north],
      ),
      RoadPolylineInput(
        name: 'Detour Road',
        points: [south, midDetour, north],
      ),
    ]);
  });

  group('RouteController', () {
    test('direct tap sets destination first, then start, and computes route', () {
      final container = ProviderContainer(
        overrides: [
          stationsProvider.overrideWith((ref) => Stream.value(const [])),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(routeControllerProvider.notifier);
      controller.setRoadGraph(graph);

      controller.handleMapTap(north);
      var state = container.read(routeControllerProvider);
      expect(state.destinationPoint, isNotNull);
      expect(state.startPoint, isNull);
      expect(state.nextTapSlot, RouteSelectionSlot.start);

      controller.handleMapTap(south);
      state = container.read(routeControllerProvider);
      expect(state.startPoint, isNotNull);
      expect(state.activeRoute, isNotNull);
      expect(state.activeRoute!.isBlocked, isFalse);
    });

    test('recalculates route automatically when station telemetry changes', () {
      final container = ProviderContainer(
        overrides: [
          stationsProvider.overrideWith((ref) => Stream.value(const [])),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(routeControllerProvider.notifier);
      controller.setRoadGraph(graph);
      controller.handleMapTap(north);
      controller.handleMapTap(south);

      expect(
        container.read(routeControllerProvider).activeRoute!.reroutedAroundFlood,
        isFalse,
      );

      controller.updateStations([
        _station(
          id: 'POINT-001',
          point: midDirect,
          condition: RoadCondition.notPassable,
        ),
      ]);

      final updated = container.read(routeControllerProvider).activeRoute!;
      expect(updated.reroutedAroundFlood, isTrue);
      expect(updated.isBlocked, isFalse);
    });

    test('Use My GPS handles outside-Sibacan fix without crashing or wiping manual start', () async {
      final fakeGps = _FakeLocationService(
        initialFix: const LatLng(14.6000, 120.5000), // far outside Sibacan
      );
      addTearDown(fakeGps.streamController.close);

      final container = ProviderContainer(
        overrides: [
          stationsProvider.overrideWith((ref) => Stream.value(const [])),
          locationServiceProvider.overrideWithValue(fakeGps),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(routeControllerProvider.notifier);
      controller.setRoadGraph(graph);
      controller.handleMapTap(north);
      controller.handleMapTap(south);

      await controller.enableGpsStart();
      final state = container.read(routeControllerProvider);
      expect(state.startPoint, isNotNull);
      expect(state.feedbackMessage, contains('outside Sibacan'));
    });

    test('Use My GPS streams live fixes inside Sibacan and updates route', () async {
      final fakeGps = _FakeLocationService(initialFix: south);
      addTearDown(fakeGps.streamController.close);

      final container = ProviderContainer(
        overrides: [
          stationsProvider.overrideWith((ref) => Stream.value(const [])),
          locationServiceProvider.overrideWithValue(fakeGps),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(routeControllerProvider.notifier);
      controller.setRoadGraph(graph);
      controller.handleMapTap(north);

      await controller.enableGpsStart();
      final state = container.read(routeControllerProvider);
      expect(state.isGpsActive, isTrue);
      expect(state.startSource, RouteEndpointSource.gps);
      expect(state.activeRoute, isNotNull);

      controller.clearRoute();
      expect(container.read(routeControllerProvider).isGpsActive, isFalse);
      expect(container.read(routeControllerProvider).activeRoute, isNull);
    });

    test('Use My GPS surfaces structured message when permission is denied', () async {
      final fakeGps = _FakeLocationService(
        permissionResult: const LocationPermissionResult(
          status: LocationPermissionStatus.denied,
          message: 'Location permission denied.',
        ),
      );
      addTearDown(fakeGps.streamController.close);

      final container = ProviderContainer(
        overrides: [
          stationsProvider.overrideWith((ref) => Stream.value(const [])),
          locationServiceProvider.overrideWithValue(fakeGps),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(routeControllerProvider.notifier);
      controller.setRoadGraph(graph);
      await controller.enableGpsStart();

      final state = container.read(routeControllerProvider);
      expect(state.isGpsActive, isFalse);
      expect(state.feedbackMessage, contains('denied'));
    });

    test('allows selecting an off-road destination inside Sibacan with a dashed connector', () {
      const boundary = [
        LatLng(14.6870, 120.5440),
        LatLng(14.6870, 120.5500),
        LatLng(14.6920, 120.5500),
        LatLng(14.6920, 120.5440),
      ];
      // ~220 m west of Direct Road, well inside the boundary polygon.
      const offRoadDest = LatLng(14.6895, 120.5450);

      final container = ProviderContainer(
        overrides: [
          stationsProvider.overrideWith((ref) => Stream.value(const [])),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(routeControllerProvider.notifier);
      controller.setRoadGraph(graph);
      controller.setSibacanBoundary(boundary);

      controller.handleMapTap(offRoadDest);
      controller.handleMapTap(south);

      final state = container.read(routeControllerProvider);
      expect(state.destinationPoint, isNotNull);
      expect(state.destinationPoint!.isOffRoad, isTrue);
      expect(state.destinationPoint!.pinPoint, offRoadDest);
      expect(state.activeRoute, isNotNull);
      expect(state.activeRoute!.hasOffRoadSegment, isTrue);
      expect(state.activeRoute!.destinationOffRoadConnector.length, 2);
      expect(state.activeRoute!.destinationOffRoadConnector.last, offRoadDest);
      expect(state.activeRoute!.offRoadDistanceMeters, greaterThan(150.0));
    });
  });
}
