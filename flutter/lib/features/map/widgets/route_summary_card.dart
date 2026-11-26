import 'package:flutter/material.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/route_result.dart';
import '../providers/route_controller.dart';

/// Compact bottom card displaying active Sibacan route details, passability
/// advisories, and quick actions (Use My GPS, Swap, Clear).
class RouteSummaryCard extends StatelessWidget {
  final RouteState routeState;
  final VoidCallback onUseGps;
  final VoidCallback onDisableGps;
  final VoidCallback onSelectStart;
  final VoidCallback onSelectDestination;
  final VoidCallback onSwap;
  final VoidCallback onClear;

  const RouteSummaryCard({
    super.key,
    required this.routeState,
    required this.onUseGps,
    required this.onDisableGps,
    required this.onSelectStart,
    required this.onSelectDestination,
    required this.onSwap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final route = routeState.activeRoute;
    final hasBoth =
        routeState.startPoint != null && routeState.destinationPoint != null;

    return Material(
      color: AppColors.surface.withValues(alpha: 0.97),
      elevation: 6.0,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(color: AppColors.cardBorder),
        ),
        padding: const EdgeInsets.all(12.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- Top Header Row ---
            Row(
              children: [
                if (route != null) ...[
                  _AdvisoryPill(status: route.advisoryStatus),
                  const SizedBox(width: 8.0),
                  Text(
                    route.formattedDistance,
                    style: AppTypography.titleMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ] else ...[
                  const Icon(
                    Icons.directions_rounded,
                    size: 18.0,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6.0),
                  Expanded(
                    child: Text(
                      routeState.startPoint == null
                          ? 'Choose a starting point'
                          : 'Choose a destination',
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (route != null) const Spacer(),
                if (hasBoth)
                  IconButton(
                    onPressed: onSwap,
                    tooltip: 'Swap Start and Destination',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.swap_vert_rounded,
                      size: 20.0,
                      color: AppColors.textSecondary,
                    ),
                  ),
                IconButton(
                  onPressed: onClear,
                  tooltip: 'Clear Route',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 20.0,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8.0),

            // --- Endpoint Chips (Start A & Destination B) ---
            Row(
              children: [
                Expanded(
                  child: _EndpointChip(
                    badgeLabel: 'A',
                    badgeColor: const Color(0xFF0F766E),
                    label: routeState.startPoint != null
                        ? (routeState.startSource == RouteEndpointSource.gps
                            ? 'GPS · ${routeState.startPoint!.displayLabel}'
                            : routeState.startPoint!.displayLabel)
                        : 'Tap map for Start',
                    isActive:
                        routeState.nextTapSlot == RouteSelectionSlot.start,
                    onTap: onSelectStart,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.0),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 14.0,
                    color: AppColors.textMuted,
                  ),
                ),
                Expanded(
                  child: _EndpointChip(
                    badgeLabel: 'B',
                    badgeColor: const Color(0xFF312E81),
                    label: routeState.destinationPoint?.displayLabel ??
                        'Tap map for Dest',
                    isActive: routeState.nextTapSlot ==
                            RouteSelectionSlot.destination &&
                        routeState.destinationPoint == null,
                    onTap: onSelectDestination,
                  ),
                ),
              ],
            ),

            // --- Contextual Flood / Stale / Feedback Notices ---
            if (route != null && route.isBlocked) ...[
              const SizedBox(height: 8.0),
              _NoticeBanner(
                icon: Icons.dangerous_rounded,
                backgroundColor: AppColors.notPassableContainer,
                borderColor: AppColors.notPassableBorder,
                foregroundColor: AppColors.notPassable,
                text:
                    'No unblocked public route available — primary path crosses a Not Passable road.',
              ),
              if (route.secondaryPrivateRoute != null) ...[
                const SizedBox(height: 6.0),
                _NoticeBanner(
                  icon: Icons.lock_outline_rounded,
                  backgroundColor: AppColors.surfaceVariant,
                  borderColor: AppColors.cardBorder,
                  foregroundColor: AppColors.textSecondary,
                  text:
                      'Secondary path via private roads (${route.secondaryPrivateRoute!.formattedDistance}) shown in muted tone — gates/access not guaranteed.',
                ),
              ],
            ] else if (route != null && route.reroutedAroundFlood) ...[
              const SizedBox(height: 8.0),
              _NoticeBanner(
                icon: Icons.alt_route_rounded,
                backgroundColor: AppColors.safeContainer,
                borderColor: AppColors.safeBorder,
                foregroundColor: AppColors.safe,
                text:
                    'Rerouted around flooded zone (${route.avoidedStations.map((s) => s.name).join(', ')}).',
              ),
            ],

            if (route != null && route.hasUnverifiedSegments) ...[
              const SizedBox(height: 6.0),
              _NoticeBanner(
                icon: Icons.schedule_rounded,
                backgroundColor: AppColors.staleContainer,
                borderColor: AppColors.staleBorder,
                foregroundColor: AppColors.stale,
                text:
                    'Route passes a sensor with stale or unavailable data — conditions unverified.',
              ),
            ],

            if (route != null && route.hasOffRoadSegment) ...[
              const SizedBox(height: 6.0),
              _NoticeBanner(
                icon: Icons.more_horiz_rounded,
                backgroundColor: AppColors.surfaceVariant,
                borderColor: AppColors.cardBorder,
                foregroundColor: AppColors.textSecondary,
                text:
                    'Includes ~${route.offRoadDistanceMeters.round()} m without a mapped road network (shown dashed).',
              ),
            ],

            if (routeState.feedbackMessage != null) ...[
              const SizedBox(height: 6.0),
              _NoticeBanner(
                icon: Icons.info_outline_rounded,
                backgroundColor: AppColors.primaryContainer,
                borderColor: AppColors.cardBorder,
                foregroundColor: AppColors.primaryDark,
                text: routeState.feedbackMessage!,
              ),
            ],

            const SizedBox(height: 8.0),

            // --- GPS Toggle Button ---
            Row(
              children: [
                Expanded(
                  child: routeState.isGpsActive
                      ? OutlinedButton.icon(
                          onPressed: onDisableGps,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12.0,
                              vertical: 8.0,
                            ),
                          ),
                          icon: routeState.isGpsLoading
                              ? const SizedBox(
                                  width: 14.0,
                                  height: 14.0,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.0,
                                    color: AppColors.primary,
                                  ),
                                )
                              : const Icon(Icons.gps_fixed_rounded, size: 16.0),
                          label: Text(
                            routeState.isGpsLoading
                                ? 'Locating GPS...'
                                : 'Live GPS Active (Tap to switch to Manual)',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        )
                      : FilledButton.tonalIcon(
                          onPressed:
                              routeState.isGpsLoading ? null : onUseGps,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryContainer,
                            foregroundColor: AppColors.primaryDark,
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12.0,
                              vertical: 8.0,
                            ),
                          ),
                          icon: routeState.isGpsLoading
                              ? const SizedBox(
                                  width: 14.0,
                                  height: 14.0,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.0,
                                    color: AppColors.primaryDark,
                                  ),
                                )
                              : const Icon(Icons.my_location_rounded, size: 16.0),
                          label: Text(
                            'Use My GPS as Start',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AdvisoryPill extends StatelessWidget {
  final RouteAdvisoryStatus status;

  const _AdvisoryPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg, border, icon) = switch (status) {
      RouteAdvisoryStatus.impassable => (
          'Impassable',
          AppColors.notPassableContainer,
          AppColors.notPassable,
          AppColors.notPassableBorder,
          Icons.dangerous_rounded,
        ),
      RouteAdvisoryStatus.caution => (
          'Caution · Heavy Vehicles',
          AppColors.cautionContainer,
          AppColors.caution,
          AppColors.cautionBorder,
          Icons.warning_amber_rounded,
        ),
      RouteAdvisoryStatus.unverified => (
          'Unverified Sensor',
          AppColors.staleContainer,
          AppColors.stale,
          AppColors.staleBorder,
          Icons.help_outline_rounded,
        ),
      RouteAdvisoryStatus.monitoredSafe => (
          'Monitored Safe',
          AppColors.safeContainer,
          AppColors.safe,
          AppColors.safeBorder,
          Icons.check_circle_rounded,
        ),
      RouteAdvisoryStatus.unmonitored => (
          'Unmonitored Stretch',
          AppColors.primaryContainer,
          AppColors.primaryDark,
          AppColors.cardBorder,
          Icons.route_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.0, color: fg),
          const SizedBox(width: 4.0),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 11.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _EndpointChip extends StatelessWidget {
  final String badgeLabel;
  final Color badgeColor;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _EndpointChip({
    required this.badgeLabel,
    required this.badgeColor,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryContainer : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppSizes.radiusSm),
          border: Border.all(
            color: isActive ? AppColors.primary : AppColors.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 18.0,
              height: 18.0,
              decoration: BoxDecoration(
                color: badgeColor,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                badgeLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6.0),
            Expanded(
              child: Text(
                label,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 11.0,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  final IconData icon;
  final Color backgroundColor;
  final Color borderColor;
  final Color foregroundColor;
  final String text;

  const _NoticeBanner({
    required this.icon,
    required this.backgroundColor,
    required this.borderColor,
    required this.foregroundColor,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14.0, color: foregroundColor),
          const SizedBox(width: 6.0),
          Expanded(
            child: Text(
              text,
              style: AppTypography.labelSmall.copyWith(
                color: foregroundColor,
                fontSize: 11.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
