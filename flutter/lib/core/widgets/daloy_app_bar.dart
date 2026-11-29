import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_colors.dart';
import '../../config/app_sizes.dart';
import '../../config/app_strings.dart';
import '../../config/app_typography.dart';

/// Top App Bar for DALOY adhering to Material 3 tonal surface tokens.
class DaloyAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool showSettings;
  final Widget? leading;

  const DaloyAppBar({
    super.key,
    this.showSettings = true,
    this.leading,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60.0);

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;

    return AppBar(
      automaticallyImplyLeading: false,
      leading: leading,
      titleSpacing: AppSizes.screenMargin,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34.0,
            height: 34.0,
            decoration: BoxDecoration(
              color: c.primaryContainer,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Center(
              child: Icon(
                Icons.water_drop_rounded,
                color: c.onPrimaryContainer,
                size: 20.0,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.spaceSm + 2),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                AppStrings.appName,
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: c.onSurface,
                ),
              ),
              Text(
                'Flood & Road Advisory',
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 10.0,
                  color: c.onSurfaceVariant,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        if (showSettings)
          Padding(
            padding: const EdgeInsets.only(right: AppSizes.screenMargin - 8.0),
            child: IconButton(
              icon: Icon(
                Icons.settings_outlined,
                color: c.onSurfaceVariant,
                size: 23.0,
              ),
              tooltip: AppStrings.navSettings,
              onPressed: () => context.push('/settings'),
            ),
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1.0),
        child: Container(
          color: c.outlineVariant.withValues(alpha: 0.6),
          height: 1.0,
        ),
      ),
    );
  }
}
