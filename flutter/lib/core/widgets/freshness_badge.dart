import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../config/app_sizes.dart';
import '../../config/app_strings.dart';
import '../../config/app_typography.dart';
import '../models/data_freshness.dart';

/// Renders last-updated relative timestamps with appropriate freshness coloring.
class FreshnessBadge extends StatelessWidget {
  final DataFreshness freshness;
  final DateTime? lastUpdated;

  const FreshnessBadge({
    super.key,
    required this.freshness,
    required this.lastUpdated,
  });

  String _formatRelativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ${diff.inMinutes % 60}m ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final updated = lastUpdated;
    if (updated == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 13.0,
            color: AppColors.unavailable,
          ),
          const SizedBox(width: AppSizes.spaceXs),
          Text(
            AppStrings.noReadingYet,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.unavailable,
            ),
          ),
        ],
      );
    }

    final timeStr = _formatRelativeTime(updated);

    if (freshness.isStale) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.access_time_rounded, size: 13.0, color: AppColors.caution),
          const SizedBox(width: AppSizes.spaceXs),
          Text(
            'Updated $timeStr (Stale)',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.caution,
              fontWeight: FontWeight.w600,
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
          decoration: const BoxDecoration(
            color: AppColors.fresh,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSizes.spaceXs + 2),
        Text(
          'Updated $timeStr',
          style: AppTypography.labelSmall.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
