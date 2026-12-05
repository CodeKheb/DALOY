import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_typography.dart';
import '../../../core/domain/history_range.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/models/water_reading.dart';

/// Computes how many bottom-axis timestamp labels fit cleanly inside
/// [plotWidth] at the given [textScaleFactor] without overlapping.
int computeMaxBottomLabels({
  required double plotWidth,
  required double textScaleFactor,
}) {
  final effectiveScale = textScaleFactor < 1.0 ? 1.0 : textScaleFactor;
  final minIntervalPx = 76.0 * effectiveScale;
  final maxIntervals = (plotWidth / minIntervalPx).floor().clamp(1, 4);
  return maxIntervals + 1;
}

/// Computes an integer index stride for the bottom X-axis so large datasets
/// (e.g. 200–1000 readings from 5-second broadcasts) never crowd labels.
int computeBottomAxisStep({
  required int readingCount,
  required int maxLabels,
}) {
  if (readingCount <= 1 || maxLabels <= 1) return 1;
  final lastIndex = readingCount - 1;
  final intervals = maxLabels - 1;
  final step = (lastIndex / intervals).ceil();
  return step < 1 ? 1 : step;
}

/// Returns whether a bottom-axis tick at [value] should render a timestamp.
///
/// Always keeps the first (`0`) and last (`readingCount - 1`) labels, while
/// suppressing the penultimate regular tick when it sits too close to the
/// trailing boundary label.
bool shouldShowBottomAxisLabel({
  required double value,
  required int readingCount,
  required int step,
}) {
  if (readingCount <= 0) return false;
  if ((value - value.roundToDouble()).abs() > 1e-6) return false;
  final idx = value.round();
  if (idx < 0 || idx >= readingCount) return false;
  if (readingCount == 1) return idx == 0;

  final lastIndex = readingCount - 1;
  if (idx == lastIndex) return true;
  if (idx % step != 0) return false;

  final minGapToLast = (step * 0.6).ceil();
  return (lastIndex - idx) >= minGapToLast;
}

/// Interactive FlChart line chart for water level trend history with an M3
/// segmented time-range selector (`24h / 7d / 30d`).
class WaterLevelChart extends StatelessWidget {
  static const double _leftReservedSize = 44.0;

  final MonitoringStation station;
  final List<WaterReading> readings;
  final HistoryRange selectedRange;
  final ValueChanged<HistoryRange> onRangeChanged;

  const WaterLevelChart({
    super.key,
    required this.station,
    required this.readings,
    required this.selectedRange,
    required this.onRangeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSizes.spaceLg),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- M3 Segmented Time-Range Selector ---
            Align(
              alignment: Alignment.centerLeft,
              child: SegmentedButton<HistoryRange>(
                segments: [
                  for (final range in HistoryRange.values)
                    ButtonSegment<HistoryRange>(
                      value: range,
                      label: Text(range.label),
                    ),
                ],
                selected: {selectedRange},
                showSelectedIcon: false,
                onSelectionChanged: (selected) {
                  if (selected.isNotEmpty) {
                    onRangeChanged(selected.first);
                  }
                },
              ),
            ),
            const SizedBox(height: AppSizes.spaceMd),
            // --- Chart ---
            SizedBox(
              height: 170,
              child: readings.isEmpty
                  ? Center(
                      child: Text(
                        'No readings in the last ${selectedRange.label}.',
                        style: AppTypography.bodyMedium.copyWith(
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final plotWidth = math.max(
                          0.0,
                          constraints.maxWidth - _leftReservedSize,
                        );
                        final maxLabels = computeMaxBottomLabels(
                          plotWidth: plotWidth,
                          textScaleFactor: textScale,
                        );
                        return _buildLineChart(c, maxLabels: maxLabels);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLineChart(DaloyColors c, {required int maxLabels}) {
    final spots = readings.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.waterLevelCm);
    }).toList();
    final bottomStep = computeBottomAxisStep(
      readingCount: readings.length,
      maxLabels: maxLabels,
    );

    final dangerThreshold = station.dangerThresholdCm;
    final cautionThreshold = station.cautionThresholdCm;
    // Firmware and Firebase readings top out at 30 cm, so the axis is a hard
    // 30 cm cap. A taller plot keeps the 5 cm and 10 cm thresholds apart.
    const double maxY = 30.0;

    return LineChart(
      LineChartData(
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => c.surfaceHighest,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                return LineTooltipItem(
                  '${spot.y.toStringAsFixed(1)} cm',
                  AppTypography.labelMedium.copyWith(
                    color: c.onSurface,
                  ),
                );
              }).toList();
            },
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 15,
          getDrawingHorizontalLine: (value) => FlLine(
            color: c.outlineVariant.withValues(alpha: 0.5),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: _leftReservedSize,
              interval: 15,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${value.toInt()} cm',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 10,
                    color: c.onSurfaceVariant,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: bottomStep.toDouble(),
              getTitlesWidget: (value, meta) {
                if (!shouldShowBottomAxisLabel(
                  value: value,
                  readingCount: readings.length,
                  step: bottomStep,
                )) {
                  return const SizedBox.shrink();
                }
                final idx = value.round();
                final time = readings[idx].timestamp;
                return SideTitleWidget(
                  meta: meta,
                  space: 6.0,
                  fitInside: SideTitleFitInsideData.fromTitleMeta(
                    meta,
                    distanceFromEdge: 0,
                  ),
                  child: Text(
                    formatHistoryTimestamp(time, selectedRange),
                    maxLines: 1,
                    softWrap: false,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 10,
                      color: c.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: readings.length > 1 ? (readings.length - 1).toDouble() : 1.0,
        minY: 0,
        maxY: maxY,
        extraLinesData: ExtraLinesData(
          // Threshold lines only exist when thresholds are available.
          horizontalLines: [
            if (cautionThreshold != null)
              HorizontalLine(
                y: cautionThreshold,
                color: c.caution.withValues(alpha: 0.7),
                strokeWidth: 1.5,
                dashArray: [6, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.only(right: 6, bottom: 2),
                  style: AppTypography.labelSmall.copyWith(
                    color: c.caution,
                    fontWeight: FontWeight.bold,
                    fontSize: 9.5,
                  ),
                  labelResolver: (line) =>
                      'Caution (${cautionThreshold.toInt()}cm)',
                ),
              ),
            if (dangerThreshold != null)
              HorizontalLine(
                y: dangerThreshold,
                color: c.notPassable.withValues(alpha: 0.7),
                strokeWidth: 1.5,
                dashArray: [6, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.only(right: 6, bottom: 2),
                  style: AppTypography.labelSmall.copyWith(
                    color: c.notPassable,
                    fontWeight: FontWeight.bold,
                    fontSize: 9.5,
                  ),
                  labelResolver: (line) =>
                      'Danger (${dangerThreshold.toInt()}cm)',
                ),
              ),
          ],
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.35,
            preventCurveOverShooting: true,
            color: c.primary,
            barWidth: 3.0,
            isStrokeCapRound: true,
            dotData: FlDotData(show: readings.length == 1),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  c.primary.withValues(alpha: 0.3),
                  c.primary.withValues(alpha: 0.02),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
