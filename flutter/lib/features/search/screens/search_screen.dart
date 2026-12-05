import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_colors.dart';
import '../../../../config/app_sizes.dart';
import '../../../../config/app_strings.dart';
import '../../../../config/app_typography.dart';
import '../../../../core/domain/relative_time_formatter.dart';
import '../../../../core/domain/station_mapper.dart';
import '../../../../core/models/monitoring_station.dart';
import '../../../../core/models/road_condition.dart';
import '../../../../core/widgets/relative_time_builder.dart';
import '../../../../data/repositories/station_repository.dart';

/// Material 3 full-screen search experience for monitored roadways.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MonitoringStation> _filteredStations(List<MonitoringStation> stations) {
    if (_query.isEmpty) return stations;
    final q = _query.toLowerCase();
    return stations.where((s) {
      return s.name.toLowerCase().contains(q) ||
          s.municipality.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final stationsAsync = ref.watch(stationsProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(
          AppStrings.appName,
          style: AppTypography.titleLarge.copyWith(
            fontWeight: FontWeight.bold,
            color: c.onSurface,
          ),
        ),
        centerTitle: false,
      ),
      body: stationsAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: c.primary),
        ),
        error: (err, stack) => Center(
          child: Text(
            'Error: $err',
            style: AppTypography.bodyMedium.copyWith(color: c.onSurfaceVariant),
          ),
        ),
        data: (rawStations) {
          final stations = sortMonitoringStations(rawStations);
          final filtered = _filteredStations(stations);

          // --- Status counts (stale and unavailable are not passability statuses) ---
          int safeCount = 0,
              cautionCount = 0,
              impassableCount = 0,
              staleCount = 0,
              unavailableCount = 0;
          for (final s in stations) {
            if (s.freshness.isUnavailable) {
              unavailableCount++;
            } else if (s.freshness.isStale) {
              staleCount++;
            } else {
              switch (s.roadCondition) {
                case RoadCondition.safe:
                  safeCount++;
                case RoadCondition.caution:
                  cautionCount++;
                case RoadCondition.notPassable:
                  impassableCount++;
                case null:
                  unavailableCount++;
              }
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- M3 Pill Search Input Bar ---
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.screenMargin,
                  AppSizes.spaceMd,
                  AppSizes.screenMargin,
                  AppSizes.spaceSm,
                ),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: AppTypography.bodyMedium.copyWith(color: c.onSurface),
                  decoration: InputDecoration(
                    hintText: AppStrings.searchPlaceholder,
                    hintStyle: AppTypography.bodyMedium.copyWith(
                      color: c.textMuted,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: c.onSurfaceVariant,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear_rounded,
                              color: c.onSurfaceVariant,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: c.surfaceHigh,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.spaceMd,
                      vertical: AppSizes.spaceXs + 2.0,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      borderSide: BorderSide(
                        color: c.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),

              // --- Tonal Summary Card ---
              Card(
                margin: const EdgeInsets.symmetric(
                  horizontal: AppSizes.screenMargin,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // --- Row 1: Safe | Caution ---
                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: _SummaryDotItem(
                              iconColor: c.safe,
                              count: safeCount,
                              label: AppStrings.searchSummarySafe,
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: _SummaryDotItem(
                              iconColor: c.caution,
                              count: cautionCount,
                              label: AppStrings.searchSummaryCaution,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.spaceSm),
                      // --- Row 2: Impassable | Stale ---
                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: _SummaryDotItem(
                              iconColor: c.notPassable,
                              count: impassableCount,
                              label: AppStrings.searchSummaryImpassable,
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: staleCount > 0
                                ? _SummaryDotItem(
                                    iconColor: c.stale,
                                    count: staleCount,
                                    label: AppStrings.searchSummaryStale,
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                      if (unavailableCount > 0) ...[
                        const SizedBox(height: AppSizes.spaceSm),
                        _SummaryDotItem(
                          iconColor: c.unavailable,
                          count: unavailableCount,
                          label: AppStrings.freshnessUnavailable,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSizes.spaceSm),

              // --- Result Rows ---
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppStrings.searchEmptyTitle(_query),
                              style: AppTypography.bodyMedium.copyWith(
                                color: c.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSizes.spaceXs),
                            Text(
                              AppStrings.searchEmptySubtitle,
                              style: AppTypography.bodyMedium.copyWith(
                                color: c.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSizes.spaceMd),
                            TextButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              child: Text(AppStrings.searchEmptyButton),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.screenMargin,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final station = filtered[index];
                          final isStale = station.freshness.isStale;

                          final lastUpdated = station.lastUpdated;

                          return Column(
                            children: [
                              InkWell(
                                borderRadius:
                                    BorderRadius.circular(AppSizes.radiusMd),
                                onTap: () {
                                  ref
                                      .read(selectedStationIdProvider.notifier)
                                      .state = station.id;
                                  context.pop();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSizes.spaceMd,
                                    vertical: AppSizes.spaceSm + 2.0,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              station.name,
                                              style: AppTypography.labelLarge
                                                  .copyWith(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 16.0,
                                                color: c.onSurface,
                                              ),
                                            ),
                                            const SizedBox(height: 2.0),
                                            RelativeTimeBuilder(
                                              timestamp: lastUpdated,
                                              builder: (context, now) {
                                                final String timeStr;
                                                if (lastUpdated == null) {
                                                  timeStr =
                                                      AppStrings.noReadingYet;
                                                } else {
                                                  final baseStr =
                                                      formatRelativeAge(
                                                    lastUpdated,
                                                    isStale: isStale,
                                                    now: now,
                                                  );
                                                  timeStr = isStale
                                                      ? '$baseStr (Stale)'
                                                      : baseStr;
                                                }
                                                return Text(
                                                  '${station.formattedWaterLevel}  ·  $timeStr',
                                                  style: AppTypography.tabular(
                                                    AppTypography.bodyMedium
                                                        .copyWith(
                                                      color: c.onSurfaceVariant,
                                                      fontSize: 13.0,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (index < filtered.length - 1)
                                const Divider(
                                  height: 1.0,
                                  indent: AppSizes.spaceMd,
                                  endIndent: AppSizes.spaceMd,
                                ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Single summary item with a colored dot + tabular count + label.
class _SummaryDotItem extends StatelessWidget {
  final Color iconColor;
  final int count;
  final String label;

  const _SummaryDotItem({
    required this.iconColor,
    required this.count,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8.0,
          height: 8.0,
          decoration: BoxDecoration(
            color: iconColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSizes.spaceXs + 2),
        Flexible(
          child: Text(
            '$count $label',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.tabular(
              AppTypography.labelLarge.copyWith(
                color: c.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
