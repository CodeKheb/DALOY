import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/domain/relative_time_formatter.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../core/widgets/floating_surface.dart';
import '../../../core/widgets/relative_time_builder.dart';
import '../../../data/repositories/station_repository.dart';

/// Material 3 floating sheet displaying monitoring point water level,
/// passability advisory, freshness notice, and a filled pill CTA to history.
class StationBottomSheet extends ConsumerWidget {
  final MonitoringStation station;
  final VoidCallback onClose;

  const StationBottomSheet({
    super.key,
    required this.station,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.daloyColors;
    final condition = station.displayedCondition;
    final lastUpdated = station.lastUpdated;
    final isStale = station.freshness.isStale && lastUpdated != null;

    final Color statusColor = station.freshness.isUnavailable
        ? c.unavailable
        : isStale
            ? c.stale
            : condition?.colorFor(c) ?? c.unavailable;

    void openHistory() {
      ref.read(selectedStationIdProvider.notifier).state = station.id;
      context.push('/history/detail/${station.id}');
    }

    return FloatingSurface(
      borderRadius: BorderRadius.circular(AppSizes.radiusSheet),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(AppSizes.radiusSheet),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18.0, 10.0, 16.0, 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- M3 Drag Handle ---
              Center(
                child: Container(
                  width: 32.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: c.outlineVariant,
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
              ),
              const SizedBox(height: 12.0),

              // --- Top Half: Water Level / Stage / Trend (Left) + Name / Advisory (Right) ---
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'WATER LEVEL',
                          style: AppTypography.microLabel.copyWith(
                            color: c.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          station.formattedWaterLevel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.telemetryLarge.copyWith(
                            fontSize: 22.0,
                            fontWeight: FontWeight.w700,
                            color: c.onSurface,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 3.0),
                        Text(
                          station.waterStage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelMedium.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: c.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8.0),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _trendIcon(station.trend),
                              size: 15.0,
                              color: _trendColor(station.trend, c),
                            ),
                            const SizedBox(width: 4.0),
                            Flexible(
                              child: Text(
                                station.trend,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelMedium.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _trendColor(station.trend, c),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    flex: 6,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                station.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.headlineMedium.copyWith(
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.w700,
                                  color: c.onSurface,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4.0),
                            IconButton(
                              onPressed: onClose,
                              tooltip: 'Close',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints.tightFor(
                                width: 28.0,
                                height: 28.0,
                              ),
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18.0,
                                color: c.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          condition?.description ??
                              AppStrings.conditionUnavailableDesc,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        if (lastUpdated == null)
                          Text(
                            'Tap to inspect trends',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11.0,
                              color: c.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                              height: 1.25,
                            ),
                          )
                        else
                          RelativeTimeBuilder(
                            timestamp: lastUpdated,
                            builder: (context, now) {
                              final subtitle = isStale
                                  ? AppStrings.staleNotice.replaceAll(
                                      '{time}',
                                      formatRelativeAge(
                                        lastUpdated,
                                        isStale: true,
                                        includeAgo: false,
                                        now: now,
                                      ),
                                    )
                                  : 'Updated ${formatRelativeAge(lastUpdated, isStale: false, now: now)}';
                              return Text(
                                subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 11.0,
                                  color:
                                      isStale ? c.caution : c.onSurfaceVariant,
                                  fontWeight: isStale
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  height: 1.25,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14.0),

              // --- Full-width M3 Filled Pill CTA ---
              FilledButton(
                onPressed: openHistory,
                style: FilledButton.styleFrom(
                  backgroundColor: c.primary,
                  foregroundColor: c.onPrimary,
                  minimumSize: const Size.fromHeight(44.0),
                  shape: const StadiumBorder(),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        AppStrings.actionViewHistory,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelLarge.copyWith(
                          color: c.onPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6.0),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18.0,
                      color: c.onPrimary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
}
