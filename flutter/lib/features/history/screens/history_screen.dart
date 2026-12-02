import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/widgets/floating_island_dock.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../core/widgets/road_condition_badge.dart';
import '../../../data/repositories/station_repository.dart';
import 'station_history_detail_screen.dart';

/// Material 3 History screen listing monitored stations with tonal status pills
/// and tabular water-level telemetry.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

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
                  child: Text(
                    'Error: $err',
                    style: AppTypography.bodyMedium.copyWith(
                      color: c.onSurfaceVariant,
                    ),
                  ),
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
                          padding:
                              const EdgeInsets.only(bottom: AppSizes.spaceLg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TELEMETRY ARCHIVE',
                                style: AppTypography.microLabel.copyWith(
                                  color: c.primary,
                                ),
                              ),
                              const SizedBox(height: 4.0),
                              Text(
                                'Historical Readings',
                                style: AppTypography.displayLarge.copyWith(
                                  fontSize: 26.0,
                                  color: c.onSurface,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final station = stations[index - 1];
                      final isStale = station.freshness.isStale;
                      final isStaleSafe = station.isStaleSafeReading;

                      // Calculate peak from historical readings.
                      // Only claim a peak when history is actually present.
                      final peakLevel = station.historicalReadings.isNotEmpty
                          ? station.historicalReadings
                              .map((r) => r.waterLevelCm)
                              .reduce((a, b) => a > b ? a : b)
                          : null;
                      final condition = station.displayedCondition;
                      final statusText = station.freshness.isUnavailable
                          ? AppStrings.conditionUnavailableDesc
                          : condition?.description ??
                              AppStrings.conditionUnavailableDesc;
                      final statusColor = station.freshness.isUnavailable ||
                              condition == null
                          ? c.unavailable
                          : (isStale || isStaleSafe)
                              ? c.stale
                              : condition.colorFor(c);

                      return Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppSizes.cardGap),
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context, rootNavigator: true).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      StationHistoryDetailScreen(
                                    stationId: station.id,
                                  ),
                                ),
                              );
                            },
                            borderRadius: AppSizes.cardBorderRadius,
                            child: Padding(
                              padding:
                                  const EdgeInsets.all(AppSizes.cardPadding),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    station.name,
                                    style:
                                        AppTypography.headlineMedium.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20.0,
                                      color: c.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: AppSizes.spaceSm),
                                  RoadConditionBadge(
                                    condition: station.displayedCondition,
                                    freshness: station.freshness,
                                  ),
                                  const SizedBox(height: 6.0),
                                  Text(
                                    statusText,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: statusColor,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 13.0,
                                    ),
                                  ),
                                  const SizedBox(height: AppSizes.spaceMd),
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      return Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: Text(
                                                    station.formattedWaterLevel,
                                                    style: AppTypography
                                                        .telemetryLarge
                                                        .copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 24.0,
                                                      color: c.onSurface,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 2.0),
                                                Text(
                                                  peakLevel == null
                                                      ? 'Peak: ${AppStrings.waterLevelUnavailable}'
                                                      : 'Peak: ${peakLevel.toStringAsFixed(1)} cm',
                                                  style: AppTypography
                                                      .labelSmall
                                                      .copyWith(
                                                    color: c.onSurfaceVariant,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(
                                            width: AppSizes.spaceSm,
                                          ),
                                          ConstrainedBox(
                                            constraints: BoxConstraints(
                                              maxWidth:
                                                  constraints.maxWidth * 0.45,
                                            ),
                                            child: _buildTimestamp(
                                              station,
                                              isStale,
                                              c,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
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

  Widget _buildTimestamp(
    MonitoringStation station,
    bool isStale,
    DaloyColors c,
  ) {
    final lastUpdated = station.lastUpdated;
    if (lastUpdated == null) {
      return Text(
        AppStrings.noReadingYet,
        textAlign: TextAlign.end,
        style: AppTypography.labelSmall.copyWith(
          color: c.unavailable,
          fontSize: 11.5,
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
      textAlign: TextAlign.end,
      style: AppTypography.labelSmall.copyWith(
        color: isStale ? c.caution : c.onSurfaceVariant,
        fontSize: 11.5,
        fontWeight: isStale ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }
}
