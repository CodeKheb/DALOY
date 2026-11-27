import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../config/app_colors.dart';
import '../../config/app_sizes.dart';
import '../../config/app_strings.dart';
import '../../config/app_typography.dart';

/// Allows temporarily re-expanding the floating dock while a route card is
/// active on the Map screen.
final dockExpandedOverrideProvider = StateProvider<bool>((ref) => false);

/// Floating island bottom navigation dock paired with a separate circular
/// Settings island on the right.
class FloatingIslandDock extends StatefulWidget {
  static const double dockHeight = 62.0;
  static const double bottomMargin = 16.0;

  /// Total bottom clearance occupied by the dock and system bottom inset.
  static double totalBottomClearance(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + dockHeight + bottomMargin;

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onSettingsTap;

  const FloatingIslandDock({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onSettingsTap,
  });

  static const List<BoxShadow> _islandShadow = [
    BoxShadow(
      color: Color(0x140F172A),
      blurRadius: 16.0,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 4.0,
      offset: Offset(0, 2),
    ),
  ];

  @override
  State<FloatingIslandDock> createState() => _FloatingIslandDockState();
}

class _FloatingIslandDockState extends State<FloatingIslandDock> {
  bool _isDockPressed = false;

  static const List<_DockDestination> _destinations = [
    _DockDestination(
      icon: Icons.map_outlined,
      selectedIcon: Icons.map_rounded,
      label: AppStrings.navMap,
    ),
    _DockDestination(
      icon: Icons.sensors_outlined,
      selectedIcon: Icons.sensors_rounded,
      label: AppStrings.navMonitoring,
    ),
    _DockDestination(
      icon: Icons.timeline_rounded,
      selectedIcon: Icons.timeline_rounded,
      label: AppStrings.navHistory,
    ),
  ];

  void _setDockPressed(bool pressed) {
    if (_isDockPressed == pressed) return;
    setState(() => _isDockPressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        0,
        AppSizes.screenMargin,
        bottomInset + FloatingIslandDock.bottomMargin,
      ),
      child: Row(
        children: [
          // --- Main Navigation Pill Island ---
          Expanded(
            child: AnimatedScale(
              scale: _isDockPressed ? 1.035 : 1.0,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutBack,
              child: Container(
                height: FloatingIslandDock.dockHeight,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius:
                      BorderRadius.circular(FloatingIslandDock.dockHeight / 2),
                  border: Border.all(
                    color: AppColors.cardBorder,
                    width: AppSizes.borderWidth,
                  ),
                  boxShadow: FloatingIslandDock._islandShadow,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(5.0),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final itemWidth =
                          constraints.maxWidth / _destinations.length;
                      final clampedIndex = widget.selectedIndex
                          .clamp(0, _destinations.length - 1);

                      return Stack(
                        children: [
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            left: clampedIndex * itemWidth,
                            top: 0,
                            bottom: 0,
                            width: itemWidth,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer,
                                borderRadius: BorderRadius.circular(26.0),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              for (int i = 0; i < _destinations.length; i++)
                                Expanded(
                                  child: _DockTabItem(
                                    destination: _destinations[i],
                                    isSelected: widget.selectedIndex == i,
                                    onTap: () =>
                                        widget.onDestinationSelected(i),
                                    onPressChanged: _setDockPressed,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12.0),

          // --- Circular Settings Island ---
          SizedBox(
            width: FloatingIslandDock.dockHeight,
            height: FloatingIslandDock.dockHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.cardBorder,
                  width: AppSizes.borderWidth,
                ),
                boxShadow: FloatingIslandDock._islandShadow,
              ),
              child: Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: Tooltip(
                  message: AppStrings.navSettings,
                  child: InkWell(
                    onTap: widget.onSettingsTap,
                    child: const Center(
                      child: Icon(
                        Icons.settings_outlined,
                        color: AppColors.textSecondary,
                        size: 24.0,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact floating circle button shown on the right edge when the full dock
/// auto-collapses (e.g., while a route or station popup is active).
class CollapsedDockButton extends StatelessWidget {
  final bool isExpanded;
  final VoidCallback onTap;

  const CollapsedDockButton({
    super.key,
    required this.isExpanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44.0,
      height: 44.0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.cardBorder,
            width: AppSizes.borderWidth,
          ),
          boxShadow: FloatingIslandDock._islandShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: Tooltip(
            message: isExpanded ? 'Hide navigation' : 'Show navigation',
            child: InkWell(
              onTap: onTap,
              child: Center(
                child: Icon(
                  isExpanded ? Icons.close_rounded : Icons.apps_rounded,
                  color: AppColors.primary,
                  size: 20.0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockDestination {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _DockDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

class _DockTabItem extends StatelessWidget {
  final _DockDestination destination;
  final bool isSelected;
  final VoidCallback onTap;
  final ValueChanged<bool> onPressChanged;

  const _DockTabItem({
    required this.destination,
    required this.isSelected,
    required this.onTap,
    required this.onPressChanged,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.primary : AppColors.textSecondary;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onTapDown: (_) => onPressChanged(true),
      onTapUp: (_) => onPressChanged(false),
      onTapCancel: () => onPressChanged(false),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected ? destination.selectedIcon : destination.icon,
              color: color,
              size: 20.0,
            ),
            const SizedBox(height: 2.0),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              style: TextStyle(
                fontFamily: AppTypography.sansFont,
                fontFamilyFallback: AppTypography.sansFallbacks,
                fontSize: 11.0,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
                height: 1.1,
              ),
              child: Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
