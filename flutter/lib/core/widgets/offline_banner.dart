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
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(connectivityProvider).value;
    if (isOnline != false) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      color: AppColors.staleContainer,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.screenMargin,
        vertical: 6.0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 14.0,
            color: AppColors.stale,
          ),
          const SizedBox(width: 6.0),
          Text(
            AppStrings.offlineShowingCachedData,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.stale,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
