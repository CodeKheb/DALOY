import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_colors.dart';
import '../../../../config/app_sizes.dart';
import '../../../../config/app_strings.dart';
import '../../../../config/app_typography.dart';
import '../../../../core/models/monitoring_station.dart';
import '../../../../core/models/road_condition.dart';
import '../../../../data/repositories/station_repository.dart';

/// Dedicated full-screen search experience per DESIGN.md §7.2.
///
/// Layout (top to bottom):
/// 1. Search Input Bar — full-width text field with back arrow and clear button
/// 2. Plain Text Summary Bar — `3 Monitored · 1 Safe · 1 Caution · 1 Impassable`
/// 3. Result Rows — plain rows separated by hairline dividers, no card boxes
/// 4. Empty State — plain centered message when no stations match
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
              // --- Search Input Bar ---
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
                      Icons.arrow_back_rounded,
                      color: AppColors.textSecondary,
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

              // --- Plain Text Summary Bar (Always Visible) ---
              // --- Compact Horizontal Summary Bar (Two-Row Card) ---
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
                      // --- Row 1: Safe | Caution ---
                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: _SummaryDotItem(
                              iconColor: AppColors.safe,
                              count: safeCount,
                              label: AppStrings.searchSummarySafe,
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: _SummaryDotItem(
                              iconColor: AppColors.caution,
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
                              iconColor: AppColors.notPassable,
                              count: impassableCount,
                              label: AppStrings.searchSummaryImpassable,
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: staleCount > 0
                                ? _SummaryDotItem(
                                    iconColor: AppColors.stale,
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
                          iconColor: AppColors.unavailable,
                          count: unavailableCount,
                          label: AppStrings.freshnessUnavailable,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSizes.spaceSm),

              // --- Result Rows (Plain List, No Card Boxes) ---
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppStrings.searchEmptyTitle(_query),
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSizes.spaceXs),
                            Text(
                              AppStrings.searchEmptySubtitle,
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.textSecondary,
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

                          // Format relative time
                          final lastUpdated = station.lastUpdated;
                          String timeStr;
                          if (lastUpdated == null) {
                            timeStr = AppStrings.noReadingYet;
                          } else {
                            final diff = DateTime.now().difference(lastUpdated);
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
                          }

                          return Column(
                            children: [
                              InkWell(
                                onTap: () {
                                  ref.read(selectedStationIdProvider.notifier).state = station.id;
                                  context.pop();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSizes.screenMargin,
                                    vertical: AppSizes.spaceSm,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // --- Station / Road Name (Inter SemiBold) ---
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              station.name,
                                              style: AppTypography.labelLarge.copyWith(
                                                fontFamily: 'Inter',
                                                fontWeight: FontWeight.w600,
                                                fontSize: 16.0,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 2.0),
                                            // --- Line 2: Municipality · water level · time ago ---
                                            Text(
                                              '${station.municipality.isEmpty ? AppStrings.locationDetailsUnconfirmed : station.municipality}  ·  ${station.formattedWaterLevel}  ·  $timeStr',
                                              style: AppTypography.bodyMedium.copyWith(
                                                color: AppColors.textSecondary,
                                                fontSize: 13.0,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Hairline divider
                              if (index < filtered.length - 1)
                                Divider(
                                  height: 1.0,
                                  indent: AppSizes.screenMargin,
                                  endIndent: AppSizes.screenMargin,
                                  color: AppColors.cardBorder,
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

/// Single summary item with a colored dot + count + label.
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
        const SizedBox(width: AppSizes.spaceXs),
        Text(
          '$count $label',
          style: AppTypography.labelLarge.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
