import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/models/water_reading.dart';

/// Interactive FlChart line chart for water level trend history with an M3
/// segmented time-range selector (`24h / 7d / 30d`).
class WaterLevelChart extends StatelessWidget {
  final MonitoringStation station;
  final List<WaterReading> readings;
  final int selectedRange;
  final ValueChanged<int> onRangeChanged;

  const WaterLevelChart({
    super.key,
    required this.station,
    required this.readings,
    required this.selectedRange,
    required this.onRangeChanged,
  });

  static const List<String> _ranges = ['24h', '7d', '30d'];

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;

    if (readings.isEmpty) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: Text(
          'No historical telemetry available.',
          style: AppTypography.bodyMedium.copyWith(
            color: c.onSurfaceVariant,
          ),
        ),
      );
    }

    final spots = readings.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.waterLevelCm);
    }).toList();

    final maxRecorded =
        readings.map((r) => r.waterLevelCm).reduce((a, b) => a > b ? a : b);
    final dangerThreshold = station.dangerThresholdCm;
    final cautionThreshold = station.cautionThresholdCm;
    final referenceMax =
        dangerThreshold != null && dangerThreshold > maxRecorded
            ? dangerThreshold
            : maxRecorded;
    final maxY = (referenceMax + 15).clamp(40.0, 160.0);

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
              child: SegmentedButton<int>(
                segments: [
                  for (int i = 0; i < _ranges.length; i++)
                    ButtonSegment<int>(
                      value: i,
                      label: Text(_ranges[i]),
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
              child: LineChart(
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
                    horizontalInterval: 20,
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
                        reservedSize: 44,
                        interval: 20,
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
                        interval: (spots.length / 4).clamp(1.0, 10.0),
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx >= 0 && idx < readings.length) {
                            final time = readings[idx].timestamp;
                            return Padding(
                              padding: const EdgeInsets.only(top: 6.0),
                              child: Text(
                                '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 10,
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minX: 0,
                  maxX: (readings.length - 1).toDouble(),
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
                      color: c.primary,
                      barWidth: 3.0,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}
