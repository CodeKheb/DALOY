import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_typography.dart';
import '../../../core/widgets/freshness_badge.dart';
import '../../../core/widgets/road_condition_badge.dart';
import '../../../data/repositories/station_repository.dart';

/// Root History Screen displaying monitored stations as selectable analytics cards.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stationsAsync = ref.watch(stationsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: stationsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, stack) => Center(
          child: Text('Error: $err'),
        ),
        data: (stations) {
          return ListView.builder(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.screenMargin,
              vertical: AppSizes.spaceLg,
            ),
            itemCount: stations.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.spaceLg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Historical Readings',
                        style: AppTypography.displayLarge.copyWith(fontSize: 26.0),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        'Select a roadway to inspect water level trends and sensor logs',
                        style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                );
              }

              final station = stations[index - 1];

              return Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.cardGap),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      ref.read(selectedStationIdProvider.notifier).state = station.id;
                      context.push('/history/detail/${station.id}');
                    },
                    borderRadius: AppSizes.cardBorderRadius,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.cardPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                                      style: AppTypography.headlineMedium.copyWith(fontSize: 20.0),
                                    ),
                                    const SizedBox(height: 2.0),
                                    Text(
                                      station.municipality,
                                      style: AppTypography.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              RoadConditionBadge(
                                condition: station.roadCondition,
                                freshness: station.freshness,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSizes.spaceSm),
                          FreshnessBadge(
                            freshness: station.freshness,
                            lastUpdated: station.lastUpdated,
                          ),
                          const SizedBox(height: AppSizes.spaceMd),
                          const Divider(),
                          const SizedBox(height: AppSizes.spaceSm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Current Reading',
                                    style: AppTypography.labelSmall.copyWith(color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 2.0),
                                  Text(
                                    station.formattedWaterLevel,
                                    style: AppTypography.telemetryLarge.copyWith(fontSize: 22.0),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Text(
                                    'View Charts',
                                    style: AppTypography.labelMedium.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 4.0),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16.0,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
