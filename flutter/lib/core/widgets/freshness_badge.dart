import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../config/app_sizes.dart';
import '../../config/app_strings.dart';
import '../../config/app_typography.dart';
import '../domain/relative_time_formatter.dart';
import '../models/data_freshness.dart';
import 'relative_time_builder.dart';

/// Renders last-updated relative timestamps with appropriate freshness coloring.
class FreshnessBadge extends StatelessWidget {
  final DataFreshness freshness;
  final DateTime? lastUpdated;

  const FreshnessBadge({
    super.key,
    required this.freshness,
    required this.lastUpdated,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final updated = lastUpdated;
    if (updated == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_rounded,
            size: 13.0,
            color: c.unavailable,
          ),
          const SizedBox(width: AppSizes.spaceXs),
          Flexible(
            child: Text(
              AppStrings.noReadingYet,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: c.unavailable,
              ),
            ),
          ),
        ],
      );
    }

    return RelativeTimeBuilder(
      timestamp: updated,
      builder: (context, now) {
        final timeStr = formatRelativeAge(
          updated,
          isStale: freshness.isStale,
          now: now,
        );

        if (freshness.isStale) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.access_time_rounded, size: 13.0, color: c.caution),
              const SizedBox(width: AppSizes.spaceXs),
              Flexible(
                child: Text(
                  'Updated $timeStr (Stale)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: c.caution,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );
        }

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7.0,
              height: 7.0,
              decoration: BoxDecoration(
                color: c.fresh,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSizes.spaceXs + 2),
            Flexible(
              child: Text(
                'Updated $timeStr',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    AppTypography.labelSmall.copyWith(color: c.onSurfaceVariant),
              ),
            ),
          ],
        );
      },
    );
  }
}
