import 'package:flutter/material.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/domain/relative_time_formatter.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/widgets/relative_time_builder.dart';
import '../../../core/widgets/road_condition_badge.dart';
import '../../../core/widgets/station_mini_map.dart';

/// Material 3 tonal station monitoring card:
/// - `surfaceContainerLow` card (`22 dp` radius, zero heavy borders)
/// - Station name, M3 tonal passability pill, and stale-aware guidance
/// - CARTO Voyager / Dark Matter mini-map (`16 dp` radius)
/// - `surfaceContainerHigh` (`16 dp` radius) telemetry strip with tabular figures
class StationCard extends StatelessWidget {
  final MonitoringStation station;
  final VoidCallback onTap;

  const StationCard({
    super.key,
    required this.station,
    required this.onTap,
  });

  IconData _trendIcon(String trend) {
    switch (trend.toLowerCase()) {
      case 'rising':
        return Icons.trending_up_rounded;
      case 'receding':
        return Icons.trending_down_rounded;
      default:
        return Icons.trending_flat_rounded;
    }
  }

  Color _trendColor(String trend, DaloyColors c) {
    switch (trend.toLowerCase()) {
      case 'rising':
        return c.notPassable;
      case 'receding':
        return c.safe;
      default:
        return c.onSurfaceVariant;
    }
  }

  Widget _buildPassabilityGuidance(DaloyColors c) {
    final condition = station.displayedCondition;
    final isStale = station.freshness.isStale;
    final isStaleSafe = station.isStaleSafeReading;

    final Color color = condition == null
        ? c.unavailable
        : (isStale || isStaleSafe)
            ? c.stale
            : condition.colorFor(c);
    final text = condition?.description ?? AppStrings.conditionUnavailableDesc;

    return Text(
      text,
      style: AppTypography.bodyMedium.copyWith(
        color: color,
        fontWeight: FontWeight.w500,
        fontSize: 13.0,
      ),
    );
  }

  Widget _buildTimestamp(DaloyColors c) {
    final isStale = station.freshness.isStale;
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
    return RelativeTimeBuilder(
      timestamp: lastUpdated,
      builder: (context, now) {
        final baseStr = formatRelativeAge(
          lastUpdated,
          isStale: isStale,
          now: now,
        );
        final timeStr = isStale ? '$baseStr (Stale)' : baseStr;

        return Text(
          timeStr,
          textAlign: TextAlign.end,
          style: AppTypography.labelSmall.copyWith(
            color: isStale ? c.caution : c.onSurfaceVariant,
            fontSize: 11.5,
            fontWeight: isStale ? FontWeight.w600 : FontWeight.w500,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSizes.cardBorderRadius,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Station Name ---
              Text(
                station.name,
                style: AppTypography.headlineMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 20.0,
                  color: c.onSurface,
                ),
              ),
              const SizedBox(height: AppSizes.spaceSm),
              // --- Tonal Status Pill + Stale-Aware Guidance ---
              RoadConditionBadge(
                condition: station.displayedCondition,
                freshness: station.freshness,
              ),
              const SizedBox(height: 6.0),
              _buildPassabilityGuidance(c),
              const SizedBox(height: AppSizes.spaceMd),
              // --- CARTO Mini-Map Preview ---
              StationMiniMap(
                station: station,
                height: AppSizes.miniMapHeight,
                showOverlay: false,
              ),
              const SizedBox(height: AppSizes.spaceMd),
              // --- Tonal Telemetry Strip (`surfaceContainerHigh`) ---
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14.0,
                  vertical: 12.0,
                ),
                decoration: BoxDecoration(
                  color: c.surfaceHigh,
                  borderRadius: AppSizes.stripBorderRadius,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left: Water Level + Trend (wraps cleanly on narrow screens)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'WATER LEVEL',
                                style: AppTypography.microLabel.copyWith(
                                  color: c.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Wrap(
                                spacing: AppSizes.spaceSm,
                                runSpacing: 4.0,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      station.formattedWaterLevel,
                                      style:
                                          AppTypography.telemetryLarge.copyWith(
                                        fontSize: 24.0,
                                        color: c.onSurface,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _trendIcon(station.trend),
                                        size: 16.0,
                                        color: _trendColor(station.trend, c),
                                      ),
                                      const SizedBox(width: 3.0),
                                      Flexible(
                                        child: Text(
                                          station.trend,
                                          style:
                                              AppTypography.labelMedium.copyWith(
                                            color:
                                                _trendColor(station.trend, c),
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12.0,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSizes.spaceSm),
                        // Right: Updated Timestamp (uses natural width, capped dynamically)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth * 0.45,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'UPDATED',
                                style: AppTypography.microLabel.copyWith(
                                  color: c.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4.0),
                              _buildTimestamp(c),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
