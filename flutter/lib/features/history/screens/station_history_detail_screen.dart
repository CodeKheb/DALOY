import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/models/water_reading.dart';
import '../../../core/widgets/road_condition_badge.dart';
import '../../../data/repositories/station_repository.dart';
import '../widgets/water_level_chart.dart';

/// Dedicated analytics and telemetry detail view for a specific station.
class StationHistoryDetailScreen extends ConsumerStatefulWidget {
  final String stationId;

  const StationHistoryDetailScreen({
    super.key,
    required this.stationId,
  });

  @override
  ConsumerState<StationHistoryDetailScreen> createState() => _StationHistoryDetailScreenState();
}

class _StationHistoryDetailScreenState extends ConsumerState<StationHistoryDetailScreen> {
  int _selectedRangeIndex = 0; // 0: 24h, 1: 7d, 2: 30d
  final List<String> _ranges = ['24 Hours', '7 Days', '30 Days'];

  @override
  Widget build(BuildContext context) {
    final stationAsync = ref.watch(stationByIdProvider(widget.stationId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Station Analytics'),
        elevation: 0,
      ),
      body: stationAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, stack) => Center(
          child: Text('Error loading station: $err'),
        ),
        data: (station) {
          if (station == null) {
            return const Center(child: Text('Station not found'));
          }

          final historyAsync =
              ref.watch(historyReadingsProvider(widget.stationId));
          final readings = historyAsync.value ?? const <WaterReading>[];
          // No history means no 24h peak; never substitute the current level.
          final peakLevel = readings.isNotEmpty
              ? readings.map((r) => r.waterLevelCm).reduce((a, b) => a > b ? a : b)
              : null;
          final conditionColor =
              station.displayedCondition?.color ?? AppColors.unavailable;

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.screenMargin,
              vertical: AppSizes.spaceLg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- Station Header Card ---
                Card(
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
                                    style: AppTypography.headlineMedium,
                                  ),
                                  const SizedBox(height: 2.0),
                                  Text(
                                    station.municipality.isEmpty
                                        ? AppStrings.locationDetailsUnconfirmed
                                        : station.municipality,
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
                        if (station.thresholdsOfficiallyValidated == false) ...[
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
                        const SizedBox(height: AppSizes.spaceLg),
                        // Stats summary strip
                        Container(
                          padding: const EdgeInsets.all(AppSizes.spaceMd),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildStatColumn('Current', station.formattedWaterLevel, conditionColor),
                              Container(height: 32, width: 1, color: AppColors.cardBorder),
                              _buildStatColumn(
                                'Peak (24h)',
                                peakLevel == null
                                    ? AppStrings.waterLevelUnavailable
                                    : '${peakLevel.toStringAsFixed(1)} cm',
                                AppColors.notPassable,
                              ),
                              Container(height: 32, width: 1, color: AppColors.cardBorder),
                              _buildStatColumn('Trend Rate', '+${station.rateOfRiseCmPerHour} cm/h', AppColors.textPrimary),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.spaceLg),

                // --- Time-Range Selector Pills ---
                Row(
                  children: List.generate(_ranges.length, (index) {
                    final isSelected = _selectedRangeIndex == index;
                    return Padding(
                      padding: const EdgeInsets.only(right: AppSizes.spaceSm),
                      child: ChoiceChip(
                        label: Text(_ranges[index]),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppColors.textPrimary,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 12.5,
                        ),
                        side: BorderSide(
                          color: isSelected ? AppColors.primary : AppColors.cardBorder,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedRangeIndex = index);
                          }
                        },
                      ),
                    );
                  }),
                ),
                const SizedBox(height: AppSizes.spaceMd),

                if (historyAsync.isLoading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: AppSizes.spaceSm),
                    child: LinearProgressIndicator(
                      color: AppColors.primary,
                      backgroundColor: AppColors.surfaceVariant,
                    ),
                  ),
                if (historyAsync.hasError)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSizes.spaceSm),
                    child: Text(
                      'Unable to load history: ${historyAsync.error}',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.caution,
                      ),
                    ),
                  ),

                // --- Water Level Chart ---
                WaterLevelChart(
                  station: station,
                  readings: readings,
                ),
                const SizedBox(height: AppSizes.spaceXl),

                // --- Timestamped Historical Sensor Log ---
                Text(
                  'Telemetry Log Entries',
                  style: AppTypography.titleMedium,
                ),
                const SizedBox(height: AppSizes.spaceSm),
                Card(
                  child: readings.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(AppSizes.cardPadding),
                          child: Text(
                            AppStrings.noReadingsYet,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: readings.length > 8 ? 8 : readings.length,
                          separatorBuilder: (context, idx) =>
                              const Divider(height: 1),
                          itemBuilder: (context, idx) {
                            final reading = readings[readings.length - 1 - idx];
                            return _buildLogEntry(reading, station);
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, Color valueColor) {
    return Column(
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 3.0),
        Text(
          value,
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Widget _buildLogEntry(WaterReading reading, MonitoringStation station) {
    final timeStr =
        '${reading.timestamp.hour.toString().padLeft(2, '0')}:${reading.timestamp.minute.toString().padLeft(2, '0')}';
    final dangerThreshold = station.dangerThresholdCm;
    final cautionThreshold = station.cautionThresholdCm;
    final thresholdsAvailable =
        dangerThreshold != null && cautionThreshold != null;

    final isDanger =
        thresholdsAvailable && reading.waterLevelCm >= dangerThreshold;
    final isCaution =
        thresholdsAvailable && reading.waterLevelCm >= cautionThreshold;

    final Color statusColor = !thresholdsAvailable
        ? AppColors.unavailable
        : isDanger
            ? AppColors.notPassable
            : isCaution
                ? AppColors.caution
                : AppColors.safe;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Text(timeStr, style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
          Text(
            '${reading.waterLevelCm.toStringAsFixed(1)} cm',
            style: AppTypography.labelMedium.copyWith(fontSize: 13.5),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6.0),
            ),
            child: Text(
              !thresholdsAvailable
                  ? AppStrings.freshnessUnavailable
                  : isDanger
                      ? 'Not Passable'
                      : isCaution
                          ? 'Caution'
                          : 'Safe',
              style: TextStyle(
                fontSize: 11.0,
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
