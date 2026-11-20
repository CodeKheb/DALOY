import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../config/app_colors.dart';
import '../../config/app_sizes.dart';
import '../models/monitoring_station.dart';

/// Lightweight, touch-disabled OpenStreetMap preview widget for Station Cards.
class StationMiniMap extends StatelessWidget {
  final MonitoringStation station;
  final double height;
  final bool showOverlay;

  const StationMiniMap({
    super.key,
    required this.station,
    this.height = AppSizes.miniMapHeight,
    this.showOverlay = true,
  });

  @override
  Widget build(BuildContext context) {
    final location = LatLng(station.latitude, station.longitude);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          border: Border.all(color: AppColors.cardBorder, width: 1.0),
        ),
        child: Stack(
          children: [
            // Touch disabled map so entire card remains smoothly clickable
            IgnorePointer(
              ignoring: true,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: location,
                  initialZoom: 14.2,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.daloy.floodmonitoring',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: location,
                        width: 32.0,
                        height: 32.0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: station.roadCondition.color,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.0),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 4.0,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            station.roadCondition.icon,
                            color: Colors.white,
                            size: 16.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Top-right "Live Sensor" subtle badge (shown only when showOverlay is true)
            if (showOverlay)
              Positioned(
                top: 8.0,
                right: 8.0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 3.0),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(6.0),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4.0,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6.0,
                        height: 6.0,
                        decoration: BoxDecoration(
                          color: station.freshness.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4.0),
                      Text(
                        'Sensor Node',
                        style: TextStyle(
                          fontSize: 10.0,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}