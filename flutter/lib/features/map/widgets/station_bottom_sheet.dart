import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/widgets/freshness_badge.dart';
import '../../../core/widgets/road_condition_badge.dart';
import '../../../data/repositories/station_repository.dart';

/// Modal Bottom Sheet displaying comprehensive station telemetry & passability details.
class StationBottomSheet extends ConsumerWidget {
  final MonitoringStation station;

  const StationBottomSheet({
    super.key,
    required this.station,
  });

  static Future<void> show(BuildContext context, MonitoringStation station) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StationBottomSheet(station: station),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSizes.sheetBorderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 16.0,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        left: AppSizes.screenMargin,
        right: AppSizes.screenMargin,
        top: 12.0,
        bottom: MediaQuery.of(context).padding.bottom + AppSizes.spaceLg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 38.0,
              height: 4.5,
              decoration: BoxDecoration(
                color: AppColors.cardBorder,
                borderRadius: BorderRadius.circular(2.5),
              ),
            ),
          ),
          const SizedBox(height: AppSizes.spaceMd),

          // Header: Station Name & Road Condition Badge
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
                      style: AppTypography.headlineMedium.copyWith(fontSize: 22.0),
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

          // Freshness timestamp
          FreshnessBadge(
            freshness: station.freshness,
            lastUpdated: station.lastUpdated,
          ),
          const SizedBox(height: AppSizes.spaceLg),

          // Stale Warning Banner (if applicable)
          if (station.isStaleSafeReading) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: AppColors.cautionContainer,
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                border: Border.all(color: AppColors.cautionBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: AppColors.caution, size: 20),
                  const SizedBox(width: AppSizes.spaceSm),
                  Expanded(
                    child: Text(
                      AppStrings.staleWarningBanner,
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.caution,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.spaceMd),
          ],

          // Telemetry Stats Row in a container
          Container(
            padding: const EdgeInsets.all(AppSizes.spaceMd),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetric(
                  label: 'Water Depth',
                  value: station.formattedWaterLevel,
                  color: station.roadCondition.color,
                ),
                Container(height: 36, width: 1, color: AppColors.cardBorder),
                _buildMetric(
                  label: 'Flood Stage',
                  value: station.waterStage,
                  color: AppColors.textPrimary,
                ),
                Container(height: 36, width: 1, color: AppColors.cardBorder),
                _buildMetric(
                  label: 'Trend',
                  value: station.trend,
                  color: station.trend == 'Rising' ? AppColors.notPassable : AppColors.safe,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.spaceMd),

          // Advisory Guidance
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(station.roadCondition.icon, size: 18, color: station.roadCondition.color),
                const SizedBox(width: AppSizes.spaceSm),
                Expanded(
                  child: Text(
                    station.roadCondition.description,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.spaceLg),

          // Primary CTA: View History & Charts
          SizedBox(
            width: double.infinity,
            height: 48.0,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
              ),
              icon: const Icon(Icons.analytics_outlined, size: 20),
              label: Text(
                AppStrings.actionViewHistory,
                style: AppTypography.labelLarge.copyWith(color: Colors.white),
              ),
              onPressed: () {
                Navigator.of(context).pop(); // dismiss sheet
                ref.read(selectedStationIdProvider.notifier).state = station.id;
                context.push('/history/detail/${station.id}');
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetric({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 3.0),
        Text(
          value,
          style: AppTypography.labelMedium.copyWith(
            fontSize: 14.5,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
