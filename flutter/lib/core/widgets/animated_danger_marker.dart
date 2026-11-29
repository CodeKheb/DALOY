import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../models/road_condition.dart';

/// Renders map markers:
/// - Safe: Static solid marker with check icon
/// - Caution & Not Passable: 1.8s expanding and fading radar pulse halo (1.0x → 2.5x, opacity 0.6 → 0.0)
class AnimatedDangerMarker extends StatefulWidget {
  /// `null` renders a neutral unavailable marker with no pulse.
  final RoadCondition? condition;
  final bool isSelected;
  final VoidCallback? onTap;

  const AnimatedDangerMarker({
    super.key,
    required this.condition,
    this.isSelected = false,
    this.onTap,
  });

  @override
  State<AnimatedDangerMarker> createState() => _AnimatedDangerMarkerState();
}

class _AnimatedDangerMarkerState extends State<AnimatedDangerMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 2.5).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _opacityAnimation = Tween<double>(begin: 0.6, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    if (_isDangerous(widget.condition)) {
      _controller.repeat();
    }
  }

  static bool _isDangerous(RoadCondition? condition) =>
      condition?.isDangerous ?? false;

  @override
  void didUpdateWidget(covariant AnimatedDangerMarker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isDangerous(widget.condition) && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!_isDangerous(widget.condition) && _controller.isAnimating) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final isDark = context.isDarkMode;
    final condition = widget.condition;
    final Color markerColor = condition?.colorFor(c) ?? c.unavailable;
    final IconData markerIcon = condition?.icon ?? Icons.cloud_off_rounded;
    final bool isDangerous = _isDangerous(condition);

    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: SizedBox(
          width: 54.0,
          height: 54.0,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // --- Pulsing Halo (Only for Dangerous Locations) ---
              if (isDangerous)
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _scaleAnimation.value,
                      child: Container(
                        width: 28.0,
                        height: 28.0,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: markerColor.withValues(
                            alpha: _opacityAnimation.value,
                          ),
                        ),
                      ),
                    );
                  },
                ),

              // --- Core Marker Badge ---
              Container(
                width: widget.isSelected ? 36.0 : 30.0,
                height: widget.isSelected ? 36.0 : 30.0,
                decoration: BoxDecoration(
                  color: markerColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: c.mapCasing,
                    width: 2.5,
                  ),
                  boxShadow: isDark
                      ? const []
                      : [
                          BoxShadow(
                            color: markerColor.withValues(alpha: 0.4),
                            blurRadius: 8.0,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
                child: Center(
                  child: Icon(
                    markerIcon,
                    color: c.mapCasing,
                    size: widget.isSelected ? 20.0 : 16.0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
