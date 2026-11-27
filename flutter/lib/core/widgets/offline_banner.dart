import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_colors.dart';
import '../../config/app_sizes.dart';
import '../../config/app_strings.dart';
import '../../config/app_typography.dart';
import '../../data/repositories/station_repository.dart';

/// Labels app data as cached while the Realtime Database connection is down.
/// Hidden while connectivity is unknown or online, and in mock mode.
class OfflineBanner extends ConsumerWidget {
  final bool compact;

  const OfflineBanner({
    super.key,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(connectivityProvider).value;
    if (isOnline != false) return const SizedBox.shrink();

    final row = Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.cloud_off_rounded,
          size: 14.0,
          color: AppColors.stale,
        ),
        const SizedBox(width: 6.0),
        Flexible(
          child: Text(
            AppStrings.offlineShowingCachedData,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.stale,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    if (compact) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.staleContainer,
          borderRadius: AppSizes.pillBorderRadius,
          border: Border.all(
            color: AppColors.cardBorder,
            width: AppSizes.borderWidth,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x120F172A),
              blurRadius: 8.0,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
          child: row,
        ),
      );
    }

    return Container(
      width: double.infinity,
      color: AppColors.staleContainer,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.screenMargin,
        vertical: 6.0,
      ),
      child: row,
    );
  }
}
