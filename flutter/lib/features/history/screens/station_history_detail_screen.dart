import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/domain/history_range.dart';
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
  ConsumerState<StationHistoryDetailScreen> createState() =>
      _StationHistoryDetailScreenState();
}

class _StationHistoryDetailScreenState
    extends ConsumerState<StationHistoryDetailScreen> {
  HistoryRange _selectedRange = HistoryRange.last24Hours;
  bool _isLogExpanded = false;

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final stationAsync = ref.watch(stationByIdProvider(widget.stationId));

    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        title: const Text('Analytics'),
        elevation: 0,
      ),
      body: stationAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: c.primary),
        ),
        error: (err, stack) => Center(
          child: Text(
            'Error loading station: $err',
            style: AppTypography.bodyMedium.copyWith(
              color: c.onSurfaceVariant,
            ),
          ),
        ),
        data: (station) {
          if (station == null) {
            return Center(
              child: Text(
                'Station not found',
                style: AppTypography.bodyMedium.copyWith(
                  color: c.onSurfaceVariant,
                ),
              ),
            );
          }

          final historyAsync = ref.watch(
            historyReadingsForRangeProvider(
              (pointId: widget.stationId, range: _selectedRange),
            ),
          );
          final readings = historyAsync.value ?? const <WaterReading>[];
          // No history in the selected window means no peak/trend rate.
          final peakLevel = computePeakWaterLevel(readings);
          final trendRate = computeTrendRateCmPerHour(readings);
          final Color conditionColor = station.freshness.isStale
              ? c.stale
              : station.displayedCondition?.colorFor(c) ?? c.unavailable;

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
                        Text(
                          station.name,
                          style: AppTypography.headlineMedium.copyWith(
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
                        if (station.thresholdsOfficiallyValidated == false) ...[
                          const SizedBox(height: AppSizes.spaceSm + 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10.0,
                              vertical: 8.0,
                            ),
                            decoration: BoxDecoration(
                              color: c.staleContainer,
                              borderRadius:
                                  BorderRadius.circular(AppSizes.radiusMd),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 14.0,
                                  color: c.stale,
                                ),
                                const SizedBox(width: 6.0),
                                Expanded(
                                  child: Text(
                                    AppStrings.unvalidatedThresholdsNote,
                                    style: AppTypography.labelSmall.copyWith(
                                      color: c.onSurfaceVariant,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSizes.spaceLg),
                        // Tonal 3-column stats strip (`surfaceContainerHigh`)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSizes.spaceSm,
                            vertical: AppSizes.spaceMd,
                          ),
                          decoration: BoxDecoration(
                            color: c.surfaceHigh,
                            borderRadius: AppSizes.stripBorderRadius,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildStatColumn(
                                  'CURRENT',
                                  station.formattedWaterLevel,
                                  conditionColor,
                                  c,
                                ),
                              ),
                              Container(
                                height: 32,
                                width: 1,
                                color: c.outlineVariant.withValues(alpha: 0.6),
                              ),
                              Expanded(
                                child: _buildStatColumn(
                                  _selectedRange.peakLabel,
                                  peakLevel == null
                                      ? AppStrings.waterLevelUnavailable
                                      : '${peakLevel.toStringAsFixed(1)} cm',
                                  c.notPassable,
                                  c,
                                ),
                              ),
                              Container(
                                height: 32,
                                width: 1,
                                color: c.outlineVariant.withValues(alpha: 0.6),
                              ),
                              Expanded(
                                child: _buildStatColumn(
                                  'TREND RATE',
                                  formatTrendRate(trendRate),
                                  c.onSurface,
                                  c,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.spaceLg),

                // --- Water Level Chart ---
                WaterLevelChart(
                  station: station,
                  readings: readings,
                  selectedRange: _selectedRange,
                  onRangeChanged: (range) {
                    setState(() => _selectedRange = range);
                  },
                ),
                const SizedBox(height: AppSizes.spaceXl),

                // --- Timestamped Historical Sensor Log (toggleable) ---
                _buildLogToggle(station, readings, c),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatColumn(
    String label,
    String value,
    Color valueColor,
    DaloyColors c,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: AppTypography.microLabel.copyWith(color: c.textMuted),
            ),
          ),
          const SizedBox(height: 4.0),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: AppTypography.tabular(
                AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: valueColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogEntry(
    WaterReading reading,
    MonitoringStation station,
    DaloyColors c,
  ) {
    final timeStr = formatHistoryTimestamp(
      reading.timestamp,
      _selectedRange,
      includeTimeForMultiDay: true,
    );
    final dangerThreshold = station.dangerThresholdCm;
    final cautionThreshold = station.cautionThresholdCm;
    final thresholdsAvailable =
        dangerThreshold != null && cautionThreshold != null;

    final isDanger =
        thresholdsAvailable && reading.waterLevelCm >= dangerThreshold;
    final isCaution =
        thresholdsAvailable && reading.waterLevelCm >= cautionThreshold;

    final (Color statusColor, Color statusBg) = !thresholdsAvailable
        ? (c.unavailable, c.staleContainer)
        : isDanger
            ? (c.notPassable, c.notPassableContainer)
            : isCaution
                ? (c.caution, c.cautionContainer)
                : (c.safe, c.safeContainer);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Text(
                timeStr,
                style: AppTypography.tabular(
                  AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: c.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${reading.waterLevelCm.toStringAsFixed(1)} cm',
                maxLines: 1,
                style: AppTypography.labelMedium.copyWith(
                  fontSize: 13.5,
                  color: c.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Flexible(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: AppSizes.pillBorderRadius,
              ),
              child: Text(
                !thresholdsAvailable
                    ? AppStrings.freshnessUnavailable
                    : isDanger
                        ? 'Not Passable'
                        : isCaution
                            ? 'Caution'
                            : 'Safe',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 11.0,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogToggle(
    MonitoringStation station,
    List<WaterReading> readings,
    DaloyColors c,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _isLogExpanded = !_isLogExpanded),
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.spaceXs,
              vertical: AppSizes.spaceSm,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Log Entries',
                  style: AppTypography.titleMedium.copyWith(color: c.onSurface),
                ),
                Icon(
                  _isLogExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20.0,
                  color: c.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        if (_isLogExpanded)
          Padding(
            padding: const EdgeInsets.only(
              top: AppSizes.spaceSm,
              bottom: AppSizes.spaceXl,
            ),
            child: Card(
              child: readings.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppSizes.cardPadding),
                      child: Text(
                        AppStrings.noReadingsYet,
                        style: AppTypography.bodyMedium.copyWith(
                          color: c.onSurfaceVariant,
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
                        return _buildLogEntry(reading, station, c);
                      },
                    ),
            ),
          ),
      ],
    );
  }
}
