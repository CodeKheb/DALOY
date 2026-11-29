import 'package:flutter/material.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';
import '../../../core/widgets/floating_surface.dart';

/// Floating Material 3 legend badge overlaid on the map explaining road
/// network overlay colors.
///
/// Features a self-managed collapsed/expanded state:
/// - Collapsed: Compact pill button with layers icon and "Legend" text.
/// - Expanded: Card detailing Safe, Caution, Not Passable, and Unavailable/Stale states.
class RoadLegendBadge extends StatefulWidget {
  const RoadLegendBadge({super.key});

  @override
  State<RoadLegendBadge> createState() => _RoadLegendBadgeState();
}

class _RoadLegendBadgeState extends State<RoadLegendBadge> {
  bool _isExpanded = false;

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;

    return Material(
      color: Colors.transparent,
      child: AnimatedCrossFade(
        duration: const Duration(milliseconds: 200),
        crossFadeState:
            _isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
        firstChild: _buildCollapsedBadge(c),
        secondChild: _buildExpandedCard(c),
      ),
    );
  }

  Widget _buildCollapsedBadge(DaloyColors c) {
    return FloatingSurface(
      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _toggleExpanded,
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 10.0,
              vertical: 6.0,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.layers_outlined,
                  size: 14.0,
                  color: c.onSurfaceVariant,
                ),
                const SizedBox(width: AppSizes.spaceXs),
                Text(
                  'Legend',
                  style: AppTypography.labelSmall.copyWith(
                    color: c.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedCard(DaloyColors c) {
    return FloatingSurface(
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      padding: const EdgeInsets.all(AppSizes.spaceSm + 2.0),
      child: SizedBox(
        width: 200.0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Road Passability',
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.bold,
                    color: c.onSurface,
                  ),
                ),
                InkWell(
                  onTap: _toggleExpanded,
                  borderRadius: BorderRadius.circular(10.0),
                  child: Padding(
                    padding: const EdgeInsets.all(2.0),
                    child: Icon(
                      Icons.close_rounded,
                      size: 14.0,
                      color: c.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6.0),
            _buildLegendRow(
              c,
              indicator: _buildColorDot(c.safe),
              label: AppStrings.conditionSafe,
            ),
            const SizedBox(height: 4.0),
            _buildLegendRow(
              c,
              indicator: _buildColorDot(c.caution),
              label: AppStrings.conditionCaution,
            ),
            const SizedBox(height: 4.0),
            _buildLegendRow(
              c,
              indicator: _buildColorDot(c.notPassable),
              label: AppStrings.conditionNotPassable,
            ),
            const SizedBox(height: 4.0),
            _buildLegendRow(
              c,
              indicator: _buildDashedIndicator(c),
              label: 'Unavailable / Stale',
            ),
            const Divider(height: 12.0),
            _buildLegendRow(
              c,
              indicator: _buildLineIndicator(c.primary),
              label: 'Sibacan Roads',
            ),
            const SizedBox(height: 4.0),
            _buildLegendRow(
              c,
              indicator: _buildLineIndicator(c.mapMutedRoad),
              label: 'Outside Sibacan',
            ),
            const SizedBox(height: 4.0),
            _buildLegendRow(
              c,
              indicator: _buildDottedIndicator(c.textMuted),
              label: 'Private / Service Roads',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendRow(
    DaloyColors c, {
    required Widget indicator,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 18.0, child: Center(child: indicator)),
        const SizedBox(width: AppSizes.spaceXs + 2.0),
        Expanded(
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: c.onSurfaceVariant,
              fontSize: 10.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildColorDot(Color color) {
    return Container(
      width: 8.0,
      height: 8.0,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildLineIndicator(Color color) {
    return Container(
      width: 14.0,
      height: 3.0,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(1.5),
      ),
    );
  }

  Widget _buildDottedIndicator(Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 2.5),
          Container(
            width: 3.0,
            height: 3.0,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDashedIndicator(DaloyColors c) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 4.0,
          height: 2.5,
          decoration: BoxDecoration(
            color: c.unavailable,
            borderRadius: BorderRadius.circular(1.0),
          ),
        ),
        const SizedBox(width: 2.0),
        Container(
          width: 4.0,
          height: 2.5,
          decoration: BoxDecoration(
            color: c.unavailable,
            borderRadius: BorderRadius.circular(1.0),
          ),
        ),
        const SizedBox(width: 2.0),
        Container(
          width: 4.0,
          height: 2.5,
          decoration: BoxDecoration(
            color: c.unavailable,
            borderRadius: BorderRadius.circular(1.0),
          ),
        ),
      ],
    );
  }
}
