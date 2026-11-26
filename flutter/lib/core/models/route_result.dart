import 'package:latlong2/latlong.dart';

import '../domain/road_graph.dart';
import 'monitoring_station.dart';

/// How the route's starting point was chosen.
enum RouteEndpointSource {
  manual,
  gps,
}

/// A selected route endpoint (Start or Destination), preserving both the user's
/// exact selected location and its nearest mapped road access point.
class RouteEndpoint {
  final LatLng selectedPoint;
  final SnappedRoadPoint snappedRoad;

  /// True when [selectedPoint] lies outside an established road segment and
  /// requires a dashed/dotted off-road connector to [snappedRoad].
  final bool isOffRoad;

  const RouteEndpoint({
    required this.selectedPoint,
    required this.snappedRoad,
    required this.isOffRoad,
  });

  /// Coordinate where the A/B pin should be rendered on the map.
  LatLng get pinPoint => isOffRoad ? selectedPoint : snappedRoad.point;

  /// Straight-line distance between [selectedPoint] and [snappedRoad].
  double get offRoadDistanceMeters => isOffRoad
      ? RoadGraph.distanceMeters(selectedPoint, snappedRoad.point)
      : 0.0;

  String get displayLabel =>
      isOffRoad ? 'Off-road · ${snappedRoad.roadName}' : snappedRoad.roadName;
}

/// Overall passability advisory for a computed road route.
///
/// Explicitly distinguishes monitored-safe stretches from unmonitored stretches
/// and stale/unavailable sensor zones (AGENTS.md §7, §13).
enum RouteAdvisoryStatus {
  /// Route crosses a current Not Passable segment because no unblocked alternate exists.
  impassable,

  /// Route crosses a current Caution segment (heavy vehicles only).
  caution,

  /// Route crosses a sensor with stale or unavailable data (unverified conditions).
  unverified,

  /// Route passes through monitored Safe sensor zones with no hazards.
  monitoredSafe,

  /// Route does not pass through any active, surveyed sensor zone.
  unmonitored,
}

/// Secondary fallback path that traverses private/service roads when all public
/// routes are blocked by a `Not Passable` flood segment.
///
/// Never promoted to the primary route; rendered in a less saturated tone with
/// an explicit access disclaimer.
class SecondaryPrivateRoute {
  final List<LatLng> polylinePoints;
  final double totalDistanceMeters;

  const SecondaryPrivateRoute({
    required this.polylinePoints,
    required this.totalDistanceMeters,
  });

  String get formattedDistance {
    if (totalDistanceMeters < 1000.0) {
      return '${totalDistanceMeters.round()} m';
    }
    return '${(totalDistanceMeters / 1000.0).toStringAsFixed(2)} km';
  }
}

/// Immutable result of computing a flood-aware route on the local Sibacan road graph.
class RouteResult {
  final List<LatLng> polylinePoints;
  final double totalDistanceMeters;
  final SnappedRoadPoint start;
  final SnappedRoadPoint destination;
  final RouteAdvisoryStatus advisoryStatus;

  /// True when the selected path differs from the raw shortest path to avoid
  /// a flooded (`Not Passable` or `Caution`) sensor segment.
  final bool reroutedAroundFlood;

  /// True when every available path crosses a `Not Passable` sensor segment.
  final bool isBlocked;

  /// True when any sensor along the selected path has stale or unavailable data.
  final bool hasUnverifiedSegments;

  /// Surveyed stations whose monitored stretch intersects the selected route.
  final List<MonitoringStation> crossedStations;

  /// Surveyed flooded stations on the raw shortest path that were avoided.
  final List<MonitoringStation> avoidedStations;

  /// Optional dashed/dotted connector from an off-road start pin to the road graph.
  final List<LatLng> startOffRoadConnector;

  /// Optional dashed/dotted connector from the road graph to an off-road destination pin.
  final List<LatLng> destinationOffRoadConnector;

  /// Total straight-line distance of any off-road connector segments.
  final double offRoadDistanceMeters;

  /// Optional secondary fallback path traversing private/service roads when
  /// every public path is blocked. Never suggested as the primary route.
  final SecondaryPrivateRoute? secondaryPrivateRoute;

  const RouteResult({
    required this.polylinePoints,
    required this.totalDistanceMeters,
    required this.start,
    required this.destination,
    required this.advisoryStatus,
    required this.reroutedAroundFlood,
    required this.isBlocked,
    required this.hasUnverifiedSegments,
    this.crossedStations = const [],
    this.avoidedStations = const [],
    this.startOffRoadConnector = const [],
    this.destinationOffRoadConnector = const [],
    this.offRoadDistanceMeters = 0.0,
    this.secondaryPrivateRoute,
  });

  bool get hasOffRoadSegment =>
      startOffRoadConnector.length >= 2 ||
      destinationOffRoadConnector.length >= 2;

  RouteResult withOffRoadConnectors({
    List<LatLng> startConnector = const [],
    List<LatLng> destinationConnector = const [],
    double extraOffRoadMeters = 0.0,
  }) {
    return RouteResult(
      polylinePoints: polylinePoints,
      totalDistanceMeters: totalDistanceMeters + extraOffRoadMeters,
      start: start,
      destination: destination,
      advisoryStatus: advisoryStatus,
      reroutedAroundFlood: reroutedAroundFlood,
      isBlocked: isBlocked,
      hasUnverifiedSegments: hasUnverifiedSegments,
      crossedStations: crossedStations,
      avoidedStations: avoidedStations,
      startOffRoadConnector: startConnector,
      destinationOffRoadConnector: destinationConnector,
      offRoadDistanceMeters: extraOffRoadMeters,
      secondaryPrivateRoute: secondaryPrivateRoute,
    );
  }

  String get formattedDistance {
    if (totalDistanceMeters < 1000.0) {
      return '${totalDistanceMeters.round()} m';
    }
    return '${(totalDistanceMeters / 1000.0).toStringAsFixed(2)} km';
  }
}
