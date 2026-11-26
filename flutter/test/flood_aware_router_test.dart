import 'package:daloy/core/domain/flood_aware_router.dart';
import 'package:daloy/core/domain/road_graph.dart';
import 'package:daloy/core/models/data_freshness.dart';
import 'package:daloy/core/models/monitoring_station.dart';
import 'package:daloy/core/models/road_condition.dart';
import 'package:daloy/core/models/route_result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

MonitoringStation _station({
  required String id,
  required double lat,
  required double lng,
  required RoadCondition? condition,
  required DataFreshness freshness,
}) {
  return MonitoringStation(
    id: id,
    name: 'Station $id',
    municipality: 'Balanga City',
    latitude: lat,
    longitude: lng,
    roadCondition: condition,
    freshness: freshness,
    currentWaterLevelCm: condition == null ? null : 12.0,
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
  // Simple diamond loop:
  //   South (14.6880, 120.5470) -- Direct (~222m) -- North (14.6900, 120.5470)
  //   South -> East (14.6890, 120.5485) -> North (~360m detour)
  const south = LatLng(14.6880, 120.5470);
  const midDirect = LatLng(14.6890, 120.5470);
  const north = LatLng(14.6900, 120.5470);
  const midDetour = LatLng(14.6890, 120.5485);

  late RoadGraph loopGraph;
  late FloodAwareRouter router;
  late SnappedRoadPoint startSnap;
  late SnappedRoadPoint destSnap;

  setUp(() {
    loopGraph = RoadGraph.fromPolylines(const [
      RoadPolylineInput(
        name: 'Direct Road',
        points: [south, midDirect, north],
      ),
      RoadPolylineInput(
        name: 'Detour Road',
        points: [south, midDetour, north],
      ),
    ]);
    router = FloodAwareRouter(
      graph: loopGraph,
      sensorInfluenceRadiusMeters: 40.0,
    );
    startSnap = loopGraph.snapToRoad(south)!;
    destSnap = loopGraph.snapToRoad(north)!;
  });

  group('FloodAwareRouter', () {
    test('picks shortest direct path when no hazards exist', () {
      final result = router.findRoute(
        start: startSnap,
        destination: destSnap,
        stations: const [],
      );

      expect(result, isNotNull);
      expect(result!.isBlocked, isFalse);
      expect(result.reroutedAroundFlood, isFalse);
      expect(result.advisoryStatus, RouteAdvisoryStatus.unmonitored);
      expect(result.totalDistanceMeters, lessThan(260.0));
    });

    test('reroutes around a Not Passable segment when an alternate exists', () {
      final flooded = _station(
        id: 'POINT-001',
        lat: midDirect.latitude,
        lng: midDirect.longitude,
        condition: RoadCondition.notPassable,
        freshness: DataFreshness.current,
      );

      final result = router.findRoute(
        start: startSnap,
        destination: destSnap,
        stations: [flooded],
      );

      expect(result, isNotNull);
      expect(result!.isBlocked, isFalse);
      expect(result.reroutedAroundFlood, isTrue);
      expect(result.avoidedStations.map((s) => s.id), contains('POINT-001'));
      expect(result.totalDistanceMeters, greaterThan(300.0));
    });

    test('falls back to shortest path flagged as impassable when all paths are blocked', () {
      final blockedDirect = _station(
        id: 'POINT-001',
        lat: midDirect.latitude,
        lng: midDirect.longitude,
        condition: RoadCondition.notPassable,
        freshness: DataFreshness.current,
      );
      final blockedDetour = _station(
        id: 'POINT-002',
        lat: midDetour.latitude,
        lng: midDetour.longitude,
        condition: RoadCondition.notPassable,
        freshness: DataFreshness.current,
      );

      final result = router.findRoute(
        start: startSnap,
        destination: destSnap,
        stations: [blockedDirect, blockedDetour],
      );

      expect(result, isNotNull);
      expect(result!.isBlocked, isTrue);
      expect(result.advisoryStatus, RouteAdvisoryStatus.impassable);
    });

    test('prefers safer detour over Caution segment when detour is reasonable', () {
      final cautionDirect = _station(
        id: 'POINT-001',
        lat: midDirect.latitude,
        lng: midDirect.longitude,
        condition: RoadCondition.caution,
        freshness: DataFreshness.current,
      );

      final result = router.findRoute(
        start: startSnap,
        destination: destSnap,
        stations: [cautionDirect],
      );

      expect(result, isNotNull);
      expect(result!.reroutedAroundFlood, isTrue);
      expect(result.totalDistanceMeters, greaterThan(300.0));
    });

    test('flags Stale and Unavailable segments as unverified (never Safe)', () {
      // Single-corridor graph so route must cross the stale station.
      final singleRoad = RoadGraph.fromPolylines(const [
        RoadPolylineInput(
          name: 'Single Road',
          points: [south, midDirect, north],
        ),
      ]);
      final singleRouter = FloodAwareRouter(
        graph: singleRoad,
        sensorInfluenceRadiusMeters: 40.0,
      );
      final staleStation = _station(
        id: 'POINT-003',
        lat: midDirect.latitude,
        lng: midDirect.longitude,
        condition: RoadCondition.safe,
        freshness: DataFreshness.stale,
      );

      final result = singleRouter.findRoute(
        start: singleRoad.snapToRoad(south)!,
        destination: singleRoad.snapToRoad(north)!,
        stations: [staleStation],
      );

      expect(result, isNotNull);
      expect(result!.hasUnverifiedSegments, isTrue);
      expect(result.advisoryStatus, RouteAdvisoryStatus.unverified);
    });

    test('ignores placeholder (0, 0) stations', () {
      final placeholder = _station(
        id: 'POINT-001',
        lat: 0.0,
        lng: 0.0,
        condition: RoadCondition.notPassable,
        freshness: DataFreshness.current,
      );

      final result = router.findRoute(
        start: startSnap,
        destination: destSnap,
        stations: [placeholder],
      );

      expect(result, isNotNull);
      expect(result!.isBlocked, isFalse);
      expect(result.reroutedAroundFlood, isFalse);
      expect(result.crossedStations, isEmpty);
    });

    test('never uses private roads as a primary route or primary flood detour', () {
      const privateMid = LatLng(14.6890, 120.5473);
      final mixedGraph = RoadGraph.fromPolylines(const [
        RoadPolylineInput(
          name: 'Public Direct',
          points: [south, midDirect, north],
        ),
        RoadPolylineInput(
          name: 'Private Park Shortcut',
          points: [south, privateMid, north],
          isPrivate: true,
        ),
        RoadPolylineInput(
          name: 'Public Detour',
          points: [south, midDetour, north],
        ),
      ]);
      final mixedRouter = FloodAwareRouter(
        graph: mixedGraph,
        sensorInfluenceRadiusMeters: 40.0,
      );
      final flooded = _station(
        id: 'POINT-001',
        lat: midDirect.latitude,
        lng: midDirect.longitude,
        condition: RoadCondition.notPassable,
        freshness: DataFreshness.current,
      );

      final result = mixedRouter.findRoute(
        start: mixedGraph.snapToRoad(south)!,
        destination: mixedGraph.snapToRoad(north)!,
        stations: [flooded],
      );

      expect(result, isNotNull);
      expect(result!.isBlocked, isFalse);
      expect(result.reroutedAroundFlood, isTrue);
      // Must take the longer public detour, NOT the shorter private shortcut.
      expect(result.totalDistanceMeters, greaterThan(300.0));
      expect(result.secondaryPrivateRoute, isNull);
    });

    test('provides muted secondaryPrivateRoute only when all public paths are blocked', () {
      const privateMid = LatLng(14.6890, 120.5478);
      final blockedPublicGraph = RoadGraph.fromPolylines(const [
        RoadPolylineInput(
          name: 'Only Public Road',
          points: [south, midDirect, north],
        ),
        RoadPolylineInput(
          name: 'Memorial Park Driveway',
          points: [south, privateMid, north],
          isPrivate: true,
        ),
      ]);
      final blockedRouter = FloodAwareRouter(
        graph: blockedPublicGraph,
        sensorInfluenceRadiusMeters: 40.0,
      );
      final flooded = _station(
        id: 'POINT-001',
        lat: midDirect.latitude,
        lng: midDirect.longitude,
        condition: RoadCondition.notPassable,
        freshness: DataFreshness.current,
      );

      final result = blockedRouter.findRoute(
        start: blockedPublicGraph.snapToRoad(south)!,
        destination: blockedPublicGraph.snapToRoad(north)!,
        stations: [flooded],
      );

      expect(result, isNotNull);
      expect(result!.isBlocked, isTrue);
      expect(result.advisoryStatus, RouteAdvisoryStatus.impassable);
      expect(result.secondaryPrivateRoute, isNotNull);
      expect(result.secondaryPrivateRoute!.polylinePoints.length, greaterThanOrEqualTo(3));
    });
  });
}
