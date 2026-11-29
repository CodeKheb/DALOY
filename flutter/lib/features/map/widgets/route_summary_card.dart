import 'package:flutter/material.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_typography.dart';
import '../../../core/models/route_result.dart';
import '../../../core/widgets/floating_surface.dart';
import '../providers/route_controller.dart';

/// Material 3 floating sheet displaying active Sibacan route details,
/// passability advisories, and quick actions (Use My GPS, Swap, Clear).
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
    final c = context.daloyColors;
    final hasBoth =
        routeState.startPoint != null && routeState.destinationPoint != null;

    return FloatingSurface(
      borderRadius: BorderRadius.circular(AppSizes.radiusSheet),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(AppSizes.radiusSheet),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- M3 Drag Handle ---
            Padding(
              padding: const EdgeInsets.only(top: 10.0),
              child: Center(
                child: Container(
                  width: 32.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: c.outlineVariant,
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
              ),
            ),

            // --- Top Half: Sensor/Distance Status (Left) + A -> B Timeline (Right) ---
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 12.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 4,
                    child: _StatusInfoColumn(routeState: routeState),
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    flex: 6,
                    child: _EndpointTimeline(
                      routeState: routeState,
                      hasBoth: hasBoth,
                      onSelectStart: onSelectStart,
                      onSelectDestination: onSelectDestination,
                      onSwap: onSwap,
                      onClear: onClear,
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1.0, thickness: 1.0),

            // --- Bottom Half: Extra Info/Warnings (Left) + GPS Action Button (Right) ---
            Padding(
              padding: const EdgeInsets.fromLTRB(14.0, 10.0, 14.0, 14.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: _ExtraInfoSection(routeState: routeState),
                  ),
                  const SizedBox(width: 10.0),
                  _GpsActionButton(
                    isGpsActive: routeState.isGpsActive,
                    isGpsLoading: routeState.isGpsLoading,
                    onUseGps: onUseGps,
                    onDisableGps: onDisableGps,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusInfoColumn extends StatelessWidget {
  final RouteState routeState;

  const _StatusInfoColumn({required this.routeState});

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final route = routeState.activeRoute;
    final (statusLabel, statusColor, statusIcon) = route == null
        ? (
            routeState.startPoint == null ? 'Pick A & B' : 'Pick Point B',
            c.onSurfaceVariant,
            Icons.route_rounded,
          )
        : switch (route.advisoryStatus) {
            RouteAdvisoryStatus.impassable => (
                'Impassable',
                c.notPassable,
                Icons.dangerous_rounded,
              ),
            RouteAdvisoryStatus.caution => (
                'Caution · Heavy Only',
                c.caution,
                Icons.warning_amber_rounded,
              ),
            RouteAdvisoryStatus.unverified => (
                'Unverified Sensor',
                c.stale,
                Icons.help_outline_rounded,
              ),
            RouteAdvisoryStatus.monitoredSafe => (
                'Monitored Safe',
                c.safe,
                Icons.check_circle_rounded,
              ),
            RouteAdvisoryStatus.unmonitored => (
                'Unmonitored',
                c.primary,
                Icons.sensors_off_rounded,
              ),
          };

    final String sensorDetail;
    if (route == null) {
      sensorDetail = 'Sibacan';
    } else if (route.crossedStations.isEmpty) {
      sensorDetail = 'No sensors crossed';
    } else if (route.crossedStations.length == 1) {
      final station = route.crossedStations.first;
      sensorDetail = '${station.name} · ${station.formattedWaterLevel}';
    } else {
      sensorDetail = '${route.crossedStations.length} sensors crossed';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          route?.formattedDistance ?? 'Route',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.tabular(
            AppTypography.titleLarge.copyWith(
              fontSize: 20.0,
              fontWeight: FontWeight.w700,
              color: route == null ? c.onSurfaceVariant : c.onSurface,
              height: 1.15,
            ),
          ),
        ),
        const SizedBox(height: 3.0),
        Text(
          statusLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.labelMedium.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: statusColor,
          ),
        ),
        const SizedBox(height: 8.0),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(statusIcon, size: 16.0, color: statusColor),
            const SizedBox(width: 5.0),
            Expanded(
              child: Text(
                sensorDetail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 11.0,
                  color: c.onSurfaceVariant,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EndpointTimeline extends StatelessWidget {
  final RouteState routeState;
  final bool hasBoth;
  final VoidCallback onSelectStart;
  final VoidCallback onSelectDestination;
  final VoidCallback onSwap;
  final VoidCallback onClear;

  const _EndpointTimeline({
    required this.routeState,
    required this.hasBoth,
    required this.onSelectStart,
    required this.onSelectDestination,
    required this.onSwap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final isDark = context.isDarkMode;
    final start = routeState.startPoint;
    final dest = routeState.destinationPoint;
    final isGps = routeState.startSource == RouteEndpointSource.gps;

    final startTitle = start == null
        ? 'Point A'
        : isGps
            ? 'Your Location'
            : start.snappedRoad.roadName;
    final startSubtitle = start == null
        ? 'Tap map to set'
        : isGps
            ? start.displayLabel
            : start.isOffRoad
                ? 'Start · Off-road'
                : 'Point A · Start';

    final destTitle = dest == null ? 'Point B' : dest.snappedRoad.roadName;
    final destSubtitle = dest == null
        ? 'Tap map to set'
        : dest.isOffRoad
            ? 'Destination · Off-road'
            : 'Point B · Destination';

    final isStartActive =
        routeState.nextTapSlot == RouteSelectionSlot.start;
    final isDestActive =
        routeState.nextTapSlot == RouteSelectionSlot.destination &&
            dest == null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _EndpointRow(
          marker: Container(
            width: 10.0,
            height: 10.0,
            decoration: const BoxDecoration(
              color: Color(0xFF0F766E),
              shape: BoxShape.circle,
            ),
          ),
          title: startTitle,
          subtitle: startSubtitle,
          isPlaceholder: start == null,
          isActive: isStartActive,
          onTap: onSelectStart,
          trailing: IconButton(
            onPressed: onClear,
            tooltip: 'Clear Route',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 28.0, height: 28.0),
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.close_rounded,
              size: 18.0,
              color: c.onSurfaceVariant,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(left: 10.0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _VerticalDashedLine(height: 12.0),
          ),
        ),
        _EndpointRow(
          marker: Container(
            width: 10.0,
            height: 10.0,
            decoration: BoxDecoration(
              color: c.surfaceHigh,
              shape: BoxShape.circle,
              border: Border.all(
                color:
                    isDark ? const Color(0xFF818CF8) : const Color(0xFF312E81),
                width: 2.5,
              ),
            ),
          ),
          title: destTitle,
          subtitle: destSubtitle,
          isPlaceholder: dest == null,
          isActive: isDestActive,
          onTap: onSelectDestination,
          trailing: hasBoth
              ? IconButton(
                  onPressed: onSwap,
                  tooltip: 'Swap Start and Destination',
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints.tightFor(width: 28.0, height: 28.0),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.swap_vert_rounded,
                    size: 18.0,
                    color: c.onSurfaceVariant,
                  ),
                )
              : null,
        ),
      ],
    );
  }
}

class _EndpointRow extends StatelessWidget {
  final Widget marker;
  final String title;
  final String subtitle;
  final bool isPlaceholder;
  final bool isActive;
  final VoidCallback onTap;
  final Widget? trailing;

  const _EndpointRow({
    required this.marker,
    required this.title,
    required this.subtitle,
    required this.isPlaceholder,
    required this.isActive,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.0),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6.0, 4.0, 2.0, 4.0),
          decoration: BoxDecoration(
            color: isActive
                ? c.primaryContainer.withValues(alpha: 0.55)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10.0),
            border: isActive
                ? Border.all(
                    color: c.primary.withValues(alpha: 0.45),
                  )
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 18.0,
                child: Center(child: marker),
              ),
              const SizedBox(width: 6.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: isPlaceholder ? c.onSurfaceVariant : c.onSurface,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 1.0),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11.0,
                        color: c.textMuted,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 2.0),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _VerticalDashedLine extends StatelessWidget {
  final double height;

  const _VerticalDashedLine({required this.height});

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;

    return SizedBox(
      width: 10.0,
      height: height,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(
          3,
          (_) => Container(
            width: 1.5,
            height: 2.5,
            decoration: BoxDecoration(
              color: c.textMuted.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(1.0),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExtraInfoSection extends StatelessWidget {
  final RouteState routeState;

  const _ExtraInfoSection({required this.routeState});

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final route = routeState.activeRoute;
    final notices = <String>[];

    if (route != null) {
      if (route.isBlocked) {
        notices.add('Blocked — path crosses a Not Passable road');
        if (route.secondaryPrivateRoute != null) {
          notices.add(
            'Private road fallback (${route.secondaryPrivateRoute!.formattedDistance}) — access not guaranteed',
          );
        }
      } else if (route.reroutedAroundFlood) {
        notices.add(
          'Rerouted around ${route.avoidedStations.map((s) => s.name).join(', ')}',
        );
      }
      if (route.hasUnverifiedSegments) {
        notices.add('Stale or unavailable sensor data along route');
      }
      if (route.hasOffRoadSegment) {
        notices.add(
          'Includes ~${route.offRoadDistanceMeters.round()} m off-road stretch (dashed)',
        );
      }
    }
    if (routeState.feedbackMessage != null) {
      notices.add(routeState.feedbackMessage!);
    }

    final (badgeBg, badgeFg, badgeIcon) =
        _resolveBadgeStyle(route, routeState, c);

    final primaryLine = notices.isNotEmpty
        ? notices.first
        : route == null
            ? 'Tap map or GPS to start'
            : 'Mapped public roads';
    final secondaryLine = notices.length > 1
        ? notices.skip(1).join(' · ')
        : null;

    return Row(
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
                primaryLine,
                maxLines: secondaryLine == null ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelMedium.copyWith(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: notices.isNotEmpty ? c.onSurface : c.onSurfaceVariant,
                  height: 1.25,
                ),
              ),
              if (secondaryLine != null) ...[
                const SizedBox(height: 2.0),
                Text(
                  secondaryLine,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.0,
                    color: c.onSurfaceVariant,
                    height: 1.25,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  (Color, Color, IconData) _resolveBadgeStyle(
    RouteResult? route,
    RouteState state,
    DaloyColors c,
  ) {
    if (route != null) {
      if (route.isBlocked) {
        return (
          c.notPassableContainer,
          c.notPassable,
          Icons.dangerous_rounded,
        );
      }
      if (route.advisoryStatus == RouteAdvisoryStatus.caution) {
        return (
          c.cautionContainer,
          c.caution,
          Icons.warning_amber_rounded,
        );
      }
      if (route.reroutedAroundFlood) {
        return (
          c.safeContainer,
          c.safe,
          Icons.alt_route_rounded,
        );
      }
      if (route.hasUnverifiedSegments) {
        return (
          c.staleContainer,
          c.stale,
          Icons.schedule_rounded,
        );
      }
      if (route.hasOffRoadSegment) {
        return (
          c.surfaceHighest,
          c.onSurfaceVariant,
          Icons.more_horiz_rounded,
        );
      }
      return (
        c.primaryContainer,
        c.onPrimaryContainer,
        Icons.directions_rounded,
      );
    }
    if (state.feedbackMessage != null) {
      return (
        c.primaryContainer,
        c.onPrimaryContainer,
        Icons.info_outline_rounded,
      );
    }
    return (
      c.primaryContainer,
      c.onPrimaryContainer,
      Icons.directions_rounded,
    );
  }
}

class _GpsActionButton extends StatelessWidget {
  final bool isGpsActive;
  final bool isGpsLoading;
  final VoidCallback onUseGps;
  final VoidCallback onDisableGps;

  const _GpsActionButton({
    required this.isGpsActive,
    required this.isGpsLoading,
    required this.onUseGps,
    required this.onDisableGps,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final bg = isGpsActive ? c.primary : c.primaryContainer;
    final fg = isGpsActive ? c.onPrimary : c.onPrimaryContainer;

    return Tooltip(
      message: isGpsActive
          ? 'Live GPS Active (Tap for manual)'
          : 'Use My GPS as Start',
      child: Material(
        color: bg,
        shape: const RoundedRectangleBorder(
          borderRadius: AppSizes.fabBorderRadius,
        ),
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isGpsLoading
              ? null
              : (isGpsActive ? onDisableGps : onUseGps),
          child: SizedBox(
            width: 46.0,
            height: 46.0,
            child: Center(
              child: isGpsLoading
                  ? SizedBox(
                      width: 18.0,
                      height: 18.0,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        color: fg,
                      ),
                    )
                  : Icon(
                      isGpsActive
                          ? Icons.gps_fixed_rounded
                          : Icons.my_location_rounded,
                      size: 22.0,
                      color: fg,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
