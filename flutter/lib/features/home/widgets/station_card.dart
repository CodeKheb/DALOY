import 'package:flutter/material.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/widgets/station_mini_map.dart';

/// Linear Minimalist Card per DESIGN.md §7.3.
/// - Line 1: Station name (Inter Bold, headlineMedium, 20sp) — nothing in top-right
/// - Line 2: Municipality (bodyMedium, Inter Regular)
/// - Line 3: Passability guidance — plain colored text WITHOUT pill background
/// - Line 4: Mini-map preview ABOVE the water level
/// - Line 5: Bottom-left water level + trend | Bottom-right timestamp (stale-aware)
/// - Strict stale rule: desaturated passability text + timestamp reads "⚠️ 3h ago (Stale)"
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

  /// Builds the passability guidance text (Line 3) — plain colored text, no background
  Widget _buildPassabilityGuidance() {
    final isStale = station.freshness.isStale;
    final isStaleSafe = station.isStaleSafeReading;
    final color = (isStale || isStaleSafe)
        ? station.roadCondition.color.withValues(alpha: 0.5) // desaturated for stale
        : station.roadCondition.color;
    final text = station.roadCondition.description;

    return Text(
      text,
      style: AppTypography.bodyMedium.copyWith(
        color: color,
        fontWeight: FontWeight.w500,
        fontSize: 13.0,
      ),
    );
  }

  /// Builds the bottom-right timestamp (Line 5 right side)
  Widget _buildTimestamp() {
    final isStale = station.freshness.isStale;
    final diff = DateTime.now().difference(station.lastUpdated);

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
      timeStr = '⚠️ $timeStr (Stale)';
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
    final isStale = station.freshness.isStale;
    final isStaleSafe = station.isStaleSafeReading;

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
              // --- Line 1: Station Name (Inter Bold) — full width, nothing in top-right ---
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
                station.municipality,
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
              // --- Stale Safety Notice Banner (Strict Safety Rule) ---
              if (isStaleSafe) ...[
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
              // --- Line 5: Telemetry Footer ---
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Bottom-Left: Water Level + Trend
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