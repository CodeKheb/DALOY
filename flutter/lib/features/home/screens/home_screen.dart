import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/widgets/floating_island_dock.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../data/repositories/station_repository.dart';
import '../widgets/station_card.dart';

/// Home Dashboard Screen.
/// Displays monitored sensor nodes in a clean, spacious Direct Feed.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stationsAsync = ref.watch(stationsProvider);
    final bottomClearance =
        FloatingIslandDock.totalBottomClearance(context) + AppSizes.spaceLg;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: stationsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (err, stack) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.screenMargin),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.textMuted),
                        const SizedBox(height: AppSizes.spaceMd),
                        Text(
                          'Unable to load sensor stations',
                          style: AppTypography.titleMedium,
                        ),
                        const SizedBox(height: AppSizes.spaceSm),
                        Text(
                          err.toString(),
                          style: AppTypography.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSizes.spaceMd),
                        ElevatedButton.icon(
                          onPressed: () => ref.refresh(stationsProvider),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (stations) {
                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      ref.invalidate(stationsProvider);
                      await ref.read(stationsProvider.future);
                    },
                    child: ListView.builder(
                      padding: EdgeInsets.fromLTRB(
                        AppSizes.screenMargin,
                        AppSizes.spaceLg,
                        AppSizes.screenMargin,
                        bottomClearance,
                      ),
                      itemCount: stations.length + 1, // +1 for the top header section
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          // Direct Feed Section Header
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSizes.spaceLg),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Monitored Roadways',
                                  style: AppTypography.displayLarge.copyWith(fontSize: 26.0),
                                ),
                                if (stations.any((s) =>
                                    s.thresholdsOfficiallyValidated == false)) ...[
                                  const SizedBox(height: AppSizes.spaceSm),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.info_outline_rounded,
                                        size: 14.0,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6.0),
                                      Expanded(
                                        child: Text(
                                          AppStrings.unvalidatedThresholdsNote,
                                          style: AppTypography.labelSmall.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        }

                        final station = stations[index - 1];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSizes.cardGap),
                          child: StationCard(
                            station: station,
                            onTap: () {
                              // Set selected station for Map auto-zoom & bottom sheet
                              ref.read(selectedStationIdProvider.notifier).state = station.id;
                              context.go('/map');
                            },
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
