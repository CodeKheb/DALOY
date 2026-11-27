import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/widgets/floating_island_dock.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../data/repositories/station_repository.dart';
import 'station_history_detail_screen.dart';

/// History screen with linear minimalist station cards per DESIGN.md §7.5.
/// - Line 1: Station Name (Inter Bold)
/// - Line 2: Area / Municipality
/// - Line 3: Passability status text (colored plain text)
/// - Line 4 Footer: Current water level + 24h peak left; relative timestamp right
/// Zero capsules, zero divider lines, zero emoji.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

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
                  child: Text('Error: $err'),
                ),
                data: (stations) {
                  return ListView.builder(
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
                          padding: const EdgeInsets.only(bottom: AppSizes.spaceLg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Historical Readings',
                                style: AppTypography.displayLarge.copyWith(fontSize: 26.0),
                              ),
                            ],
                          ),
                        );
                      }

                      final station = stations[index - 1];
                      final isStale = station.freshness.isStale;

                      // Calculate peak from historical readings
                      // The list has no history loaded; only claim a peak when history
                      // is actually present. Never label the current level as a peak.
                      final peakLevel = station.historicalReadings.isNotEmpty
                          ? station.historicalReadings
                              .map((r) => r.waterLevelCm)
                              .reduce((a, b) => a > b ? a : b)
                          : null;
                      final condition = station.displayedCondition;
                      final statusText = station.freshness.isUnavailable
                          ? AppStrings.freshnessUnavailable
                          : isStale
                              ? AppStrings.freshnessStale
                              : condition?.description ??
                                  AppStrings.conditionUnavailableDesc;
                      final statusColor = station.freshness.isUnavailable
                          ? AppColors.unavailable
                          : isStale
                              ? AppColors.caution
                              : condition?.color ?? AppColors.unavailable;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSizes.cardGap),
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context, rootNavigator: true).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      StationHistoryDetailScreen(stationId: station.id),
                                ),
                              );
                            },
                            borderRadius: AppSizes.cardBorderRadius,
                            child: Padding(
                              padding: const EdgeInsets.all(AppSizes.cardPadding),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // --- Line 1: Station Name (Inter Bold) ---
                                  Text(
                                    station.name,
                                    style: AppTypography.headlineMedium.copyWith(
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20.0,
                                    ),
                                  ),
                                  const SizedBox(height: 2.0),
                                  // --- Line 3: Passability Status Text (colored plain text, NO capsule) ---
                                  Text(
                                    statusText,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: statusColor,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 13.0,
                                    ),
                                  ),
                                  const SizedBox(height: AppSizes.spaceMd),
                                  // --- Line 4: Footer ---
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      // Bottom-Left: Current water level + 24h peak
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            station.formattedWaterLevel,
                                            style: AppTypography.telemetryLarge.copyWith(
                                              fontFamily: 'Inter',
                                              fontWeight: FontWeight.bold,
                                              fontSize: 24.0,
                                            ),
                                          ),
                                          const SizedBox(height: 2.0),
                                          Text(
                                            peakLevel == null
                                                ? 'Peak: ${AppStrings.waterLevelUnavailable}'
                                                : 'Peak: ${peakLevel.toStringAsFixed(1)} cm',
                                            style: AppTypography.labelSmall.copyWith(
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),

                                      // Bottom-Right: Relative timestamp (stale-aware)
                                      _buildTimestamp(station, isStale),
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimestamp(MonitoringStation station, bool isStale) {
    final lastUpdated = station.lastUpdated;
    if (lastUpdated == null) {
      return Text(
        AppStrings.noReadingYet,
        style: AppTypography.labelSmall.copyWith(
          color: AppColors.unavailable,
          fontSize: 11.0,
        ),
      );
    }

    final diff = DateTime.now().difference(lastUpdated);

    String timeStr;
    if (diff.inMinutes < 1) {
      timeStr = 'Just now';
    } else if (diff.inMinutes < 60) {
      timeStr = '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      timeStr = '${diff.inHours}h ${diff.inMinutes % 60}m ago';
    } else {
      timeStr = '${diff.inDays}d ago';
    }

    if (isStale) {
      timeStr = '$timeStr (Stale)';
    }

    return Text(
      timeStr,
      style: AppTypography.labelSmall.copyWith(
        color: isStale ? AppColors.caution : AppColors.textSecondary,
        fontSize: 11.0,
        fontWeight: isStale ? FontWeight.w600 : FontWeight.w400,
      ),
    );
  }
}
