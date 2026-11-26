import 'package:flutter/material.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';

/// Floating legend badge overlaid on the map explaining road network overlay colors.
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
    return Material(
      color: Colors.transparent,
      child: AnimatedCrossFade(
        duration: const Duration(milliseconds: 200),
        crossFadeState:
            _isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
        firstChild: _buildCollapsedBadge(),
        secondChild: _buildExpandedCard(),
      ),
    );
  }

  Widget _buildCollapsedBadge() {
    return InkWell(
      onTap: _toggleExpanded,
      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          border: Border.all(color: AppColors.cardBorder, width: 1.0),
          boxShadow: const [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 4.0,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.layers_outlined,
              size: 14.0,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: AppSizes.spaceXs),
            Text(
              'Legend',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandedCard() {
    return Container(
      width: 210.0,
      padding: const EdgeInsets.all(AppSizes.spaceSm),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.cardBorder, width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 6.0,
            offset: Offset(0, 2),
          ),
        ],
      ),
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
                  color: AppColors.textPrimary,
                ),
              ),
              InkWell(
                onTap: _toggleExpanded,
                borderRadius: BorderRadius.circular(10.0),
                child: const Padding(
                  padding: EdgeInsets.all(2.0),
                  child: Icon(
                    Icons.close_rounded,
                    size: 14.0,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          _buildLegendRow(
            indicator: _buildColorDot(AppColors.safe),
            label: AppStrings.conditionSafe,
          ),
          const SizedBox(height: 4.0),
          _buildLegendRow(
            indicator: _buildColorDot(AppColors.caution),
            label: AppStrings.conditionCaution,
          ),
          const SizedBox(height: 4.0),
          _buildLegendRow(
            indicator: _buildColorDot(AppColors.notPassable),
            label: AppStrings.conditionNotPassable,
          ),
          const SizedBox(height: 4.0),
          _buildLegendRow(
            indicator: _buildDashedIndicator(),
            label: 'Unavailable / Stale',
          ),
          const Divider(height: 12.0, color: AppColors.divider),
          _buildLegendRow(
            indicator: _buildLineIndicator(AppColors.primary),
            label: 'Sibacan Roads',
          ),
          const SizedBox(height: 4.0),
          _buildLegendRow(
            indicator: _buildLineIndicator(const Color(0xFF64748B)),
            label: 'Outside Sibacan',
          ),
          const SizedBox(height: 4.0),
          _buildLegendRow(
            indicator: _buildDottedIndicator(const Color(0xFF94A3B8)),
            label: 'Private / Service Roads',
          ),
        ],
      ),
    );
  }

  Widget _buildLegendRow({required Widget indicator, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 18.0, child: Center(child: indicator)),
        const SizedBox(width: AppSizes.spaceXs + 2.0),
        Expanded(
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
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

  Widget _buildDashedIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 4.0,
          height: 2.5,
          decoration: BoxDecoration(
            color: AppColors.unavailable,
            borderRadius: BorderRadius.circular(1.0),
          ),
        ),
        const SizedBox(width: 2.0),
        Container(
          width: 4.0,
          height: 2.5,
          decoration: BoxDecoration(
            color: AppColors.unavailable,
            borderRadius: BorderRadius.circular(1.0),
          ),
        ),
        const SizedBox(width: 2.0),
        Container(
          width: 4.0,
          height: 2.5,
          decoration: BoxDecoration(
            color: AppColors.unavailable,
            borderRadius: BorderRadius.circular(1.0),
          ),
        ),
      ],
    );
  }
}
