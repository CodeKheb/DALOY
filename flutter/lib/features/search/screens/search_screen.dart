import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_colors.dart';
import '../../../../config/app_sizes.dart';
import '../../../../config/app_strings.dart';
import '../../../../config/app_typography.dart';
import '../../../../core/models/data_freshness.dart';
import '../../../../core/models/monitoring_station.dart';
import '../../../../core/models/road_condition.dart';
import '../../../../data/repositories/station_repository.dart';

/// Dedicated full-screen search experience (DESIGN.md §7.2).
///
/// - Compact horizontal summary bar beneath the search input.
/// - Status-dot minimalist results list.
/// - Empty state with guidance.
/// - Selection closes search, sets the selected station, and returns to the Map tab.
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

  Color _statusDotColor(RoadCondition condition, DataFreshness freshness) {
    if (!freshness.isCurrent) return AppColors.stale;
    return condition.color;
  }

  @override
  Widget build(BuildContext context) {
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
            color: AppColors.primaryDark,
          ),
        ),
        centerTitle: false,
      ),
      body: stationsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, stack) => Center(
          child: Text('Error: $err'),
        ),
        data: (stations) {
          final filtered = _filteredStations(stations);

          // --- Status counts for summary bar ---
          int safeCount = 0, cautionCount = 0, impassableCount = 0, staleCount = 0;
          for (final s in stations) {
            if (!s.freshness.isCurrent) {
              staleCount++;
            } else {
              switch (s.roadCondition) {
                case RoadCondition.safe:
                  safeCount++;
                case RoadCondition.caution:
                  cautionCount++;
                case RoadCondition.notPassable:
                  impassableCount++;
              }
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Search Input ---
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
                  decoration: InputDecoration(
                    hintText: AppStrings.searchPlaceholder,
                    hintStyle: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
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
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),

              // --- Summary Card (2-column aligned grid) ---
              Card(
                margin: const EdgeInsets.symmetric(
                  horizontal: AppSizes.screenMargin,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  side: const BorderSide(
                    color: AppColors.cardBorder,
                    width: AppSizes.borderWidth,
                  ),
                ),
                elevation: AppSizes.cardElevation,
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // --- Row 1: Safe | Caution (2 equal columns) ---
                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: _SummaryItem(
                              icon: Icons.check_circle_rounded,
                              color: AppColors.safe,
                              label: '$safeCount ${AppStrings.searchSummarySafe}',
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: _SummaryItem(
                              icon: Icons.warning_amber_rounded,
                              color: AppColors.caution,
                              label: '$cautionCount ${AppStrings.searchSummaryCaution}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.spaceSm),
                      // --- Row 2: Impassable | Stale (2 equal columns) ---
                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: _SummaryItem(
                              icon: Icons.dangerous_rounded,
                              color: AppColors.notPassable,
                              label: '$impassableCount ${AppStrings.searchSummaryImpassable}',
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: staleCount > 0
                                ? _SummaryItem(
                                    icon: Icons.access_time_rounded,
                                    color: AppColors.stale,
                                    label: '$staleCount ${AppStrings.searchSummaryStale}',
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // --- Search Results ---
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 48.0,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: AppSizes.spaceMd),
                            Text(
                              AppStrings.searchEmptyTitle,
                              style: AppTypography.titleMedium.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSizes.spaceXs),
                            Text(
                              AppStrings.searchEmptySubtitle,
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.screenMargin,
                          vertical: AppSizes.spaceSm,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final station = filtered[index];
                          final isStale = !station.freshness.isCurrent;

                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSizes.spaceMd,
                            ),
                            child: Card(
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () {
                                  ref
                                      .read(selectedStationIdProvider.notifier)
                                      .state = station.id;
                                  context.pop();
                                },
                                borderRadius: AppSizes.cardBorderRadius,
                                child: Padding(
                                  padding: const EdgeInsets.all(
                                    AppSizes.spaceMd,
                                  ),
                                  child: Row(
                                    children: [
                                      // --- Status Dot ---
                                      Container(
                                        width: 10.0,
                                        height: 10.0,
                                        decoration: BoxDecoration(
                                          color: _statusDotColor(
                                            station.roadCondition,
                                            station.freshness,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: AppSizes.spaceSm),
                                      // --- Station Info ---
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              station.name,
                                              style:
                                                  AppTypography.headlineMedium
                                                      .copyWith(
                                                fontSize: 16.0,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 2.0),
                                            Text(
                                              station.municipality,
                                              style: AppTypography.bodyMedium
                                                  .copyWith(
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                            if (isStale) ...[
                                              const SizedBox(height: 4.0),
                                              Row(
                                                mainAxisSize:
                                                    MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.warning_amber_rounded,
                                                    size: 12.0,
                                                    color: AppColors.caution,
                                                  ),
                                                  const SizedBox(width: 4.0),
                                                  Text(
                                                    AppStrings.freshnessStale,
                                                    style: AppTypography
                                                        .labelSmall.copyWith(
                                                      color: AppColors.caution,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      // --- Trailing Water Level ---
                                      Text(
                                        station.formattedWaterLevel,
                                        style: AppTypography.telemetryLarge
                                            .copyWith(
                                          fontSize: 16.0,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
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

/// Single summary item inside the summary card: icon + count + label.
/// Designed to fill an equal-width segment (Expanded) without overflowing.
class _SummaryItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _SummaryItem({
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.spaceSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: color,
            size: 16.0,
          ),
          const SizedBox(width: AppSizes.spaceSm),
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
