import 'package:flutter/material.dart';
import '../../config/app_colors.dart';

/// Reusable solid Material 3 floating surface (`surfaceContainerHigh`).
///
/// Uses zero `BackdropFilter` blur, subtle tonal shadow in Light Mode only, and
/// zero drop shadows in Dark Mode (relying on tonal contrast and an optional
/// subtle `outlineVariant` border).
class FloatingSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius? borderRadius;
  final BoxShape shape;
  final bool showBorder;
  final EdgeInsetsGeometry? padding;
  final Color? color;

  const FloatingSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.showBorder = false,
    this.padding,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;
    final isDark = context.isDarkMode;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? c.surfaceHigh,
        shape: shape,
        borderRadius: shape == BoxShape.circle ? null : borderRadius,
        border: (isDark || showBorder)
            ? Border.all(
                color: c.outlineVariant.withValues(alpha: 0.6),
                width: 1.0,
              )
            : null,
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: c.overlayShadow,
                  blurRadius: 12.0,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );
  }
}
