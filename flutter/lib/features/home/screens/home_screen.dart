import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/domain/station_mapper.dart';
import '../../../core/widgets/floating_island_dock.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../data/repositories/station_repository.dart';
import '../widgets/station_card.dart';

/// Home Dashboard Screen.
/// Displays monitored sensor nodes in a spacious Material 3 tonal feed.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.daloyColors;
    final stationsAsync = ref.watch(stationsProvider);
    final bottomClearance =
        FloatingIslandDock.totalBottomClearance(context) + AppSizes.spaceLg;

    return Scaffold(
      backgroundColor: c.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: stationsAsync.when(
                loading: () => Center(
                  child: CircularProgressIndicator(color: c.primary),
                ),
                error: (err, stack) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.screenMargin),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          size: 48,
                          color: c.textMuted,
                        ),
                        const SizedBox(height: AppSizes.spaceMd),
                        Text(
                          'Unable to load sensor stations',
                          style: AppTypography.titleMedium.copyWith(
                            color: c.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSizes.spaceSm),
                        Text(
                          err.toString(),
                          style: AppTypography.bodyMedium.copyWith(
                            color: c.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSizes.spaceMd),
                        FilledButton.icon(
                          onPressed: () => ref.refresh(stationsProvider),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (rawStations) {
                  final stations = sortMonitoringStations(rawStations);
                  return RefreshIndicator(
                    color: c.primary,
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
                      itemCount: stations.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSizes.spaceLg),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SIBACAN FLOOD NETWORK',
                                  style: AppTypography.microLabel.copyWith(
                                    color: c.primary,
                                  ),
                                ),
                                const SizedBox(height: 4.0),
                                Text(
                                  'Monitored Roadways',
                                  style: AppTypography.displayLarge.copyWith(
                                    fontSize: 26.0,
                                    color: c.onSurface,
                                  ),
                                ),
                                if (stations.any((s) =>
                                    s.thresholdsOfficiallyValidated ==
                                    false)) ...[
                                  const SizedBox(height: AppSizes.spaceSm + 2),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12.0,
                                      vertical: 10.0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.staleContainer,
                                      borderRadius: BorderRadius.circular(
                                        AppSizes.radiusMd,
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.info_outline_rounded,
                                          size: 15.0,
                                          color: c.stale,
                                        ),
                                        const SizedBox(width: 8.0),
                                        Expanded(
                                          child: Text(
                                            AppStrings
                                                .unvalidatedThresholdsNote,
                                            style: AppTypography.labelSmall
                                                .copyWith(
                                              color: c.onSurfaceVariant,
                                              height: 1.35,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }

                        final station = stations[index - 1];
                        return Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppSizes.cardGap),
                          child: StationCard(
                            station: station,
                            onTap: () {
                              ref
                                  .read(selectedStationIdProvider.notifier)
                                  .state = station.id;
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
