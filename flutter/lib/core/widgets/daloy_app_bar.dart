import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_colors.dart';
import '../../config/app_sizes.dart';
import '../../config/app_strings.dart';
import '../../config/app_typography.dart';

/// Top App Bar for DALOY adhering to Option 1:
/// - Left: [Placeholder Logo Mark] + "DALOY" title
/// - Right: Settings Action Icon (navigates to Settings & About)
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
    return AppBar(
      automaticallyImplyLeading: false,
      leading: leading,
      titleSpacing: AppSizes.screenMargin,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // --- Logo Icon Badge Placeholder ---
          // Designed to easily be swapped for SVG / PNG asset in assets/
          Container(
            width: 34.0,
            height: 34.0,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
              borderRadius: BorderRadius.circular(9.0),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x220277BD),
                  blurRadius: 6.0,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.water_drop_rounded,
                color: Colors.white,
                size: 20.0,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.spaceSm + 2),

          // --- Brand Title ---
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                AppStrings.appName,
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: AppColors.primaryDark,
                ),
              ),
              Text(
                'Flood & Road Advisory',
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 10.0,
                  color: AppColors.textSecondary,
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
              icon: const Icon(
                Icons.settings_outlined,
                color: AppColors.textSecondary,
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
          color: AppColors.cardBorder,
          height: 1.0,
        ),
      ),
    );
  }
}
