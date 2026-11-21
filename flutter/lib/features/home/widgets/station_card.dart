import 'package:flutter/material.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/widgets/station_mini_map.dart';

/// Linear Minimalist Card per DESIGN.md §7.3.
/// Zero Top-Right Clutter, Zero Capsules, Zero Emojis.
/// - Line 1: Station name (Inter Bold, headlineMedium, 20sp)
/// - Line 2: Municipality (bodyMedium, Inter Regular)
/// - Line 3: Passability guidance (plain colored text, no background)
/// - Line 4: Mini-map preview (~120dp rounded) ABOVE water level, no overlay tags
/// - Line 5: Bottom-left water level + trend | Bottom-right timestamp (stale-aware)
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

  /// Builds the passability guidance text (Line 3) — plain colored text, NO pill background, border, or emoji
  Widget _buildPassabilityGuidance() {
    final condition = station.displayedCondition;
    final isStale = station.freshness.isStale;
    final isStaleSafe = station.isStaleSafeReading;
    final color = condition == null
        ? AppColors.unavailable
        : (isStale || isStaleSafe)
            ? condition.color.withValues(alpha: 0.5) // desaturated for stale
            : condition.color;
    final text = condition?.description ?? AppStrings.conditionUnavailableDesc;

    return Text(
      text,
      style: AppTypography.bodyMedium.copyWith(
        color: color,
        fontWeight: FontWeight.w500,
        fontSize: 13.0,
      ),
    );
  }

  /// Builds the bottom-right timestamp (Line 5 right side) — stale-aware
  Widget _buildTimestamp() {
    final isStale = station.freshness.isStale;
    final lastUpdated = station.lastUpdated;
    if (lastUpdated == null) {
      return Text(
        AppStrings.noReadingYet,
        style: AppTypography.labelSmall.copyWith(
          color: AppColors.unavailable,
          fontSize: 11.0,
        ),
      );
    }
    final diff = DateTime.now().difference(lastUpdated);

    String timeStr;
    if (diff.inMinutes < 1) {
      timeStr = 'Just now';
    } else if (diff.inMinutes < 60) {
      timeStr = '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      timeStr = '${diff.inHours}h ${diff.inMinutes % 60}m ago';
    } else {
      timeStr = '${diff.inDays}d ago';
    }

    if (isStale) {
      timeStr = '$timeStr (Stale)';
    }

    return Text(
      timeStr,
      style: AppTypography.labelSmall.copyWith(
        color: isStale ? AppColors.caution : AppColors.textSecondary,
        fontSize: 11.0,
        fontWeight: isStale ? FontWeight.w600 : FontWeight.w400,
      ),
    );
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
              // --- Line 1: Station Name (Inter Bold, headlineMedium, 20sp) ---
              Text(
                station.name,
                style: AppTypography.headlineMedium.copyWith(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.bold,
                  fontSize: 20.0,
                ),
              ),
              const SizedBox(height: 2.0),
              // --- Line 2: Municipality (bodyMedium, Inter Regular) ---
              Text(
                station.municipality.isEmpty
                    ? AppStrings.locationDetailsUnconfirmed
                    : station.municipality,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(height: AppSizes.spaceSm),
              // --- Line 3: Passability Guidance — plain colored text, NO pill background ---
              _buildPassabilityGuidance(),
              const SizedBox(height: AppSizes.spaceMd),
              // --- Line 4: Mini-Map Preview (ABOVE water level, clean, no overlay) ---
              StationMiniMap(
                station: station,
                height: AppSizes.miniMapHeight,
                showOverlay: false,
              ),
              const SizedBox(height: AppSizes.spaceMd),
              // --- Line 5: Telemetry Footer ---
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Bottom-Left: Water Level + Trend (no unicode arrow emojis)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            station.formattedWaterLevel,
                            style: AppTypography.telemetryLarge.copyWith(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.bold,
                            ),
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
                                style: AppTypography.labelMedium.copyWith(
                                  color: _trendColor(station.trend),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.0,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Bottom-Right: Timestamp (stale-aware)
                  _buildTimestamp(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
