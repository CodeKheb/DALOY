import 'package:flutter/material.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/widgets/freshness_badge.dart';
import '../../../core/widgets/road_condition_badge.dart';
import '../../../core/widgets/station_mini_map.dart';

/// Stacked Map Hero station card for the Home dashboard.
class StationCard extends StatelessWidget {
  final MonitoringStation station;
  final VoidCallback onTap;

  const StationCard({
    super.key,
    required this.station,
    required this.onTap,
  });

  IconData _trendIcon(String trend) {
    switch (trend.toLowerCase()) {
      case 'rising':
        return Icons.trending_up_rounded;
      case 'receding':
        return Icons.trending_down_rounded;
      default:
        return Icons.trending_flat_rounded;
    }
  }

  Color _trendColor(String trend) {
    switch (trend.toLowerCase()) {
      case 'rising':
        return AppColors.notPassable;
      case 'receding':
        return AppColors.safe;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSizes.cardBorderRadius,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Header Row: Name & Status Badge ---
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          station.name,
                          style: AppTypography.headlineMedium,
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          station.municipality,
                          style: AppTypography.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSizes.spaceSm),
                  RoadConditionBadge(
                    condition: station.roadCondition,
                    freshness: station.freshness,
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.spaceSm),

              // --- Freshness Timestamp ---
              FreshnessBadge(
                freshness: station.freshness,
                lastUpdated: station.lastUpdated,
              ),
              const SizedBox(height: AppSizes.spaceMd),

              // --- Full-Width Mini-Map Preview (Stacked Map Hero) ---
              StationMiniMap(station: station),
              const SizedBox(height: AppSizes.spaceMd),

              // --- Stale Safety Notice Banner (Strict Safety Rule) ---
              if (station.isStaleSafeReading) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                  decoration: BoxDecoration(
                    color: AppColors.cautionContainer,
                    borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                    border: Border.all(color: AppColors.cautionBorder, width: 1.0),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 16.0, color: AppColors.caution),
                      const SizedBox(width: AppSizes.spaceSm),
                      Expanded(
                        child: Text(
                          AppStrings.staleWarningBanner,
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.caution,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.spaceMd),
              ],

              // --- Bottom Telemetry & Advisory Footer ---
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: Water Level Readout + Trend
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        station.formattedWaterLevel,
                        style: AppTypography.telemetryLarge,
                      ),
                      const SizedBox(width: AppSizes.spaceSm),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _trendIcon(station.trend),
                            size: 16.0,
                            color: _trendColor(station.trend),
                          ),
                          const SizedBox(width: 3.0),
                          Text(
                            station.trend,
                            style: AppTypography.labelSmall.copyWith(
                              color: _trendColor(station.trend),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 3.0),
                  // Row 2: Alert Level (waterStage) — its own line
                  Text(
                    station.waterStage,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSizes.spaceXs),
                  // Row 3: Passable description + Live Map CTA on the same line
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        station.roadCondition.description,
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      // Right: Tap CTA prompt
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Live Map',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 2.0),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18.0,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
