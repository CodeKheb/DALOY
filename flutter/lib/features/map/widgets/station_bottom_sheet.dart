import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/monitoring_station.dart';
import '../../../data/repositories/station_repository.dart';

/// Floating split card displaying monitoring point water level, passability
/// advisory, freshness notice, and a quick link to historical readings.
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
    final condition = station.displayedCondition;
    final lastUpdated = station.lastUpdated;
    final isStale = station.freshness.isStale && lastUpdated != null;

    final statusColor = station.freshness.isUnavailable
        ? AppColors.unavailable
        : isStale
            ? AppColors.caution
            : condition?.color ?? AppColors.unavailable;

    final (badgeBg, badgeFg, badgeIcon) = _resolveHistoryBadgeStyle(
      condition: condition,
      isStale: isStale,
      isUnavailable: station.freshness.isUnavailable,
    );

    final historySubtitle = isStale
        ? 'Stale reading · Tap for trends'
        : lastUpdated != null
            ? 'Updated ${_formatRelativeTime(lastUpdated)} ago'
            : 'Tap to inspect trends';

    void openHistory() {
      ref.read(selectedStationIdProvider.notifier).state = station.id;
      context.push('/history/detail/${station.id}');
    }

    return Material(
      color: AppColors.surface.withValues(alpha: 0.98),
      elevation: 6.0,
      shadowColor: const Color(0x1F0F172A),
      borderRadius: BorderRadius.circular(22.0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22.0),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- Top Half: Water Level / Stage / Trend (Left) + Name / Advisory (Right) ---
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 12.0, 12.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 4,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          station.formattedWaterLevel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.telemetryLarge.copyWith(
                            fontFamily: 'Inter',
                            fontSize: 22.0,
                            fontWeight: FontWeight.w700,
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
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8.0),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _trendIcon(station.trend),
                              size: 15.0,
                              color: _trendColor(station.trend),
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
                                  color: _trendColor(station.trend),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10.0),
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
                                  fontFamily: 'Inter',
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.w700,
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
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18.0,
                                color: AppColors.textSecondary,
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
                        if (isStale) ...[
                          const SizedBox(height: 4.0),
                          Text(
                            AppStrings.staleNotice.replaceAll(
                              '{time}',
                              _formatRelativeTime(lastUpdated),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11.0,
                              color: AppColors.caution,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(
              height: 1.0,
              thickness: 1.0,
              color: AppColors.divider,
            ),

            // --- Bottom Half: History Summary (Left) + Circular History CTA (Right) ---
            InkWell(
              onTap: openHistory,
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(22.0)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14.0, 10.0, 14.0, 12.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 38.0,
                      height: 38.0,
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(11.0),
                      ),
                      child: Icon(badgeIcon, size: 20.0, color: badgeFg),
                    ),
                    const SizedBox(width: 10.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppStrings.actionViewHistory,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelMedium.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            historySubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11.0,
                              color: isStale
                                  ? AppColors.caution
                                  : AppColors.textSecondary,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10.0),
                    Tooltip(
                      message: AppStrings.actionViewHistory,
                      child: Material(
                        color: AppColors.primary,
                        shape: const CircleBorder(),
                        elevation: 3.0,
                        shadowColor: AppColors.primary.withValues(alpha: 0.35),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: openHistory,
                          child: const SizedBox(
                            width: 46.0,
                            height: 46.0,
                            child: Center(
                              child: Icon(
                                Icons.chevron_right_rounded,
                                size: 24.0,
                                color: Colors.white,
                              ),
                            ),
                          ),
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

  (Color, Color, IconData) _resolveHistoryBadgeStyle({
    required dynamic condition,
    required bool isStale,
    required bool isUnavailable,
  }) {
    if (isUnavailable) {
      return (
        AppColors.surfaceVariant,
        AppColors.textSecondary,
        Icons.cloud_off_rounded,
      );
    }
    if (isStale) {
      return (
        AppColors.cautionContainer,
        AppColors.caution,
        Icons.schedule_rounded,
      );
    }
    return (
      AppColors.primaryContainer,
      AppColors.primary,
      Icons.timeline_rounded,
    );
  }

  String _formatRelativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h ${diff.inMinutes % 60}m';
    return '${diff.inDays}d';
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

  Color _trendColor(String trend) {
    switch (trend.toLowerCase()) {
      case 'rising':
        return AppColors.notPassable;
      case 'receding':
        return AppColors.safe;
      default:
        return AppColors.textSecondary;
    }
  }
}
