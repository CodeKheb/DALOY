import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/domain/flood_aware_router.dart';
import '../../../core/domain/road_graph.dart';
import '../../../core/location/location_service.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/models/route_result.dart';
import '../../../data/repositories/station_repository.dart';

/// Which endpoint the next map tap will assign.
enum RouteSelectionSlot {
  destination,
  start,
}

/// Immutable UI state for Sibacan point-to-point flood-aware routing (MAP-002).
class RouteState {
  final RouteEndpoint? startPoint;
  final RouteEndpoint? destinationPoint;
  final RouteEndpointSource startSource;
  final LatLng? liveGpsPosition;
  final bool isGpsActive;
  final bool isGpsLoading;
  final RouteSelectionSlot nextTapSlot;
  final RouteResult? activeRoute;
  final String? feedbackMessage;
  final int feedbackVersion;

  const RouteState({
    this.startPoint,
    this.destinationPoint,
    this.startSource = RouteEndpointSource.manual,
    this.liveGpsPosition,
    this.isGpsActive = false,
    this.isGpsLoading = false,
    this.nextTapSlot = RouteSelectionSlot.destination,
    this.activeRoute,
    this.feedbackMessage,
    this.feedbackVersion = 0,
  });

  bool get isPanelVisible =>
      destinationPoint != null || startPoint != null || isGpsActive;

  bool get hasRoute => activeRoute != null;

  RouteState copyWith({
    RouteEndpoint? startPoint,
    bool clearStartPoint = false,
    RouteEndpoint? destinationPoint,
    bool clearDestinationPoint = false,
    RouteEndpointSource? startSource,
    LatLng? liveGpsPosition,
    bool clearLiveGpsPosition = false,
    bool? isGpsActive,
    bool? isGpsLoading,
    RouteSelectionSlot? nextTapSlot,
    RouteResult? activeRoute,
    bool clearActiveRoute = false,
    String? feedbackMessage,
    bool clearFeedbackMessage = false,
    int? feedbackVersion,
  }) {
    return RouteState(
      startPoint: clearStartPoint ? null : (startPoint ?? this.startPoint),
      destinationPoint: clearDestinationPoint
          ? null
          : (destinationPoint ?? this.destinationPoint),
      startSource: startSource ?? this.startSource,
      liveGpsPosition: clearLiveGpsPosition
          ? null
          : (liveGpsPosition ?? this.liveGpsPosition),
      isGpsActive: isGpsActive ?? this.isGpsActive,
      isGpsLoading: isGpsLoading ?? this.isGpsLoading,
      nextTapSlot: nextTapSlot ?? this.nextTapSlot,
      activeRoute: clearActiveRoute ? null : (activeRoute ?? this.activeRoute),
      feedbackMessage: clearFeedbackMessage
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
      feedbackVersion: feedbackVersion ?? this.feedbackVersion,
    );
  }
}

/// Manages manual/GPS endpoints, live GPS streaming, and automatic route
/// recalculation whenever Firebase station statuses update.
class RouteController extends Notifier<RouteState> {
  static const double manualSnapRadiusMeters = 120.0;
  static const double gpsSnapRadiusMeters = 300.0;

  /// Points farther than this distance from the nearest mapped road segment
  /// keep their exact pin coordinate and connect via a dashed off-road line.
  static const double offRoadThresholdMeters = 25.0;

  RoadGraph? _graph;
  List<LatLng> _sibacanBoundary = const [];
  List<MonitoringStation> _stations = const [];
  StreamSubscription<LatLng>? _gpsSubscription;

  @override
  RouteState build() {
    ref.onDispose(() {
      _gpsSubscription?.cancel();
      _gpsSubscription = null;
    });

    final initialStations = ref.read(stationsProvider).asData?.value;
    if (initialStations != null) {
      _stations = initialStations;
    }

    ref.listen<AsyncValue<List<MonitoringStation>>>(
      stationsProvider,
      (_, next) {
        next.whenData(updateStations);
      },
    );

    return const RouteState();
  }

  /// Registers the parsed [RoadGraph] once `sibacan_roads.geojson` has loaded.
  void setRoadGraph(RoadGraph graph) {
    _graph = graph;
    _recomputeIfReady();
  }

  /// Registers the Sibacan barangay polygon so any area inside Sibacan can be
  /// selected even where no mapped road network exists.
  void setSibacanBoundary(List<LatLng> polygon) {
    _sibacanBoundary = polygon;
  }

  /// Updates cached station telemetry and recalculates any active route.
  void updateStations(List<MonitoringStation> stations) {
    _stations = stations;
    _recomputeIfReady();
  }

  /// Direct map tap handler:
  /// - Any point inside the Sibacan boundary is selectable (even off-road).
  /// - Points outside Sibacan must be within [manualSnapRadiusMeters] of a mapped road.
  /// - First tap drops a Destination pin and prompts for Start (or Use My GPS).
  void handleMapTap(LatLng tap) {
    final graph = _graph;
    if (graph == null || graph.isEmpty) {
      _emitFeedback('Road network is still loading. Try again in a moment.');
      return;
    }

    final inSibacan = RoadGraph.isPointInPolygon(tap, _sibacanBoundary);
    final snapped = graph.snapToRoad(
      tap,
      maxDistanceMeters: inSibacan ? double.infinity : manualSnapRadiusMeters,
    );
    if (snapped == null) {
      _emitFeedback('Tap inside Sibacan or near a mapped road to set a point.');
      return;
    }

    final isOffRoad = snapped.distanceMeters > offRoadThresholdMeters;
    final endpoint = RouteEndpoint(
      selectedPoint: isOffRoad ? tap : snapped.point,
      snappedRoad: snapped,
      isOffRoad: isOffRoad,
    );

    if (state.destinationPoint == null) {
      state = state.copyWith(
        destinationPoint: endpoint,
        nextTapSlot: state.startPoint == null
            ? RouteSelectionSlot.start
            : RouteSelectionSlot.destination,
        clearFeedbackMessage: true,
      );
    } else if (state.nextTapSlot == RouteSelectionSlot.start) {
      _stopGpsStream();
      state = state.copyWith(
        startPoint: endpoint,
        startSource: RouteEndpointSource.manual,
        isGpsActive: false,
        isGpsLoading: false,
        clearLiveGpsPosition: true,
        nextTapSlot: RouteSelectionSlot.destination,
        clearFeedbackMessage: true,
      );
    } else {
      state = state.copyWith(
        destinationPoint: endpoint,
        nextTapSlot: RouteSelectionSlot.destination,
        clearFeedbackMessage: true,
      );
    }

    _recomputeIfReady();
  }

  /// Switches the next map tap to reposition the Start pin.
  void selectStartSlot() {
    state = state.copyWith(
      nextTapSlot: RouteSelectionSlot.start,
      feedbackMessage: 'Tap on the map to choose a new starting point.',
      feedbackVersion: state.feedbackVersion + 1,
    );
  }

  /// Switches the next map tap to reposition the Destination pin.
  void selectDestinationSlot() {
    state = state.copyWith(
      nextTapSlot: RouteSelectionSlot.destination,
      feedbackMessage: 'Tap on the map to choose a new destination.',
      feedbackVersion: state.feedbackVersion + 1,
    );
  }

  /// Requests location permission and streams live GPS fixes as the Start point.
  Future<void> enableGpsStart() async {
    final locationService = ref.read(locationServiceProvider);

    state = state.copyWith(
      isGpsLoading: true,
      clearFeedbackMessage: true,
    );

    final permission = await locationService.ensurePermission();
    if (!permission.isGranted) {
      state = state.copyWith(
        isGpsActive: false,
        isGpsLoading: false,
        feedbackMessage: permission.message ??
            'Location unavailable. Tap a starting point on the map.',
        feedbackVersion: state.feedbackVersion + 1,
      );
      return;
    }

    _stopGpsStream();
    state = state.copyWith(
      isGpsActive: true,
      isGpsLoading: true,
      startSource: RouteEndpointSource.gps,
      nextTapSlot: RouteSelectionSlot.destination,
    );

    final initialPosition = await locationService.getCurrentPosition();
    if (initialPosition != null) {
      _applyGpsPosition(initialPosition);
    } else {
      state = state.copyWith(isGpsLoading: false);
    }

    _gpsSubscription = locationService
        .watchPosition(distanceFilterMeters: 5)
        .listen(
          _applyGpsPosition,
          onError: (_) {
            _emitFeedback(
              'GPS stream interrupted. Tap a starting point on the map.',
            );
          },
        );
  }

  /// Stops live GPS tracking while keeping the last valid start point as manual.
  void disableGps() {
    _stopGpsStream();
    state = state.copyWith(
      isGpsActive: false,
      isGpsLoading: false,
      startSource: RouteEndpointSource.manual,
      clearLiveGpsPosition: true,
    );
  }

  /// Swaps Start and Destination pins (switching GPS start to manual).
  void swapEndpoints() {
    if (state.startPoint == null && state.destinationPoint == null) return;
    _stopGpsStream();
    state = state.copyWith(
      startPoint: state.destinationPoint,
      clearStartPoint: state.destinationPoint == null,
      destinationPoint: state.startPoint,
      clearDestinationPoint: state.startPoint == null,
      startSource: RouteEndpointSource.manual,
      isGpsActive: false,
      isGpsLoading: false,
      clearLiveGpsPosition: true,
      clearFeedbackMessage: true,
    );
    _recomputeIfReady();
  }

  /// Clears all pins, active route, and stops any live GPS stream.
  void clearRoute() {
    _stopGpsStream();
    state = const RouteState();
  }

  void _applyGpsPosition(LatLng position) {
    final graph = _graph;
    if (graph == null || graph.isEmpty) {
      state = state.copyWith(
        liveGpsPosition: position,
        isGpsLoading: false,
      );
      return;
    }

    final inSibacan = RoadGraph.isPointInPolygon(position, _sibacanBoundary);
    final snapped = graph.snapToRoad(
      position,
      maxDistanceMeters: inSibacan ? double.infinity : gpsSnapRadiusMeters,
    );

    if (snapped == null) {
      state = state.copyWith(
        liveGpsPosition: position,
        isGpsLoading: false,
        feedbackMessage:
            'Your GPS location is outside Sibacan. Tap a starting point on the map for the demo.',
        feedbackVersion: state.feedbackVersion + 1,
      );
      return;
    }

    final isOffRoad = snapped.distanceMeters > offRoadThresholdMeters;
    final endpoint = RouteEndpoint(
      selectedPoint: isOffRoad ? position : snapped.point,
      snappedRoad: snapped,
      isOffRoad: isOffRoad,
    );

    state = state.copyWith(
      liveGpsPosition: position,
      startPoint: endpoint,
      startSource: RouteEndpointSource.gps,
      isGpsLoading: false,
      clearFeedbackMessage: true,
    );
    _recomputeIfReady();
  }

  void _recomputeIfReady() {
    final graph = _graph;
    final start = state.startPoint;
    final destination = state.destinationPoint;
    if (graph == null || start == null || destination == null) {
      if (state.activeRoute != null) {
        state = state.copyWith(clearActiveRoute: true);
      }
      return;
    }

    final router = FloodAwareRouter(graph: graph);
    final roadResult = router.findRoute(
      start: start.snappedRoad,
      destination: destination.snappedRoad,
      stations: _stations,
    );

    if (roadResult == null) {
      state = state.copyWith(
        clearActiveRoute: true,
        feedbackMessage: 'No connected road path found between these points.',
        feedbackVersion: state.feedbackVersion + 1,
      );
      return;
    }

    final startConnector = start.isOffRoad
        ? <LatLng>[start.selectedPoint, start.snappedRoad.point]
        : const <LatLng>[];
    final destConnector = destination.isOffRoad
        ? <LatLng>[destination.snappedRoad.point, destination.selectedPoint]
        : const <LatLng>[];
    final extraOffRoadMeters =
        start.offRoadDistanceMeters + destination.offRoadDistanceMeters;

    state = state.copyWith(
      activeRoute: roadResult.withOffRoadConnectors(
        startConnector: startConnector,
        destinationConnector: destConnector,
        extraOffRoadMeters: extraOffRoadMeters,
      ),
    );
  }

  void _emitFeedback(String message) {
    state = state.copyWith(
      feedbackMessage: message,
      feedbackVersion: state.feedbackVersion + 1,
    );
  }

  void _stopGpsStream() {
    _gpsSubscription?.cancel();
    _gpsSubscription = null;
  }
}

final routeControllerProvider =
    NotifierProvider<RouteController, RouteState>(RouteController.new);
