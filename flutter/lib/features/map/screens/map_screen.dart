import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../config/env.dart';
import '../../../core/domain/road_graph.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/models/route_result.dart';
import '../../../core/widgets/animated_danger_marker.dart';
import '../../../core/widgets/floating_surface.dart';
import '../../../data/repositories/station_repository.dart';
import '../data/hybrid_basemap_tile_provider.dart';
import '../providers/route_controller.dart';
import '../widgets/route_summary_card.dart';
import '../widgets/station_bottom_sheet.dart';
import '../../../core/models/data_freshness.dart';
import '../../../core/widgets/floating_island_dock.dart';
import '../../../core/widgets/offline_banner.dart';
import '../widgets/road_legend_badge.dart';

/// Interactive Map screen displaying all monitored roadway flood sensors.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  static const LatLng _sibacanCenter = LatLng(14.6910, 120.5465);
  static const double _defaultZoom = 15.5;
  static const double _focusedZoom = 17.0;

  String? _lastSelectedStationId;
  bool _isMapReady = false;
  bool _hasPerformedInitialOverviewFit = false;
  bool _skipNextRecenterOnDeselect = false;
  List<LatLng> _sibacanPolygon = [];
  List<List<LatLng>> _roadPolylines = [];
  List<List<LatLng>> _insideSibacanRoadPolylines = [];
  List<List<LatLng>> _outsideSibacanRoadPolylines = [];
  List<List<LatLng>> _privateRoadPolylines = [];
  late final AnimationController _dashAnimationController;
  AnimationController? _cameraAnimationController;
  final StreamController<void> _tileResetController =
      StreamController<void>.broadcast();
  HybridBasemapTileProvider? _tileProvider;
  bool? _tileProviderIsDark;

  @override
  void initState() {
    super.initState();
    _dashAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _loadSibacanBoundary();
    _loadSibacanRoads();
  }

  @override
  void dispose() {
    _cameraAnimationController?.dispose();
    _cameraAnimationController = null;
    _dashAnimationController.dispose();
    _tileResetController.close();
    _tileProvider?.dispose();
    _tileProvider = null;
    super.dispose();
  }

  HybridBasemapTileProvider _ensureTileProvider(bool isDark) {
    if (_tileProvider == null || _tileProviderIsDark != isDark) {
      _tileProvider?.dispose();
      _tileProvider = HybridBasemapTileProvider(isDark: isDark);
      _tileProviderIsDark = isDark;
    }
    return _tileProvider!;
  }

  /// Loads road geometry from the bundled GeoJSON asset.
  ///
  /// Supports LineString and MultiLineString features. Parse errors are caught
  /// and logged without crashing the map.
  Future<void> _loadSibacanRoads() async {
    try {
      final String geojsonString =
          await rootBundle.loadString('assets/sibacan_roads.geojson');
      final Map<String, dynamic> geojson = jsonDecode(geojsonString);
      final List<dynamic> features =
          geojson['features'] as List<dynamic>? ?? [];
      final List<List<LatLng>> parsedPublicPolylines = [];
      final List<List<LatLng>> parsedPrivatePolylines = [];

      for (final feature in features) {
        final geometry = feature['geometry'] as Map<String, dynamic>?;
        if (geometry == null) continue;
        final properties =
            feature['properties'] as Map<String, dynamic>? ?? const {};
        final isPrivate = properties['is_private'] == true ||
            properties['highway'] == 'service';
        final targetList =
            isPrivate ? parsedPrivatePolylines : parsedPublicPolylines;
        final type = geometry['type'] as String?;

        if (type == 'LineString') {
          final coordinates = geometry['coordinates'] as List<dynamic>;
          targetList.add(
            coordinates.map((coord) {
              return LatLng(
                (coord[1] as num).toDouble(),
                (coord[0] as num).toDouble(),
              );
            }).toList(),
          );
        } else if (type == 'MultiLineString') {
          final lines = geometry['coordinates'] as List<dynamic>;
          for (final line in lines) {
            targetList.add(
              (line as List<dynamic>).map((coord) {
                return LatLng(
                  (coord[1] as num).toDouble(),
                  (coord[0] as num).toDouble(),
                );
              }).toList(),
            );
          }
        }
      }

      final graph = RoadGraph.fromGeoJson(geojsonString);

      if (mounted) {
        setState(() {
          _roadPolylines = parsedPublicPolylines;
          _privateRoadPolylines = parsedPrivatePolylines;
          _rebuildClassifiedRoadPolylines();
        });
        ref.read(routeControllerProvider.notifier).setRoadGraph(graph);
        _scheduleOverviewFit();
      }
    } catch (e, stack) {
      debugPrint('Error loading sibacan_roads.geojson: $e\n$stack');
    }
  }

  void _animateCameraTo(
    LatLng destCenter,
    double destZoom, {
    double destRotation = 0.0,
    Duration duration = const Duration(milliseconds: 520),
  }) {
    if (!_isMapReady) return;
    _cameraAnimationController?.stop();
    _cameraAnimationController?.dispose();
    _cameraAnimationController = null;

    final startCenter = _mapController.camera.center;
    final startZoom = _mapController.camera.zoom;
    final startRotation = _mapController.camera.rotation;

    final controller = AnimationController(vsync: this, duration: duration);
    _cameraAnimationController = controller;
    final animation = CurvedAnimation(
      parent: controller,
      curve: Curves.easeInOutCubic,
    );

    final latTween = Tween<double>(
      begin: startCenter.latitude,
      end: destCenter.latitude,
    );
    final lngTween = Tween<double>(
      begin: startCenter.longitude,
      end: destCenter.longitude,
    );
    final zoomTween = Tween<double>(begin: startZoom, end: destZoom);
    final rotationTween = Tween<double>(
      begin: startRotation,
      end: destRotation,
    );

    controller.addListener(() {
      if (!mounted || !_isMapReady) return;
      _mapController.moveAndRotate(
        LatLng(
          latTween.evaluate(animation),
          lngTween.evaluate(animation),
        ),
        zoomTween.evaluate(animation),
        rotationTween.evaluate(animation),
      );
    });

    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed ||
          status == AnimationStatus.dismissed) {
        if (_cameraAnimationController == controller) {
          _cameraAnimationController = null;
        }
        controller.dispose();
      }
    });

    controller.forward();
  }

  void _recenterOverview() {
    if (_sibacanPolygon.isNotEmpty) {
      _fitOverviewTo(
        [
          ..._sibacanPolygon,
          ..._insideSibacanRoadPolylines.expand((line) => line),
        ],
        animate: true,
      );
    } else {
      _animateCameraTo(_sibacanCenter, _defaultZoom);
    }
  }

  void _focusStation(MonitoringStation station) {
    // A placeholder (0,0) point has no real location to focus on.
    if (station.hasSurveyedLocation) {
      final target = LatLng(station.latitude, station.longitude);
      _animateCameraTo(target, _focusedZoom);
    } else {
      _recenterOverview();
    }
  }

  /// Builds status polylines for all surveyed stations, following the closest
  /// bundled road geometry instead of imposing a fixed north-south direction.
  ///
  /// Stations with current, known conditions get a solid color segment.
  /// Stations with stale or unavailable data get an animated grey dashed segment.
  /// Placeholder (0,0) coordinates are never rendered.
  List<Polyline> _buildStatusSegments(
    List<MonitoringStation> mappedStations,
    DaloyColors c,
  ) {
    final polylines = <Polyline>[];

    for (final station in mappedStations) {
      if (!station.hasSurveyedLocation) continue;

      final roadSegment = _roadSegmentNear(station, halfLengthMeters: 85);
      if (roadSegment.length < 2) continue;

      final isStaleOrUnavailable =
          station.freshness != DataFreshness.current ||
              station.displayedCondition == null;

      if (isStaleOrUnavailable) {
        // Casing prevents the blue road line from bleeding through dash gaps.
        polylines.add(
          Polyline(
            points: roadSegment,
            strokeWidth: 7.0,
            color: c.mapCasing.withValues(alpha: 0.92),
            strokeCap: StrokeCap.round,
          ),
        );

        const int cycleCount = 6;
        const double dashRatio = 0.55;
        final double phase = _dashAnimationController.value;

        for (int i = -1; i <= cycleCount; i++) {
          final double u1 = (i + phase) / cycleCount;
          final double u2 = u1 + (dashRatio / cycleCount);

          final double s = u1.clamp(0.0, 1.0).toDouble();
          final double e = u2.clamp(0.0, 1.0).toDouble();

          if (e > s) {
            polylines.add(
              Polyline(
                points: _slicePath(roadSegment, s, e),
                strokeWidth: 6.0,
                color: c.unavailable,
                strokeCap: StrokeCap.round,
              ),
            );
          }
        }
      } else {
        polylines.add(
          Polyline(
            points: roadSegment,
            strokeWidth: 6.0,
            color: station.displayedCondition!.colorFor(c),
            strokeCap: StrokeCap.round,
          ),
        );
      }
    }

    return polylines;
  }

  List<LatLng> _roadSegmentNear(
    MonitoringStation station, {
    required double halfLengthMeters,
  }) {
    List<LatLng>? bestLine;
    var bestIndex = -1;
    var bestT = 0.0;
    var bestDistanceSquared = double.infinity;
    final origin = LatLng(station.latitude, station.longitude);

    for (final line in _roadPolylines) {
      for (var i = 0; i < line.length - 1; i++) {
        final a = line[i];
        final b = line[i + 1];
        final cosLat = math.cos(origin.latitude * math.pi / 180);
        final ax = (a.longitude - origin.longitude) * 111320 * cosLat;
        final ay = (a.latitude - origin.latitude) * 111320;
        final bx = (b.longitude - origin.longitude) * 111320 * cosLat;
        final by = (b.latitude - origin.latitude) * 111320;
        final dx = bx - ax;
        final dy = by - ay;
        final lengthSquared = dx * dx + dy * dy;
        if (lengthSquared == 0) continue;
        final t = (-(ax * dx + ay * dy) / lengthSquared)
            .clamp(0.0, 1.0)
            .toDouble();
        final px = ax + t * dx;
        final py = ay + t * dy;
        final distanceSquared = px * px + py * py;
        if (distanceSquared < bestDistanceSquared) {
          bestDistanceSquared = distanceSquared;
          bestLine = line;
          bestIndex = i;
          bestT = t;
        }
      }
    }
    if (bestLine == null || bestIndex < 0 || bestDistanceSquared > 250 * 250) {
      return const [];
    }

    final cumulative = <double>[0];
    for (var i = 1; i < bestLine.length; i++) {
      cumulative.add(cumulative.last + _distanceMeters(bestLine[i - 1], bestLine[i]));
    }
    final centerDistance = cumulative[bestIndex] +
        (cumulative[bestIndex + 1] - cumulative[bestIndex]) * bestT;
    final startDistance =
        math.max(0.0, centerDistance - halfLengthMeters).toDouble();
    final endDistance =
        math.min(cumulative.last, centerDistance + halfLengthMeters).toDouble();
    if (endDistance <= startDistance) return const [];

    final points = <LatLng>[_pointAtDistance(bestLine, cumulative, startDistance)];
    for (var i = 1; i < bestLine.length - 1; i++) {
      if (cumulative[i] > startDistance && cumulative[i] < endDistance) {
        points.add(bestLine[i]);
      }
    }
    points.add(_pointAtDistance(bestLine, cumulative, endDistance));
    return points;
  }

  void _scheduleOverviewFit() {
    if (_hasPerformedInitialOverviewFit ||
        !_isMapReady ||
        _sibacanPolygon.isEmpty ||
        _roadPolylines.isEmpty) {
      return;
    }
    if (ref.read(selectedStationIdProvider) != null) return;

    final scopePoints = <LatLng>[
      ..._sibacanPolygon,
      ..._insideSibacanRoadPolylines.expand((line) => line),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _hasPerformedInitialOverviewFit ||
          !_isMapReady ||
          ref.read(selectedStationIdProvider) != null) {
        return;
      }
      _hasPerformedInitialOverviewFit = true;
      _fitOverviewTo(scopePoints);
    });
  }

  void _fitOverviewTo(List<LatLng> points, {bool animate = false}) {
    if (!_isMapReady || points.isEmpty) return;
    final paddingInsets = MediaQuery.maybePaddingOf(context) ?? EdgeInsets.zero;
    final cameraFit = CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(points),
      padding: EdgeInsets.fromLTRB(
        44.0,
        paddingInsets.top + 120.0,
        44.0,
        paddingInsets.bottom +
            FloatingIslandDock.dockHeight +
            FloatingIslandDock.bottomMargin +
            40.0,
      ),
    );
    if (animate) {
      final fitted = cameraFit.fit(_mapController.camera);
      _animateCameraTo(fitted.center, fitted.zoom);
    } else {
      _mapController.fitCamera(cameraFit);
      _mapController.rotate(0);
    }
  }

  Future<void> _loadSibacanBoundary() async {
    try {
      final geojsonString =
          await rootBundle.loadString('assets/sibacan_boundary.geojson');
      final geojson = jsonDecode(geojsonString) as Map<String, dynamic>;
      final features = geojson['features'] as List<dynamic>? ?? [];
      for (final feature in features) {
        final geometry = feature['geometry'] as Map<String, dynamic>?;
        final type = geometry?['type'] as String?;
        List<dynamic>? outerRing;
        if (type == 'Polygon') {
          final rings = geometry!['coordinates'] as List<dynamic>;
          if (rings.isNotEmpty) {
            outerRing = rings.first as List<dynamic>;
          }
        } else if (type == 'MultiPolygon') {
          final polygons = geometry!['coordinates'] as List<dynamic>;
          if (polygons.isNotEmpty) {
            final rings = polygons.first as List<dynamic>;
            if (rings.isNotEmpty) {
              outerRing = rings.first as List<dynamic>;
            }
          }
        }
        if (outerRing == null || outerRing.isEmpty) continue;
        final polygon = outerRing.map((coordinate) {
          final point = coordinate as List<dynamic>;
          return LatLng(
            (point[1] as num).toDouble(),
            (point[0] as num).toDouble(),
          );
        }).toList(growable: false);
        if (!mounted) return;
        setState(() {
          _sibacanPolygon = polygon;
          _rebuildClassifiedRoadPolylines();
        });
        ref.read(routeControllerProvider.notifier).setSibacanBoundary(polygon);
        _scheduleOverviewFit();
        return;
      }
    } catch (error, stackTrace) {
      debugPrint('Error loading sibacan_boundary.geojson: $error\n$stackTrace');
    }
  }

  /// Splits road polylines into contiguous runs inside vs. outside the Sibacan
  /// barangay boundary so outside connecting roads render in a distinct style.
  void _rebuildClassifiedRoadPolylines() {
    if (_roadPolylines.isEmpty) {
      _insideSibacanRoadPolylines = const [];
      _outsideSibacanRoadPolylines = const [];
      return;
    }
    if (_sibacanPolygon.length < 3) {
      _insideSibacanRoadPolylines = _roadPolylines;
      _outsideSibacanRoadPolylines = const [];
      return;
    }

    final inside = <List<LatLng>>[];
    final outside = <List<LatLng>>[];

    for (final line in _roadPolylines) {
      if (line.length < 2) continue;
      List<LatLng>? currentRun;
      bool? currentIsInside;

      for (var i = 0; i < line.length - 1; i++) {
        final a = line[i];
        final b = line[i + 1];
        final mid = LatLng(
          (a.latitude + b.latitude) * 0.5,
          (a.longitude + b.longitude) * 0.5,
        );
        final segInside = RoadGraph.isPointInPolygon(mid, _sibacanPolygon) ||
            RoadGraph.distanceToPolygonEdgeMeters(mid, _sibacanPolygon) <= 35.0;

        if (currentRun == null || currentIsInside != segInside) {
          if (currentRun != null && currentRun.length >= 2) {
            (currentIsInside! ? inside : outside).add(currentRun);
          }
          currentRun = <LatLng>[a, b];
          currentIsInside = segInside;
        } else {
          currentRun.add(b);
        }
      }

      if (currentRun != null && currentRun.length >= 2) {
        (currentIsInside! ? inside : outside).add(currentRun);
      }
    }

    _insideSibacanRoadPolylines = inside;
    _outsideSibacanRoadPolylines = outside;
  }

  double _distanceMeters(LatLng a, LatLng b) {
    final meanLat = (a.latitude + b.latitude) * math.pi / 360;
    final dx = (b.longitude - a.longitude) * 111320 * math.cos(meanLat);
    final dy = (b.latitude - a.latitude) * 111320;
    return math.sqrt(dx * dx + dy * dy);
  }

  LatLng _pointAtDistance(List<LatLng> line, List<double> cumulative, double target) {
    for (var i = 0; i < cumulative.length - 1; i++) {
      if (target <= cumulative[i + 1]) {
        final span = cumulative[i + 1] - cumulative[i];
        final t = span == 0 ? 0.0 : (target - cumulative[i]) / span;
        return LatLng(
          line[i].latitude + (line[i + 1].latitude - line[i].latitude) * t,
          line[i].longitude + (line[i + 1].longitude - line[i].longitude) * t,
        );
      }
    }
    return line.last;
  }

  List<LatLng> _slicePath(List<LatLng> path, double start, double end) {
    final cumulative = <double>[0];
    for (var i = 1; i < path.length; i++) {
      cumulative.add(cumulative.last + _distanceMeters(path[i - 1], path[i]));
    }
    final total = cumulative.last;
    if (total == 0) return const [];
    final points = <LatLng>[_pointAtDistance(path, cumulative, total * start)];
    for (var i = 1; i < path.length - 1; i++) {
      if (cumulative[i] > total * start && cumulative[i] < total * end) {
        points.add(path[i]);
      }
    }
    points.add(_pointAtDistance(path, cumulative, total * end));
    return points;
  }

  List<Polyline> _buildRoutePolylines(
    RouteResult route,
    DaloyColors c,
    bool isDark,
  ) {
    final points = route.polylinePoints;
    final routeIndigo =
        isDark ? const Color(0xFF818CF8) : const Color(0xFF312E81);
    final polylines = <Polyline>[];

    // 0. Secondary fallback via private roads (less saturated, layered beneath primary).
    final secondary = route.secondaryPrivateRoute;
    if (secondary != null && secondary.polylinePoints.length >= 2) {
      polylines.add(
        Polyline(
          points: secondary.polylinePoints,
          strokeWidth: 7.0,
          color: c.mapCasing.withValues(alpha: 0.78),
          strokeCap: StrokeCap.round,
          strokeJoin: StrokeJoin.round,
        ),
      );
      polylines.add(
        Polyline(
          points: secondary.polylinePoints,
          strokeWidth: 4.2,
          color: const Color(0xFF818CF8).withValues(alpha: 0.68),
          strokeCap: StrokeCap.round,
          strokeJoin: StrokeJoin.round,
        ),
      );
    }

    // 1. Mapped road-network portion (solid indigo or dashed red if blocked).
    if (points.length >= 2) {
      polylines.add(
        Polyline(
          points: points,
          strokeWidth: 9.5,
          color: c.mapCasing.withValues(alpha: 0.96),
          strokeCap: StrokeCap.round,
          strokeJoin: StrokeJoin.round,
        ),
      );

      if (route.isBlocked) {
        polylines.add(
          Polyline(
            points: points,
            strokeWidth: 5.5,
            color: c.notPassable,
            strokeCap: StrokeCap.round,
            strokeJoin: StrokeJoin.round,
            pattern: StrokePattern.dashed(segments: const [10, 7]),
          ),
        );
      } else {
        polylines.add(
          Polyline(
            points: points,
            strokeWidth: 5.5,
            color: routeIndigo,
            strokeCap: StrokeCap.round,
            strokeJoin: StrokeJoin.round,
          ),
        );
      }
    }

    // 2. Off-road connector segments (dashed/dotted where no road network exists).
    void addOffRoadConnector(List<LatLng> connector) {
      if (connector.length < 2) return;
      polylines.add(
        Polyline(
          points: connector,
          strokeWidth: 7.0,
          color: c.mapCasing.withValues(alpha: 0.92),
          strokeCap: StrokeCap.round,
          pattern: StrokePattern.dashed(segments: const [6, 7]),
        ),
      );
      polylines.add(
        Polyline(
          points: connector,
          strokeWidth: 4.0,
          color: routeIndigo.withValues(alpha: 0.9),
          strokeCap: StrokeCap.round,
          pattern: StrokePattern.dashed(segments: const [6, 7]),
        ),
      );
    }

    addOffRoadConnector(route.startOffRoadConnector);
    addOffRoadConnector(route.destinationOffRoadConnector);

    return polylines;
  }

  List<Marker> _buildRouteMarkers(
    RouteState routeState,
    DaloyColors c,
    bool isDark,
  ) {
    final markers = <Marker>[];
    final route = routeState.activeRoute;
    final routeIndigo =
        isDark ? const Color(0xFF818CF8) : const Color(0xFF312E81);

    // Directional chevron markers spaced along the active route polyline.
    if (route != null && route.polylinePoints.length >= 2) {
      final pts = route.polylinePoints;
      final cumulative = <double>[0];
      for (var i = 1; i < pts.length; i++) {
        cumulative.add(cumulative.last + _distanceMeters(pts[i - 1], pts[i]));
      }
      final total = cumulative.last;
      if (total >= 80.0) {
        const spacingMeters = 110.0;
        for (var d = spacingMeters * 0.6;
            d < total - spacingMeters * 0.4;
            d += spacingMeters) {
          final pos = _pointAtDistance(pts, cumulative, d);
          final ahead = _pointAtDistance(
            pts,
            cumulative,
            math.min(total, d + 12.0),
          );
          final angle = _bearingRadians(pos, ahead);
          markers.add(
            Marker(
              point: pos,
              width: 18.0,
              height: 18.0,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: angle,
                  child: Container(
                    decoration: BoxDecoration(
                      color: route.isBlocked ? c.notPassable : routeIndigo,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.mapCasing, width: 1.5),
                    ),
                    child: Icon(
                      Icons.keyboard_arrow_up_rounded,
                      size: 12.0,
                      color: c.mapCasing,
                    ),
                  ),
                ),
              ),
            ),
          );
        }
      }
    }

    // Live blue GPS dot when Use My GPS is active.
    if (routeState.liveGpsPosition != null) {
      markers.add(
        Marker(
          point: routeState.liveGpsPosition!,
          width: 24.0,
          height: 24.0,
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                color: c.primary.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Container(
                width: 12.0,
                height: 12.0,
                decoration: BoxDecoration(
                  color: c.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.mapCasing, width: 2.0),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Start (A) pin.
    if (routeState.startPoint != null) {
      markers.add(
        Marker(
          point: routeState.startPoint!.pinPoint,
          width: 34.0,
          height: 34.0,
          child: const IgnorePointer(
            child: _RoutePinBadge(
              label: 'A',
              color: Color(0xFF0F766E),
            ),
          ),
        ),
      );
    }

    // Destination (B) pin.
    if (routeState.destinationPoint != null) {
      markers.add(
        Marker(
          point: routeState.destinationPoint!.pinPoint,
          width: 34.0,
          height: 34.0,
          child: const IgnorePointer(
            child: _RoutePinBadge(
              label: 'B',
              color: Color(0xFF312E81),
            ),
          ),
        ),
      );
    }

    return markers;
  }

  double _bearingRadians(LatLng from, LatLng to) {
    final cosLat = math.cos(from.latitude * math.pi / 180.0);
    final dx = (to.longitude - from.longitude) * cosLat;
    final dy = to.latitude - from.latitude;
    // Icons.keyboard_arrow_up_rounded points north (0 rad).
    return math.atan2(dx, dy);
  }

  Widget _buildRecenterButton(DaloyColors c, bool isDark) {
    return FloatingActionButton.small(
      backgroundColor: c.primaryContainer,
      foregroundColor: c.onPrimaryContainer,
      elevation: isDark ? 0.0 : 2.0,
      highlightElevation: isDark ? 0.0 : 4.0,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(
        borderRadius: AppSizes.fabBorderRadius,
        side: isDark
            ? BorderSide(color: c.outlineVariant.withValues(alpha: 0.6))
            : BorderSide.none,
      ),
      onPressed: _recenterOverview,
      tooltip: 'Recenter Map',
      child: const Icon(Icons.my_location_rounded, size: 20.0),
    );
  }

  Widget _buildCardActionControls(
    bool isDockExpandedOverride,
    DaloyColors c,
    bool isDark,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildRecenterButton(c, isDark),
        const SizedBox(width: 10.0),
        CollapsedDockButton(
          isExpanded: isDockExpandedOverride,
          onTap: () => ref.read(dockExpandedOverrideProvider.notifier).state =
              !isDockExpandedOverride,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final isDark = context.isDarkMode;
    final stationsAsync = ref.watch(stationsProvider);
    final selectedStationId = ref.watch(selectedStationIdProvider);
    final routeState = ref.watch(routeControllerProvider);
    final isDockExpandedOverride = ref.watch(dockExpandedOverrideProvider);
    final isStationSheetOpen = ref.watch(isStationSheetOpenProvider);

    ref.listen<AsyncValue<bool>>(connectivityProvider, (previous, next) {
      final wasOffline = previous?.asData?.value == false;
      final isNowOnline = next.asData?.value == true;
      if (wasOffline && isNowOnline && !_tileResetController.isClosed) {
        _tileResetController.add(null);
      }
    });

    ref.listen<RouteState>(routeControllerProvider, (previous, next) {
      if (!next.isPanelVisible &&
          next.feedbackMessage != null &&
          next.feedbackVersion != (previous?.feedbackVersion ?? 0)) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(next.feedbackMessage!),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
      }
    });

    final stations = stationsAsync.asData?.value ?? const <MonitoringStation>[];
    // Placeholder (0,0) points are never plotted as real locations.
    final mappedStations = stations
        .where((station) => station.hasSurveyedLocation)
        .toList(growable: false);
    final activeStation = selectedStationId == null
        ? null
        : stations.where((s) => s.id == selectedStationId).firstOrNull;
    final showStationCard =
        activeStation != null && !routeState.isPanelVisible;

    if (showStationCard != isStationSheetOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(isStationSheetOpenProvider.notifier).state = showStationCard;
      });
    }

    // React to changes in selectedStationId so that:
    // - Clicking a card from Home focuses that station every time.
    // - Tapping Map in the navbar (clears selection) recenters to show all nodes.
    if (selectedStationId != _lastSelectedStationId) {
      _lastSelectedStationId = selectedStationId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (selectedStationId != null) {
          _skipNextRecenterOnDeselect = false;
          final station =
              stations.where((s) => s.id == selectedStationId).firstOrNull;
          if (station != null) {
            _focusStation(station);
          }
        } else {
          if (_skipNextRecenterOnDeselect) {
            _skipNextRecenterOnDeselect = false;
          } else {
            _recenterOverview();
          }
        }
      });
    }

    final hasDashedSegments = mappedStations.any(
      (s) =>
          s.freshness != DataFreshness.current || s.displayedCondition == null,
    );
    if (hasDashedSegments && !_dashAnimationController.isAnimating) {
      _dashAnimationController.repeat();
    } else if (!hasDashedSegments && _dashAnimationController.isAnimating) {
      _dashAnimationController.stop();
    }

    final mediaPadding = MediaQuery.paddingOf(context);
    final topSafe = mediaPadding.top;
    final bottomSafe = mediaPadding.bottom;
    final dockClearance = FloatingIslandDock.totalBottomClearance(context);
    final hasBottomCard = routeState.isPanelVisible || showStationCard;

    return Scaffold(
      body: Stack(
        children: [
              // --- Interactive OpenStreetMap Viewport ---
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: selectedStationId != null
                      ? _getStationCoordinates(stations, selectedStationId)
                      : _sibacanCenter,
                  initialZoom: selectedStationId != null ? _focusedZoom : _defaultZoom,
                  minZoom: 9.0,
                  maxZoom: 18.0,
                  onMapReady: () {
                    _isMapReady = true;
                    _scheduleOverviewFit();
                  },
                  onTap: (_, latLng) {
                    if (selectedStationId != null) {
                      _skipNextRecenterOnDeselect = true;
                      ref.read(selectedStationIdProvider.notifier).state = null;
                      ref.read(isStationSheetOpenProvider.notifier).state =
                          false;
                    }
                    ref
                        .read(routeControllerProvider.notifier)
                        .handleMapTap(latLng);
                  },
                ),
                children: [
                  // 1. CARTO Voyager (light) / Dark Matter (dark) Base Tiles
                  //    (bundled Balanga z11-z15 + Sibacan z16-z17, disk-cached fallback)
                  TileLayer(
                    urlTemplate: Env.cartoTileUrl(isDark: isDark),
                    userAgentPackageName: 'com.daloy.floodmonitoring',
                    tileProvider: _ensureTileProvider(isDark),
                    tileDisplay: const TileDisplay.instantaneous(),
                    evictErrorTileStrategy:
                        EvictErrorTileStrategy.notVisibleRespectMargin,
                    reset: _tileResetController.stream,
                  ),
                  // 2. Barangay context remains visible under road overlays.
                  PolygonLayer(
                    polygons: <Polygon<Object>>[
                      if (_sibacanPolygon.isNotEmpty)
                        Polygon(
                          points: _sibacanPolygon,
                          color: c.primary.withValues(alpha: 0.07),
                          borderColor: c.primary.withValues(alpha: 0.72),
                          borderStrokeWidth: 2.2,
                          pattern: StrokePattern.dashed(segments: const [8, 6]),
                        ),
                    ],
                  ),
                  // 3a. Outside-Sibacan connecting roads — muted slate outline to distinguish from Sibacan
                  if (_outsideSibacanRoadPolylines.isNotEmpty) ...[
                    PolylineLayer(
                      polylines: _outsideSibacanRoadPolylines.map((points) {
                        return Polyline(
                          points: points,
                          strokeWidth: 5.5,
                          color: c.mapCasing.withValues(alpha: 0.85),
                          strokeCap: StrokeCap.round,
                        );
                      }).toList(),
                    ),
                    PolylineLayer(
                      polylines: _outsideSibacanRoadPolylines.map((points) {
                        return Polyline(
                          points: points,
                          strokeWidth: 3.4,
                          color: c.mapMutedRoad.withValues(alpha: 0.85),
                          strokeCap: StrokeCap.round,
                        );
                      }).toList(),
                    ),
                  ],
                  // 3b. Private/service roads inside Sibacan (e.g. Eternal Shrine) — dotted gray
                  if (_privateRoadPolylines.isNotEmpty) ...[
                    PolylineLayer(
                      polylines: _privateRoadPolylines.map((points) {
                        return Polyline(
                          points: points,
                          strokeWidth: 4.4,
                          color: c.mapCasing.withValues(alpha: 0.82),
                          strokeCap: StrokeCap.round,
                          pattern: const StrokePattern.dotted(spacingFactor: 1.9),
                        );
                      }).toList(),
                    ),
                    PolylineLayer(
                      polylines: _privateRoadPolylines.map((points) {
                        return Polyline(
                          points: points,
                          strokeWidth: 2.6,
                          color: c.textMuted.withValues(alpha: 0.92),
                          strokeCap: StrokeCap.round,
                          pattern: const StrokePattern.dotted(spacingFactor: 1.9),
                        );
                      }).toList(),
                    ),
                  ],
                  // 3c. Inside-Sibacan public roads — primary blue with theme casing
                  PolylineLayer(
                    polylines: _insideSibacanRoadPolylines.map((points) {
                      return Polyline(
                        points: points,
                        strokeWidth: 7.0,
                        color: c.mapCasing.withValues(alpha: 0.9),
                        strokeCap: StrokeCap.round,
                      );
                    }).toList(),
                  ),
                  PolylineLayer(
                    polylines: _insideSibacanRoadPolylines.map((points) {
                      return Polyline(
                        points: points,
                        strokeWidth: 4.5,
                        color: c.primary.withValues(alpha: 0.92),
                        strokeCap: StrokeCap.round,
                      );
                    }).toList(),
                  ),
                  // 3b. Active flood-aware route polyline (above base roads, below status segments)
                  if (routeState.activeRoute != null)
                    PolylineLayer(
                      polylines: _buildRoutePolylines(
                        routeState.activeRoute!,
                        c,
                        isDark,
                      ),
                    ),
                  // 4. Status segments — solid or animated dashed by freshness
                  AnimatedBuilder(
                    animation: _dashAnimationController,
                    builder: (context, _) => PolylineLayer(
                      polylines: _buildStatusSegments(mappedStations, c),
                    ),
                  ),
                  // 4b. Route directional chevrons, Start/Destination pins, and live GPS dot
                  if (routeState.isPanelVisible)
                    MarkerLayer(
                      markers: _buildRouteMarkers(routeState, c, isDark),
                    ),
                  // 5. Sensor node markers (interactive, topmost)
                  MarkerLayer(
                    markers: mappedStations.map((station) {
                      final isSelected = station.id == selectedStationId;
                      return Marker(
                        point: LatLng(station.latitude, station.longitude),
                        width: 56.0,
                        height: 56.0,
                        child: AnimatedDangerMarker(
                          condition: station.displayedCondition,
                          isSelected: isSelected,
                          onTap: () {
                            if (routeState.isPanelVisible) {
                              ref
                                  .read(routeControllerProvider.notifier)
                                  .clearRoute();
                            }
                            ref
                                .read(selectedStationIdProvider.notifier)
                                .state = station.id;
                            ref
                                .read(isStationSheetOpenProvider.notifier)
                                .state = true;
                            _focusStation(station);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),

              Positioned(
                top: topSafe + 72.0,
                left: AppSizes.screenMargin,
                right: AppSizes.screenMargin,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.secondaryContainer,
                        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Text(
                          'Sibacan Road · Balanga City',
                          style: AppTypography.labelSmall.copyWith(
                            color: c.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6.0),
                    const OfflineBanner(compact: true),
                    if (stationsAsync.isLoading) ...[
                      const SizedBox(height: 6.0),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.surfaceHigh.withValues(alpha: 0.92),
                          borderRadius:
                              BorderRadius.circular(AppSizes.radiusPill),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.0,
                            vertical: 5.0,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 12.0,
                                height: 12.0,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.0,
                                  color: c.primary,
                                ),
                              ),
                              const SizedBox(width: 6.0),
                              Text(
                                'Syncing sensors…',
                                style: AppTypography.labelSmall.copyWith(
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (stationsAsync.hasError && !hasBottomCard)
                Positioned(
                  left: AppSizes.screenMargin,
                  right: AppSizes.screenMargin,
                  bottom: dockClearance + 68.0,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.spaceMd,
                        vertical: AppSizes.spaceSm,
                      ),
                      child: Text(
                        'Sensor sync unavailable: ${stationsAsync.error}',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium.copyWith(
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                )
              else if (!stationsAsync.isLoading &&
                  mappedStations.isEmpty &&
                  !hasBottomCard)
                Positioned(
                  left: AppSizes.screenMargin,
                  right: AppSizes.screenMargin,
                  bottom: dockClearance + 68.0,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.spaceMd,
                        vertical: AppSizes.spaceSm,
                      ),
                      child: Text(
                        AppStrings.noSurveyedLocations,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium.copyWith(
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),

              // --- Floating Search Bar (Top of Map) ---
              Positioned(
                left: AppSizes.screenMargin,
                right: AppSizes.screenMargin,
                top: topSafe + 12.0,
                child: FloatingSurface(
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                  child: Material(
                    type: MaterialType.transparency,
                    borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      onTap: () => context.push('/search'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.spaceMd,
                          vertical: AppSizes.spaceSm + 2.0,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Compact DALOY logo icon badge
                            Container(
                              width: 30.0,
                              height: 30.0,
                              decoration: BoxDecoration(
                                color: c.primaryContainer,
                                borderRadius: BorderRadius.circular(10.0),
                              ),
                              child: Center(
                                child: Icon(
                                  Icons.water_drop_rounded,
                                  color: c.onPrimaryContainer,
                                  size: 16.0,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSizes.spaceSm),
                            Expanded(
                              child: Text(
                                AppStrings.searchPlaceholder,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: c.onSurfaceVariant,
                                  fontSize: 13.0,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSizes.spaceXs),
                            Icon(
                              Icons.search_rounded,
                              color: c.textMuted,
                              size: 18.0,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // --- Floating Recenter Button (bottom-right when no bottom card is active) ---
              if (!hasBottomCard)
                Positioned(
                  right: AppSizes.screenMargin,
                  bottom: dockClearance + 14.0,
                  child: _buildRecenterButton(c, isDark),
                ),

              // --- Road Network Status Legend Badge (hidden while a bottom card is visible) ---
              if (!hasBottomCard)
                Positioned(
                  left: AppSizes.screenMargin,
                  bottom: dockClearance + 34.0,
                  child: const RoadLegendBadge(),
                ),

              // --- Active Station / Route Card + Inline Controls (Animated Slide) ---
              Positioned(
                left: 12.0,
                right: 12.0,
                bottom: bottomSafe + 28.0,
                child: IgnorePointer(
                  ignoring: !hasBottomCard,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    reverseDuration: const Duration(milliseconds: 200),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        ...previousChildren,
                        ?currentChild,
                      ],
                    ),
                    transitionBuilder: (child, animation) => SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 1.0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: FadeTransition(
                        opacity: animation,
                        child: child,
                      ),
                    ),
                    child: routeState.isPanelVisible
                        ? Column(
                            key: const ValueKey('route-card'),
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  right: 4.0,
                                  bottom: 10.0,
                                ),
                                child: _buildCardActionControls(
                                  isDockExpandedOverride,
                                  c,
                                  isDark,
                                ),
                              ),
                              RouteSummaryCard(
                                routeState: routeState,
                                onUseGps: () => ref
                                    .read(routeControllerProvider.notifier)
                                    .enableGpsStart(),
                                onDisableGps: () => ref
                                    .read(routeControllerProvider.notifier)
                                    .disableGps(),
                                onSelectStart: () => ref
                                    .read(routeControllerProvider.notifier)
                                    .selectStartSlot(),
                                onSelectDestination: () => ref
                                    .read(routeControllerProvider.notifier)
                                    .selectDestinationSlot(),
                                onSwap: () => ref
                                    .read(routeControllerProvider.notifier)
                                    .swapEndpoints(),
                                onClear: () => ref
                                    .read(routeControllerProvider.notifier)
                                    .clearRoute(),
                              ),
                            ],
                          )
                        : showStationCard
                            ? Column(
                                key: const ValueKey('station-card'),
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: 4.0,
                                      bottom: 10.0,
                                    ),
                                    child: _buildCardActionControls(
                                      isDockExpandedOverride,
                                      c,
                                      isDark,
                                    ),
                                  ),
                                  StationBottomSheet(
                                    station: activeStation,
                                    onClose: () {
                                      _skipNextRecenterOnDeselect = true;
                                      ref
                                          .read(selectedStationIdProvider
                                              .notifier)
                                          .state = null;
                                      ref
                                          .read(isStationSheetOpenProvider
                                              .notifier)
                                          .state = false;
                                    },
                                  ),
                                ],
                              )
                            : const SizedBox.shrink(
                                key: ValueKey('no-bottom-card'),
                              ),
                  ),
                ),
              ),

              // --- CARTO / OSM Attribution in bottom left corner ---
              Positioned(
                left: hasBottomCard ? 8.0 : AppSizes.screenMargin,
                bottom: hasBottomCard
                    ? bottomSafe + 6.0
                    : dockClearance + 10.0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6.0,
                    vertical: 2.0,
                  ),
                  decoration: BoxDecoration(
                    color: c.surfaceHigh.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                  child: Text(
                    '© OpenStreetMap · CARTO',
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 9.0,
                      color: c.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
    );
  }

  LatLng _getStationCoordinates(List<MonitoringStation> stations, String id) {
    final station = stations.where((s) => s.id == id).firstOrNull;
    if (station != null && station.hasSurveyedLocation) {
      return LatLng(station.latitude, station.longitude);
    }
    return _sibacanCenter;
  }
}

class _RoutePinBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _RoutePinBadge({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: c.mapCasing, width: 2.5),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: c.overlayShadow,
                  blurRadius: 6.0,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13.0,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
