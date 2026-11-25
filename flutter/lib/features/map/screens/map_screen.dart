import 'dart:convert';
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

/// Interactive Map screen displaying all monitored roadway flood sensors.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final MapController _mapController = MapController();
  static const LatLng _sibacanCenter = LatLng(14.6896, 120.5464);
  static const double _defaultZoom = 16.0;
  static const double _focusedZoom = 17.0;

  String? _lastSelectedStationId;
  List<LatLng> _sibacanPolygon = [];

  @override
  void initState() {
    super.initState();
    _loadSibacanBoundary();
  }

  Future<void> _loadSibacanBoundary() async {
    final String geojsonString = await rootBundle.loadString('assets/sibacan_boundary.geojson');
    final Map<String, dynamic> geojson = jsonDecode(geojsonString);
    final List<dynamic> features = geojson['features'];

    for (final feature in features) {
      final geometry = feature['geometry'];
      if (geometry['type'] == 'Polygon') {
        final coordinates = geometry['coordinates'][0] as List<dynamic>;
        _sibacanPolygon = coordinates.map((coord) {
          // GeoJSON is [longitude, latitude]; LatLng is (latitude, longitude)
          return LatLng(coord[1] as double, coord[0] as double);
        }).toList();
        break;
      }
    }
    setState(() {});
  }

  void _recenterOverview() {
    _mapController.move(_sibacanCenter, _defaultZoom);
    // Reset map bearing/rotation to normal north-up view.
    _mapController.rotate(0);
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
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.daloy.floodmonitoring',
                  ),
                  PolygonLayer(
                    polygons: <Polygon<Object>>[
                      Polygon(
                        points: _sibacanPolygon,
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderColor: AppColors.primary,
                        borderStrokeWidth: 2.0,
                      ),
                    ],
                  ),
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
                            ref.read(selectedStationIdProvider.notifier).state = station.id;
                            _focusStation(station);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ],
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
