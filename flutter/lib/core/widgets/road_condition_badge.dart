import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../config/app_sizes.dart';
import '../../config/app_strings.dart';
import '../../config/app_typography.dart';
import '../models/data_freshness.dart';
import '../models/road_condition.dart';

/// Reusable Material 3 tonal road passability pill badge.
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
    final c = context.daloyColors;
    final condition = this.condition;

    // No reading or no classification: never present a passability status.
    if (condition == null || freshness.isUnavailable) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 5.0),
        decoration: BoxDecoration(
          color: c.staleContainer,
          borderRadius: AppSizes.pillBorderRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 14.0,
              color: c.unavailable,
            ),
            const SizedBox(width: AppSizes.spaceXs + 1),
            Flexible(
              child: Text(
                AppStrings.freshnessUnavailable,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelMedium.copyWith(
                  color: c.unavailable,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Safety check: A stale Safe reading must NEVER be shown as a normal Safe confirmation!
    final bool isStaleSafetyConcern =
        freshness.isStale && condition == RoadCondition.safe;

    final Color bgColor =
        isStaleSafetyConcern ? c.staleContainer : condition.containerColorFor(c);
    final Color textColor =
        isStaleSafetyConcern ? c.stale : condition.colorFor(c);
    final IconData icon =
        isStaleSafetyConcern ? Icons.warning_amber_rounded : condition.icon;
    final String label =
        isStaleSafetyConcern ? 'Stale (Unconfirmed)' : condition.label;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 5.0),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSizes.pillBorderRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14.0, color: textColor),
          const SizedBox(width: AppSizes.spaceXs + 1),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelMedium.copyWith(color: textColor),
            ),
          ),
          if (showDescription) ...[
            const SizedBox(width: AppSizes.spaceSm),
            Flexible(
              child: Text(
                '•  ${condition.description}',
                style: AppTypography.labelSmall.copyWith(color: textColor),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
