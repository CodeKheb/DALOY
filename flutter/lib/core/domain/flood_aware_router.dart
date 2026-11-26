import 'package:latlong2/latlong.dart';

import '../models/monitoring_station.dart';
import '../models/road_condition.dart';
import '../models/route_result.dart';
import 'road_graph.dart';

enum _EdgeHazard {
  none,
  safe,
  unverified,
  caution,
  notPassable,
}

class _EdgeAnnotation {
  final _EdgeHazard hazard;
  final List<MonitoringStation> stations;

  const _EdgeAnnotation({
    required this.hazard,
    required this.stations,
  });
}

class _DijkstraPath {
  final List<LatLng> points;
  final Set<int> usedEdgeIds;
  final double distanceMeters;

  const _DijkstraPath({
    required this.points,
    required this.usedEdgeIds,
    required this.distanceMeters,
  });
}

class _VirtualEdge {
  final int targetNodeId;
  final double lengthMeters;
  final int? baseEdgeId;
  final LatLng targetPoint;

  const _VirtualEdge({
    required this.targetNodeId,
    required this.lengthMeters,
    required this.baseEdgeId,
    required this.targetPoint,
  });
}

/// Offline flood-aware shortest-path router operating on [RoadGraph].
///
/// Routing policy (MAP-002):
/// - `Not Passable` (current): blocked in primary pass; if all paths are blocked,
///   falls back to the shortest path flagged with `isBlocked: true`.
/// - `Caution` (current): penalized by [cautionPenaltyMultiplier] so safer
///   corridors are preferred when a practical detour exists.
/// - `Stale` / `Unavailable`: never treated as Safe; mildly penalized and
///   explicitly flagged via `hasUnverifiedSegments: true`.
/// - Placeholder `(0, 0)` stations (`hasSurveyedLocation == false`) are ignored.
class FloodAwareRouter {
  final RoadGraph graph;
  final double sensorInfluenceRadiusMeters;
  final double cautionPenaltyMultiplier;
  final double unverifiedPenaltyMultiplier;

  static const int _startVirtualNodeId = -1;
  static const int _destVirtualNodeId = -2;

  const FloodAwareRouter({
    required this.graph,
    this.sensorInfluenceRadiusMeters = 85.0,
    this.cautionPenaltyMultiplier = 4.0,
    this.unverifiedPenaltyMultiplier = 1.5,
  });

  /// Computes a flood-aware route between two snapped points on [graph].
  ///
  /// Returns `null` if [graph] is empty or the endpoints are in disconnected
  /// components.
  RouteResult? findRoute({
    required SnappedRoadPoint start,
    required SnappedRoadPoint destination,
    required List<MonitoringStation> stations,
  }) {
    if (graph.isEmpty) return null;

    final annotations = _annotateEdges(stations);

    // 1. Raw shortest public path (no flood weights, never private) for detour comparison.
    final rawPath = _runDijkstra(
      start: start,
      destination: destination,
      annotations: const {},
      blockNotPassable: false,
      applyPenalties: false,
      allowPrivate: false,
    );
    if (rawPath == null) return null;

    // 2. Primary flood-aware public pass: block Not Passable, penalize Caution & unverified.
    //    Private/service roads are strictly excluded from primary routing.
    var chosenPath = _runDijkstra(
      start: start,
      destination: destination,
      annotations: annotations,
      blockNotPassable: true,
      applyPenalties: true,
      allowPrivate: false,
    );

    var isBlocked = false;
    SecondaryPrivateRoute? secondaryPrivateRoute;
    if (chosenPath == null) {
      // 3. Fallback: every public path crosses a Not Passable segment.
      chosenPath = _runDijkstra(
        start: start,
        destination: destination,
        annotations: annotations,
        blockNotPassable: false,
        applyPenalties: true,
        allowPrivate: false,
      );
      if (chosenPath == null) return null;
      isBlocked = true;

      // 4. Optional secondary fallback: check if an unblocked path exists via
      //    private/service roads (never promoted to primary).
      final privateBypass = _runDijkstra(
        start: start,
        destination: destination,
        annotations: annotations,
        blockNotPassable: true,
        applyPenalties: true,
        allowPrivate: true,
      );
      if (privateBypass != null &&
          privateBypass.usedEdgeIds.any((id) => graph.edges[id].isPrivate)) {
        secondaryPrivateRoute = SecondaryPrivateRoute(
          polylinePoints: privateBypass.points,
          totalDistanceMeters: privateBypass.distanceMeters,
        );
      }
    }

    final crossedById = <String, MonitoringStation>{};
    var crossesNotPassable = false;
    var crossesCaution = false;
    var crossesUnverified = false;
    var crossesMonitoredSafe = false;

    for (final edgeId in chosenPath.usedEdgeIds) {
      final ann = annotations[edgeId];
      if (ann == null) continue;
      for (final station in ann.stations) {
        crossedById[station.id] = station;
      }
      switch (ann.hazard) {
        case _EdgeHazard.notPassable:
          crossesNotPassable = true;
        case _EdgeHazard.caution:
          crossesCaution = true;
        case _EdgeHazard.unverified:
          crossesUnverified = true;
        case _EdgeHazard.safe:
          crossesMonitoredSafe = true;
        case _EdgeHazard.none:
          break;
      }
    }

    if (crossesNotPassable) {
      isBlocked = true;
    }

    // Identify flooded stations on the raw shortest path that were avoided.
    final avoidedById = <String, MonitoringStation>{};
    for (final edgeId in rawPath.usedEdgeIds) {
      final ann = annotations[edgeId];
      if (ann == null) continue;
      if (ann.hazard == _EdgeHazard.notPassable ||
          ann.hazard == _EdgeHazard.caution) {
        for (final station in ann.stations) {
          if (!crossedById.containsKey(station.id)) {
            avoidedById[station.id] = station;
          }
        }
      }
    }

    final reroutedAroundFlood = avoidedById.isNotEmpty;

    final RouteAdvisoryStatus advisoryStatus;
    if (isBlocked) {
      advisoryStatus = RouteAdvisoryStatus.impassable;
    } else if (crossesCaution) {
      advisoryStatus = RouteAdvisoryStatus.caution;
    } else if (crossesUnverified) {
      advisoryStatus = RouteAdvisoryStatus.unverified;
    } else if (crossesMonitoredSafe) {
      advisoryStatus = RouteAdvisoryStatus.monitoredSafe;
    } else {
      advisoryStatus = RouteAdvisoryStatus.unmonitored;
    }

    return RouteResult(
      polylinePoints: chosenPath.points,
      totalDistanceMeters: chosenPath.distanceMeters,
      start: start,
      destination: destination,
      advisoryStatus: advisoryStatus,
      reroutedAroundFlood: reroutedAroundFlood,
      isBlocked: isBlocked,
      hasUnverifiedSegments: crossesUnverified,
      crossedStations: crossedById.values.toList(growable: false),
      avoidedStations: avoidedById.values.toList(growable: false),
      secondaryPrivateRoute: secondaryPrivateRoute,
    );
  }

  Map<int, _EdgeAnnotation> _annotateEdges(List<MonitoringStation> stations) {
    final edgeHazard = <int, _EdgeHazard>{};
    final edgeStations = <int, List<MonitoringStation>>{};

    for (final station in stations) {
      if (!station.hasSurveyedLocation) continue;

      final hazard = _classifyStationHazard(station);
      final affectedEdges = graph.edgeIdsWithinRoadDistance(
        LatLng(station.latitude, station.longitude),
        radiusMeters: sensorInfluenceRadiusMeters,
      );

      for (final edgeId in affectedEdges) {
        final current = edgeHazard[edgeId] ?? _EdgeHazard.none;
        if (hazard.index > current.index) {
          edgeHazard[edgeId] = hazard;
        }
        (edgeStations[edgeId] ??= <MonitoringStation>[]).add(station);
      }
    }

    return {
      for (final entry in edgeHazard.entries)
        entry.key: _EdgeAnnotation(
          hazard: entry.value,
          stations: List.unmodifiable(edgeStations[entry.key] ?? const []),
        ),
    };
  }

  _EdgeHazard _classifyStationHazard(MonitoringStation station) {
    if (!station.freshness.isCurrent || station.displayedCondition == null) {
      return _EdgeHazard.unverified;
    }
    switch (station.displayedCondition!) {
      case RoadCondition.notPassable:
        return _EdgeHazard.notPassable;
      case RoadCondition.caution:
        return _EdgeHazard.caution;
      case RoadCondition.safe:
        return _EdgeHazard.safe;
    }
  }

  double? _edgeWeight(
    double lengthMeters,
    int? baseEdgeId,
    Map<int, _EdgeAnnotation> annotations, {
    required bool blockNotPassable,
    required bool applyPenalties,
  }) {
    if (!applyPenalties || baseEdgeId == null) return lengthMeters;

    final hazard = annotations[baseEdgeId]?.hazard ?? _EdgeHazard.none;
    switch (hazard) {
      case _EdgeHazard.notPassable:
        return blockNotPassable ? null : lengthMeters * 100.0;
      case _EdgeHazard.caution:
        return lengthMeters * cautionPenaltyMultiplier;
      case _EdgeHazard.unverified:
        return lengthMeters * unverifiedPenaltyMultiplier;
      case _EdgeHazard.safe:
      case _EdgeHazard.none:
        return lengthMeters;
    }
  }

  _DijkstraPath? _runDijkstra({
    required SnappedRoadPoint start,
    required SnappedRoadPoint destination,
    required Map<int, _EdgeAnnotation> annotations,
    required bool blockNotPassable,
    required bool applyPenalties,
    required bool allowPrivate,
  }) {
    final startEdge = graph.edges[start.edgeId];
    final destEdge = graph.edges[destination.edgeId];

    // Extra adjacency entries for virtual start (-1) and destination (-2) nodes.
    final extraAdj = <int, List<_VirtualEdge>>{
      _startVirtualNodeId: <_VirtualEdge>[],
      _destVirtualNodeId: <_VirtualEdge>[],
    };

    void addUndirectedVirtual(
      int a,
      LatLng aPt,
      int b,
      LatLng bPt,
      double len,
      int baseEdgeId,
    ) {
      // A zero-length snap directly on an intersection vertex does not traverse
      // the snapped edge, so an adjacent blocked edge must not block leaving
      // that intersection along another unblocked road.
      final int? traversedEdgeId = len <= 1e-4 ? null : baseEdgeId;
      (extraAdj[a] ??= <_VirtualEdge>[]).add(
        _VirtualEdge(
          targetNodeId: b,
          lengthMeters: len,
          baseEdgeId: traversedEdgeId,
          targetPoint: bPt,
        ),
      );
      (extraAdj[b] ??= <_VirtualEdge>[]).add(
        _VirtualEdge(
          targetNodeId: a,
          lengthMeters: len,
          baseEdgeId: traversedEdgeId,
          targetPoint: aPt,
        ),
      );
    }

    // Connect virtual start to both endpoints of startEdge.
    addUndirectedVirtual(
      _startVirtualNodeId,
      start.point,
      startEdge.fromNodeId,
      startEdge.from,
      startEdge.lengthMeters * start.fraction,
      startEdge.id,
    );
    addUndirectedVirtual(
      _startVirtualNodeId,
      start.point,
      startEdge.toNodeId,
      startEdge.to,
      startEdge.lengthMeters * (1.0 - start.fraction),
      startEdge.id,
    );

    // Connect virtual destination to both endpoints of destEdge.
    addUndirectedVirtual(
      _destVirtualNodeId,
      destination.point,
      destEdge.fromNodeId,
      destEdge.from,
      destEdge.lengthMeters * destination.fraction,
      destEdge.id,
    );
    addUndirectedVirtual(
      _destVirtualNodeId,
      destination.point,
      destEdge.toNodeId,
      destEdge.to,
      destEdge.lengthMeters * (1.0 - destination.fraction),
      destEdge.id,
    );

    // If start and destination lie on the exact same edge, allow direct traversal.
    if (start.edgeId == destination.edgeId) {
      final directLength =
          startEdge.lengthMeters * (start.fraction - destination.fraction).abs();
      addUndirectedVirtual(
        _startVirtualNodeId,
        start.point,
        _destVirtualNodeId,
        destination.point,
        directLength,
        startEdge.id,
      );
    }

    final dist = <int, double>{_startVirtualNodeId: 0.0};
    final realDist = <int, double>{_startVirtualNodeId: 0.0};
    final prevNode = <int, int>{};
    final prevEdgeId = <int, int?>{};
    final visited = <int>{};

    // Simple priority selection (graph has ~266 nodes, so O(V^2) takes <1 ms).
    while (true) {
      int? u;
      var bestCost = double.infinity;
      for (final entry in dist.entries) {
        if (!visited.contains(entry.key) && entry.value < bestCost) {
          bestCost = entry.value;
          u = entry.key;
        }
      }
      if (u == null) break;
      if (u == _destVirtualNodeId) break;
      visited.add(u);

      // Explore virtual edges from u.
      for (final vEdge in extraAdj[u] ?? const <_VirtualEdge>[]) {
        if (visited.contains(vEdge.targetNodeId)) continue;
        final w = _edgeWeight(
          vEdge.lengthMeters,
          vEdge.baseEdgeId,
          annotations,
          blockNotPassable: blockNotPassable,
          applyPenalties: applyPenalties,
        );
        if (w == null) continue;
        final alt = bestCost + w;
        if (alt < (dist[vEdge.targetNodeId] ?? double.infinity)) {
          dist[vEdge.targetNodeId] = alt;
          realDist[vEdge.targetNodeId] =
              (realDist[u] ?? 0.0) + vEdge.lengthMeters;
          prevNode[vEdge.targetNodeId] = u;
          prevEdgeId[vEdge.targetNodeId] = vEdge.baseEdgeId;
        }
      }

      // Explore base graph edges if u is a real node.
      if (u >= 0) {
        for (final edge in graph.adjacency[u] ?? const <RoadEdge>[]) {
          if (!allowPrivate && edge.isPrivate) continue;
          final v = edge.otherNode(u);
          if (visited.contains(v)) continue;
          final w = _edgeWeight(
            edge.lengthMeters,
            edge.id,
            annotations,
            blockNotPassable: blockNotPassable,
            applyPenalties: applyPenalties,
          );
          if (w == null) continue;
          final alt = bestCost + w;
          if (alt < (dist[v] ?? double.infinity)) {
            dist[v] = alt;
            realDist[v] = (realDist[u] ?? 0.0) + edge.lengthMeters;
            prevNode[v] = u;
            prevEdgeId[v] = edge.id;
          }
        }
      }
    }

    if (!dist.containsKey(_destVirtualNodeId)) return null;

    // Reconstruct path from destination back to start.
    final reversedPoints = <LatLng>[];
    final usedEdgeIds = <int>{};
    int? curr = _destVirtualNodeId;
    while (curr != null) {
      if (curr == _destVirtualNodeId) {
        reversedPoints.add(destination.point);
      } else if (curr == _startVirtualNodeId) {
        reversedPoints.add(start.point);
      } else {
        reversedPoints.add(graph.nodes[curr].point);
      }
      final eId = prevEdgeId[curr];
      if (eId != null) usedEdgeIds.add(eId);
      curr = prevNode[curr];
    }

    final points = reversedPoints.reversed.toList(growable: false);
    return _DijkstraPath(
      points: points,
      usedEdgeIds: usedEdgeIds,
      distanceMeters: realDist[_destVirtualNodeId] ?? 0.0,
    );
  }
}
