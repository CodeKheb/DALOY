import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// A named road polyline parsed from GeoJSON or constructed for tests.
class RoadPolylineInput {
  final String name;
  final List<LatLng> points;
  final bool isPrivate;

  const RoadPolylineInput({
    required this.name,
    required this.points,
    this.isPrivate = false,
  });
}

/// A vertex in the local Sibacan road graph.
class RoadNode {
  final int id;
  final LatLng point;

  const RoadNode({
    required this.id,
    required this.point,
  });
}

/// An undirected road segment connecting two [RoadNode]s.
class RoadEdge {
  final int id;
  final int fromNodeId;
  final int toNodeId;
  final LatLng from;
  final LatLng to;
  final double lengthMeters;
  final String roadName;
  final bool isPrivate;

  const RoadEdge({
    required this.id,
    required this.fromNodeId,
    required this.toNodeId,
    required this.from,
    required this.to,
    required this.lengthMeters,
    required this.roadName,
    this.isPrivate = false,
  });

  int otherNode(int nodeId) => nodeId == fromNodeId ? toNodeId : fromNodeId;
}

/// Result of projecting an arbitrary map coordinate onto a [RoadEdge].
class SnappedRoadPoint {
  final LatLng point;
  final int edgeId;

  /// Position along [RoadEdge] from `fromNodeId` (0.0) to `toNodeId` (1.0).
  final double fraction;

  /// Perpendicular/closest distance from the original input coordinate to [point].
  final double distanceMeters;
  final String roadName;

  const SnappedRoadPoint({
    required this.point,
    required this.edgeId,
    required this.fraction,
    required this.distanceMeters,
    required this.roadName,
  });
}

/// Pure-Dart topological road network built from bundled GeoJSON road geometry.
class RoadGraph {
  final List<RoadNode> nodes;
  final List<RoadEdge> edges;
  final Map<int, List<RoadEdge>> adjacency;

  const RoadGraph._({
    required this.nodes,
    required this.edges,
    required this.adjacency,
  });

  bool get isEmpty => nodes.isEmpty || edges.isEmpty;

  /// Parses a GeoJSON `FeatureCollection` containing `LineString` and/or
  /// `MultiLineString` road features into a connected [RoadGraph].
  factory RoadGraph.fromGeoJson(
    String geoJsonString, {
    double mergeToleranceMeters = 2.0,
  }) {
    final decoded = jsonDecode(geoJsonString) as Map<String, dynamic>;
    final features = decoded['features'] as List<dynamic>? ?? const [];
    final inputs = <RoadPolylineInput>[];

    for (final rawFeature in features) {
      if (rawFeature is! Map<String, dynamic>) continue;
      final geometry = rawFeature['geometry'] as Map<String, dynamic>?;
      if (geometry == null) continue;
      final properties =
          rawFeature['properties'] as Map<String, dynamic>? ?? const {};
      final roadName = (properties['name'] as String?)?.trim().isNotEmpty == true
          ? (properties['name'] as String).trim()
          : 'Unnamed Road';
      final isPrivate = properties['is_private'] == true ||
          properties['highway'] == 'service';
      final type = geometry['type'] as String?;

      if (type == 'LineString') {
        final coords = geometry['coordinates'] as List<dynamic>? ?? const [];
        final points = _parseCoordList(coords);
        if (points.length >= 2) {
          inputs.add(
            RoadPolylineInput(
              name: roadName,
              points: points,
              isPrivate: isPrivate,
            ),
          );
        }
      } else if (type == 'MultiLineString') {
        final lines = geometry['coordinates'] as List<dynamic>? ?? const [];
        for (final line in lines) {
          if (line is! List<dynamic>) continue;
          final points = _parseCoordList(line);
          if (points.length >= 2) {
            inputs.add(
              RoadPolylineInput(
                name: roadName,
                points: points,
                isPrivate: isPrivate,
              ),
            );
          }
        }
      }
    }

    return RoadGraph.fromPolylines(
      inputs,
      mergeToleranceMeters: mergeToleranceMeters,
    );
  }

  /// Builds a [RoadGraph] from named polylines, merging shared or nearly
  /// identical vertices (within [mergeToleranceMeters]) into shared nodes.
  factory RoadGraph.fromPolylines(
    List<RoadPolylineInput> polylines, {
    double mergeToleranceMeters = 2.0,
  }) {
    final nodes = <RoadNode>[];
    final edges = <RoadEdge>[];
    final adjacency = <int, List<RoadEdge>>{};

    int getOrCreateNode(LatLng point) {
      for (final existing in nodes) {
        if (distanceMeters(existing.point, point) <= mergeToleranceMeters) {
          return existing.id;
        }
      }
      final id = nodes.length;
      nodes.add(RoadNode(id: id, point: point));
      adjacency[id] = <RoadEdge>[];
      return id;
    }

    for (final polyline in polylines) {
      if (polyline.points.length < 2) continue;
      for (var i = 0; i < polyline.points.length - 1; i++) {
        final aId = getOrCreateNode(polyline.points[i]);
        final bId = getOrCreateNode(polyline.points[i + 1]);
        if (aId == bId) continue;

        final aPoint = nodes[aId].point;
        final bPoint = nodes[bId].point;
        final length = distanceMeters(aPoint, bPoint);
        if (length <= 0.01) continue;

        final edge = RoadEdge(
          id: edges.length,
          fromNodeId: aId,
          toNodeId: bId,
          from: aPoint,
          to: bPoint,
          lengthMeters: length,
          roadName: polyline.name,
          isPrivate: polyline.isPrivate,
        );
        edges.add(edge);
        adjacency[aId]!.add(edge);
        adjacency[bId]!.add(edge);
      }
    }

    return RoadGraph._(
      nodes: List.unmodifiable(nodes),
      edges: List.unmodifiable(edges),
      adjacency: {
        for (final entry in adjacency.entries)
          entry.key: List.unmodifiable(entry.value),
      },
    );
  }

  /// Projects [target] onto the closest [RoadEdge].
  ///
  /// By default excludes private/service roads (`includePrivate: false`) so
  /// primary routing anchors to public roads. Returns `null` if no matching
  /// road edge lies within [maxDistanceMeters].
  SnappedRoadPoint? snapToRoad(
    LatLng target, {
    double maxDistanceMeters = 100.0,
    bool includePrivate = false,
  }) {
    if (edges.isEmpty) return null;

    RoadEdge? bestEdge;
    var bestFraction = 0.0;
    var bestDistance = double.infinity;
    LatLng? bestPoint;

    final cosLat = math.cos(target.latitude * math.pi / 180.0);

    for (final edge in edges) {
      if (!includePrivate && edge.isPrivate) continue;
      final ax = (edge.from.longitude - target.longitude) * 111320.0 * cosLat;
      final ay = (edge.from.latitude - target.latitude) * 111320.0;
      final bx = (edge.to.longitude - target.longitude) * 111320.0 * cosLat;
      final by = (edge.to.latitude - target.latitude) * 111320.0;
      final dx = bx - ax;
      final dy = by - ay;
      final lengthSq = dx * dx + dy * dy;

      final t = lengthSq == 0.0
          ? 0.0
          : (-(ax * dx + ay * dy) / lengthSq).clamp(0.0, 1.0).toDouble();
      final px = ax + t * dx;
      final py = ay + t * dy;
      final dist = math.sqrt(px * px + py * py);

      if (dist < bestDistance) {
        bestDistance = dist;
        bestEdge = edge;
        bestFraction = t;
        bestPoint = LatLng(
          edge.from.latitude + (edge.to.latitude - edge.from.latitude) * t,
          edge.from.longitude + (edge.to.longitude - edge.from.longitude) * t,
        );
      }
    }

    if (bestEdge == null || bestPoint == null || bestDistance > maxDistanceMeters) {
      return null;
    }

    return SnappedRoadPoint(
      point: bestPoint,
      edgeId: bestEdge.id,
      fraction: bestFraction,
      distanceMeters: bestDistance,
      roadName: bestEdge.roadName,
    );
  }

  /// Finds all edge IDs within [radiusMeters] along the road network from the
  /// nearest snapped projection of [target].
  ///
  /// Returns an empty set if [target] is farther than [maxSnapDistanceMeters]
  /// from any road.
  Set<int> edgeIdsWithinRoadDistance(
    LatLng target, {
    required double radiusMeters,
    double maxSnapDistanceMeters = 250.0,
  }) {
    final snapped = snapToRoad(
      target,
      maxDistanceMeters: maxSnapDistanceMeters,
    );
    if (snapped == null) return const {};

    final startEdge = edges[snapped.edgeId];
    final affected = <int>{startEdge.id};
    final bestDistToNode = <int, double>{};
    final queue = Queue<(int nodeId, double dist)>();

    final distToFrom = startEdge.lengthMeters * snapped.fraction;
    final distToTo = startEdge.lengthMeters * (1.0 - snapped.fraction);

    if (distToFrom <= radiusMeters) {
      bestDistToNode[startEdge.fromNodeId] = distToFrom;
      queue.add((startEdge.fromNodeId, distToFrom));
    }
    if (distToTo <= radiusMeters) {
      bestDistToNode[startEdge.toNodeId] = distToTo;
      queue.add((startEdge.toNodeId, distToTo));
    }

    while (queue.isNotEmpty) {
      final (nodeId, distSoFar) = queue.removeFirst();
      if (distSoFar > (bestDistToNode[nodeId] ?? double.infinity)) continue;

      for (final edge in adjacency[nodeId] ?? const <RoadEdge>[]) {
        affected.add(edge.id);
        final nextNode = edge.otherNode(nodeId);
        final nextDist = distSoFar + edge.lengthMeters;
        if (nextDist <= radiusMeters &&
            nextDist < (bestDistToNode[nextNode] ?? double.infinity)) {
          bestDistToNode[nextNode] = nextDist;
          queue.add((nextNode, nextDist));
        }
      }
    }

    return affected;
  }

  /// Approximate ground distance in meters between two coordinates.
  static double distanceMeters(LatLng a, LatLng b) {
    final meanLat = (a.latitude + b.latitude) * math.pi / 360.0;
    final dx = (b.longitude - a.longitude) * 111320.0 * math.cos(meanLat);
    final dy = (b.latitude - a.latitude) * 111320.0;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Standard ray-casting point-in-polygon check.
  static bool isPointInPolygon(LatLng point, List<LatLng> polygon) {
    if (polygon.length < 3) return false;
    var inside = false;
    final px = point.longitude;
    final py = point.latitude;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final xi = polygon[i].longitude;
      final yi = polygon[i].latitude;
      final xj = polygon[j].longitude;
      final yj = polygon[j].latitude;

      final intersects = ((yi > py) != (yj > py)) &&
          (px <
              (xj - xi) * (py - yi) / ((yj - yi) == 0 ? 1e-12 : (yj - yi)) +
                  xi);
      if (intersects) inside = !inside;
    }
    return inside;
  }

  /// Minimum distance in meters from [point] to any perimeter edge of [polygon].
  static double distanceToPolygonEdgeMeters(
    LatLng point,
    List<LatLng> polygon,
  ) {
    if (polygon.length < 2) return double.infinity;
    var best = double.infinity;
    final cosLat = math.cos(point.latitude * math.pi / 180.0);

    for (var i = 0; i < polygon.length; i++) {
      final a = polygon[i];
      final b = polygon[(i + 1) % polygon.length];
      final ax = (a.longitude - point.longitude) * 111320.0 * cosLat;
      final ay = (a.latitude - point.latitude) * 111320.0;
      final bx = (b.longitude - point.longitude) * 111320.0 * cosLat;
      final by = (b.latitude - point.latitude) * 111320.0;
      final dx = bx - ax;
      final dy = by - ay;
      final lenSq = dx * dx + dy * dy;
      final t = lenSq == 0.0
          ? 0.0
          : (-(ax * dx + ay * dy) / lenSq).clamp(0.0, 1.0).toDouble();
      final px = ax + t * dx;
      final py = ay + t * dy;
      final d = math.sqrt(px * px + py * py);
      if (d < best) best = d;
    }
    return best;
  }

  static List<LatLng> _parseCoordList(List<dynamic> coords) {
    return coords
        .whereType<List<dynamic>>()
        .where((c) => c.length >= 2)
        .map(
          (c) => LatLng(
            (c[1] as num).toDouble(),
            (c[0] as num).toDouble(),
          ),
        )
        .toList(growable: false);
  }
}
