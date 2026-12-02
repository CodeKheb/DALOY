import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../config/app_colors.dart';
import '../../config/app_sizes.dart';
import '../../config/app_strings.dart';
import '../../config/app_typography.dart';
import '../../config/env.dart';
import '../../features/map/data/hybrid_basemap_tile_provider.dart';
import '../models/monitoring_station.dart';

/// Lightweight, touch-disabled CARTO Voyager / Dark Matter preview widget for Station Cards.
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
    final c = context.daloyColors;
    final isDark = context.isDarkMode;

    // `0,0` is a placeholder: never render map tiles or a marker there.
    if (!station.hasSurveyedLocation) {
      return Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: c.surfaceHigh,
          borderRadius: AppSizes.stripBorderRadius,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_off_outlined,
              color: c.textMuted,
              size: 20.0,
            ),
            const SizedBox(height: 4.0),
            Text(
              AppStrings.locationNotSurveyed,
              style: AppTypography.labelSmall.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    final location = LatLng(station.latitude, station.longitude);
    final markerColor =
        station.displayedCondition?.colorFor(c) ?? c.unavailable;
    final markerIcon =
        station.displayedCondition?.icon ?? Icons.cloud_off_rounded;

    return ClipRRect(
      borderRadius: AppSizes.stripBorderRadius,
      child: Container(
        height: height,
        width: double.infinity,
        color: c.surfaceHigh,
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
                    urlTemplate: Env.cartoTileUrl(isDark: isDark),
                    userAgentPackageName: 'com.daloy.floodmonitoring',
                    tileProvider: HybridBasemapTileProvider(isDark: isDark),
                    tileDisplay: const TileDisplay.instantaneous(),
                    evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: location,
                        width: 32.0,
                        height: 32.0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: markerColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: c.mapCasing, width: 2.0),
                            boxShadow: isDark
                                ? const []
                                : [
                                    BoxShadow(
                                      color: c.overlayShadow,
                                      blurRadius: 4.0,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                          ),
                          child: Icon(
                            markerIcon,
                            color: c.mapCasing,
                            size: 16.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Top-right "Sensor Node" subtle badge (shown only when showOverlay is true)
            if (showOverlay)
              Positioned(
                top: 8.0,
                right: 8.0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7.0,
                    vertical: 3.0,
                  ),
                  decoration: BoxDecoration(
                    color: c.surfaceHigh.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(6.0),
                    border: isDark
                        ? Border.all(
                            color: c.outlineVariant.withValues(alpha: 0.6),
                          )
                        : null,
                    boxShadow: isDark
                        ? const []
                        : [
                            BoxShadow(
                              color: c.overlayShadow,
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
                          color: station.freshness.colorFor(c),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4.0),
                      Text(
                        'Sensor Node',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 10.0,
                          fontWeight: FontWeight.w600,
                          color: c.onSurface,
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
