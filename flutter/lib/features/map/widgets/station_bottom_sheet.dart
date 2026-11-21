import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../data/repositories/station_repository.dart';

/// Map Station Detail Modal per DESIGN.md §7.4.
/// De-cluttered: nothing nested in colored boxes.
/// Layout (top to bottom):
/// 1. Drag handle — centered pill
/// 2. Station Name — Inter Bold, 20 sp, full width
/// 3. Municipality — Inter Regular, muted slate
/// 4. Passability advisory — plain colored text, no capsule/border/emoji
/// 5. Stale notice (if applicable) — plain prose, muted amber, no warning box/emoji
/// 6. Unboxed metric row — `42.0 cm · Normal Stage · Rising`
/// 7. Primary action button — `View Historical Readings`, no icon arrows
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
    final condition = station.displayedCondition;
    final lastUpdated = station.lastUpdated;
    final isStale = station.freshness.isStale && lastUpdated != null;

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
          // --- Drag Handle ---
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

          // --- Station Name — Inter Bold, 20 sp, full width ---
          Text(
            station.name,
            style: AppTypography.headlineMedium.copyWith(
              fontFamily: 'Inter',
              fontWeight: FontWeight.bold,
              fontSize: 20.0,
            ),
          ),
          const SizedBox(height: 2.0),

          // --- Municipality — Inter Regular, muted slate ---
          Text(
            station.municipality.isEmpty
                ? AppStrings.locationDetailsUnconfirmed
                : station.municipality,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: AppSizes.spaceMd),

          // --- Passability advisory — plain colored text, no capsule/border/emoji ---
          Text(
            condition?.description ?? AppStrings.conditionUnavailableDesc,
            style: AppTypography.bodyMedium.copyWith(
              color: condition?.color ?? AppColors.unavailable,
              fontWeight: FontWeight.w500,
              fontSize: 13.0,
            ),
          ),
          const SizedBox(height: AppSizes.spaceSm),

          // --- Stale notice (if applicable) — plain prose, muted amber, no warning box/emoji ---
          if (isStale) ...[
            Text(
              AppStrings.staleNotice.replaceAll(
                '{time}',
                _formatRelativeTime(lastUpdated),
              ),
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.caution,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
            const SizedBox(height: AppSizes.spaceMd),
          ],

          // --- Unboxed metric row — `42.0 cm · Normal Stage · Rising` ---
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                station.formattedWaterLevel,
                style: AppTypography.telemetryLarge.copyWith(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6.0),
              Text(
                '·',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 16.0,
                ),
              ),
              const SizedBox(width: 6.0),
              Text(
                station.waterStage,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 6.0),
              Text(
                '·',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 16.0,
                ),
              ),
              const SizedBox(width: 6.0),
              Text(
                station.trend,
                style: AppTypography.labelMedium.copyWith(
                  color: _trendColor(station.trend),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceXl),

          // --- Primary action button — `View Historical Readings`, no icon arrows ---
          SizedBox(
            width: double.infinity,
            height: 48.0,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop(); // dismiss sheet
                ref.read(selectedStationIdProvider.notifier).state = station.id;
                context.push('/history/detail/${station.id}');
              },
              child: Text(
                AppStrings.actionViewHistory,
                style: AppTypography.labelLarge.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatRelativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h ${diff.inMinutes % 60}m';
    return '${diff.inDays}d';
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
}
