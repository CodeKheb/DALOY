import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../config/app_sizes.dart';
import '../../config/app_strings.dart';
import '../../config/app_typography.dart';
import '../models/data_freshness.dart';
import '../models/road_condition.dart';

/// Reusable road passability badge adhering to the FloodAlert/M3 specifications.
/// Includes strict safety override for stale readings.
class RoadConditionBadge extends StatelessWidget {
  final RoadCondition? condition;
  final DataFreshness freshness;
  final bool showDescription;

  const RoadConditionBadge({
    super.key,
    required this.condition,
    this.freshness = DataFreshness.current,
    this.showDescription = false,
  });

  @override
  Widget build(BuildContext context) {
    final condition = this.condition;

    // No reading or no classification: never present a passability status.
    if (condition == null || freshness.isUnavailable) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 5.0),
        decoration: BoxDecoration(
          color: AppColors.staleContainer,
          borderRadius: AppSizes.pillBorderRadius,
          border: Border.all(color: AppColors.staleBorder, width: 1.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 14.0,
              color: AppColors.unavailable,
            ),
            const SizedBox(width: AppSizes.spaceXs + 1),
            Text(
              AppStrings.freshnessUnavailable,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.unavailable,
              ),
            ),
          ],
        ),
      );
    }

    // Safety check: A stale Safe reading must NEVER be shown as a normal Safe confirmation!
    final bool isStaleSafetyConcern =
        freshness.isStale && condition == RoadCondition.safe;

    final Color bgColor = isStaleSafetyConcern ? AppColors.staleContainer : condition.containerColor;
    final Color textColor = isStaleSafetyConcern ? AppColors.stale : condition.color;
    final Color borderColor = isStaleSafetyConcern ? AppColors.staleBorder : condition.borderColor;
    final IconData icon = isStaleSafetyConcern ? Icons.warning_amber_rounded : condition.icon;
    final String label = isStaleSafetyConcern ? 'Stale (Unconfirmed)' : condition.label;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 5.0),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSizes.pillBorderRadius,
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14.0, color: textColor),
          const SizedBox(width: AppSizes.spaceXs + 1),
          Text(
            isStaleSafetyConcern ? 'Stale' : label,
            style: AppTypography.labelMedium.copyWith(color: textColor),
          ),
          if (showDescription) ...[
            const SizedBox(width: AppSizes.spaceSm),
            Text(
              '•  ${condition.description}',
              style: AppTypography.labelSmall.copyWith(color: textColor),
            ),
          ],
        ],
      ),
    );
  }
}
