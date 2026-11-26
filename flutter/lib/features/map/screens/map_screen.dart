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
import '../../../core/models/monitoring_station.dart';
import '../../../core/widgets/animated_danger_marker.dart';
import '../../../data/repositories/station_repository.dart';
import '../widgets/station_bottom_sheet.dart';
import '../../../core/models/data_freshness.dart';
import '../widgets/road_legend_badge.dart';

/// Interactive Map screen displaying all monitored roadway flood sensors.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  static const LatLng _sibacanCenter = LatLng(14.6910, 120.5465);
  static const double _defaultZoom = 15.0;
  static const double _focusedZoom = 17.0;

  String? _lastSelectedStationId;
  bool _isMapReady = false;
  List<LatLng> _sibacanPolygon = [];
  List<List<LatLng>> _roadPolylines = [];
  late final AnimationController _dashAnimationController;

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
    _dashAnimationController.dispose();
    super.dispose();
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
      final List<List<LatLng>> parsedPolylines = [];

      for (final feature in features) {
        final geometry = feature['geometry'] as Map<String, dynamic>?;
        if (geometry == null) continue;
        final type = geometry['type'] as String?;

        if (type == 'LineString') {
          final coordinates = geometry['coordinates'] as List<dynamic>;
          parsedPolylines.add(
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
            parsedPolylines.add(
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

      if (mounted) {
        setState(() {
          _roadPolylines = parsedPolylines;
        });
        _scheduleOverviewFit();
      }
    } catch (e, stack) {
      debugPrint('Error loading sibacan_roads.geojson: $e\n$stack');
    }
  }

  void _recenterOverview() {
    if (_sibacanPolygon.isNotEmpty && _roadPolylines.isNotEmpty) {
      _fitOverviewTo([
        ..._sibacanPolygon,
        ..._roadPolylines.expand((line) => line),
      ]);
    } else {
      _mapController.move(_sibacanCenter, _defaultZoom);
      _mapController.rotate(0);
    }
  }

  void _focusStation(MonitoringStation station) {
    // Dismiss any open bottom sheet so station sheets don't stack when
    // clicking a new card from Home.
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    // A placeholder (0,0) point has no real location to focus on.
    if (station.hasSurveyedLocation) {
      final target = LatLng(station.latitude, station.longitude);
      _mapController.move(target, _focusedZoom);
    } else {
      _recenterOverview();
    }
    StationBottomSheet.show(context, station);
  }

  /// Builds status polylines for all surveyed stations, following the closest
  /// bundled road geometry instead of imposing a fixed north-south direction.
  ///
  /// Stations with current, known conditions get a solid color segment.
  /// Stations with stale or unavailable data get an animated grey dashed segment.
  /// Placeholder (0,0) coordinates are never rendered.
  List<Polyline> _buildStatusSegments(List<MonitoringStation> mappedStations) {
    final polylines = <Polyline>[];

    for (final station in mappedStations) {
      if (!station.hasSurveyedLocation) continue;

      final roadSegment = _roadSegmentNear(station, halfLengthMeters: 85);
      if (roadSegment.length < 2) continue;

      final isStaleOrUnavailable =
          station.freshness != DataFreshness.current ||
              station.displayedCondition == null;

      if (isStaleOrUnavailable) {
        // White backing prevents the blue road line from bleeding through dash gaps.
        polylines.add(
          Polyline(
            points: roadSegment,
            strokeWidth: 7.0,
            color: Colors.white.withValues(alpha: 0.92),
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
                color: AppColors.unavailable,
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
            color: station.displayedCondition!.color,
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
    if (!_isMapReady || _sibacanPolygon.isEmpty || _roadPolylines.isEmpty) return;
    if (ref.read(selectedStationIdProvider) != null) return;

    final scopePoints = <LatLng>[
      ..._sibacanPolygon,
      ..._roadPolylines.expand((line) => line),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isMapReady || ref.read(selectedStationIdProvider) != null) {
        return;
      }
      _fitOverviewTo(scopePoints);
    });
  }

  void _fitOverviewTo(List<LatLng> points) {
    if (!_isMapReady || points.isEmpty) return;
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.fromLTRB(44, 132, 44, 96),
      ),
    );
    _mapController.rotate(0);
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
        setState(() => _sibacanPolygon = polygon);
        _scheduleOverviewFit();
        return;
      }
    } catch (error, stackTrace) {
      debugPrint('Error loading sibacan_boundary.geojson: $error\n$stackTrace');
    }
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

  @override
  Widget build(BuildContext context) {
    final stationsAsync = ref.watch(stationsProvider);
    final selectedStationId = ref.watch(selectedStationIdProvider);

    return Scaffold(
      body: stationsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, stack) => Center(
          child: Text('Map Error: $err'),
        ),
        data: (stations) {
          // Placeholder (0,0) points are never plotted as real locations.
          final mappedStations = stations
              .where((station) => station.hasSurveyedLocation)
              .toList(growable: false);

          // React to changes in selectedStationId so that:
          // - Clicking a card from Home focuses that station every time.
          // - Tapping Map in the navbar (clears selection) recenters to show all nodes.
          if (selectedStationId != _lastSelectedStationId) {
            _lastSelectedStationId = selectedStationId;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              if (selectedStationId != null) {
                final station = stations.where((s) => s.id == selectedStationId).firstOrNull;
                if (station != null) {
                  _focusStation(station);
                }
              } else {
                // Close any open modal bottom sheet before showing the overview.
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
                _recenterOverview();
              }
            });
          }

          final hasDashedSegments = mappedStations.any(
            (s) =>
                s.freshness != DataFreshness.current ||
                s.displayedCondition == null,
          );
          if (hasDashedSegments && !_dashAnimationController.isAnimating) {
            _dashAnimationController.repeat();
          } else if (!hasDashedSegments &&
              _dashAnimationController.isAnimating) {
            _dashAnimationController.stop();
          }

          return Stack(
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
                ),
                children: [
                  // 1. OSM Base Tiles
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.daloy.floodmonitoring',
                  ),
                  // 2. Barangay context remains visible under road overlays.
                  PolygonLayer(
                    polygons: <Polygon<Object>>[
                      if (_sibacanPolygon.isNotEmpty)
                        Polygon(
                          points: _sibacanPolygon,
                          color: AppColors.primary.withValues(alpha: 0.07),
                          borderColor: AppColors.primary.withValues(alpha: 0.72),
                          borderStrokeWidth: 2.2,
                          pattern: StrokePattern.dashed(segments: const [8, 6]),
                        ),
                    ],
                  ),
                  // 3. Road casing keeps the mapped line legible over tiles/boundary.
                  PolylineLayer(
                    polylines: _roadPolylines.map((points) {
                      return Polyline(
                        points: points,
                        strokeWidth: 7.0,
                        color: Colors.white.withValues(alpha: 0.9),
                        strokeCap: StrokeCap.round,
                      );
                    }).toList(),
                  ),
                  PolylineLayer(
                    polylines: _roadPolylines.map((points) {
                      return Polyline(
                        points: points,
                        strokeWidth: 4.5,
                        color: AppColors.primary.withValues(alpha: 0.92),
                        strokeCap: StrokeCap.round,
                      );
                    }).toList(),
                  ),
                  // 4. Status segments — solid or animated dashed by freshness
                  AnimatedBuilder(
                    animation: _dashAnimationController,
                    builder: (context, _) => PolylineLayer(
                      polylines: _buildStatusSegments(mappedStations),
                    ),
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
                            ref
                                .read(selectedStationIdProvider.notifier)
                                .state = station.id;
                            _focusStation(station);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),

              Positioned(
                top: 104.0,
                left: AppSizes.screenMargin,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: Text(
                      'Sibacan Road · Balanga City',
                      style: AppTypography.labelSmall.copyWith(color: AppColors.primary),
                    ),
                  ),
                ),
              ),

              if (mappedStations.isEmpty)
                Positioned(
                  left: AppSizes.screenMargin,
                  right: AppSizes.screenMargin,
                  bottom: 64.0,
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
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),

              // --- Floating Search Bar (Below Top App Bar) ---
              Positioned(
                left: AppSizes.screenMargin,
                right: AppSizes.screenMargin,
                top: AppSizes.spaceLg + 8.0,
                child: Card(
                  elevation: 2.0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                  ),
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
                          // Compact DALOY logo icon badge (without text)
                          Container(
                            width: 30.0,
                            height: 30.0,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [AppColors.primary, AppColors.primaryDark],
                              ),
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.water_drop_rounded,
                                color: Colors.white,
                                size: 16.0,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSizes.spaceSm),
                          Expanded(
                            child: Text(
                              AppStrings.searchPlaceholder,
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 13.0,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSizes.spaceXs),
                          const Icon(
                            Icons.search_rounded,
                            color: AppColors.textMuted,
                            size: 18.0,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // --- Floating Recenter Button (Bottom Right) ---
              Positioned(
                right: AppSizes.screenMargin,
                bottom: AppSizes.spaceXl,
                child: FloatingActionButton.small(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.primary,
                  elevation: 3.0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                    side: const BorderSide(color: AppColors.cardBorder, width: 1.0),
                  ),
                  onPressed: _recenterOverview,
                  tooltip: 'Recenter Map',
                  child: const Icon(Icons.my_location_rounded, size: 20.0),
                ),
              ),

              // --- Road Network Status Legend Badge ---
              const Positioned(
                left: 8.0,
                bottom: 36.0,
                child: RoadLegendBadge(),
              ),

              // --- OSM Attribution in bottom left corner ---
              Positioned(
                left: 8.0,
                bottom: 8.0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                  child: const Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 9.0, color: Colors.black54),
                  ),
                ),
              ),
            ],
          );
        },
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
