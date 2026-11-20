import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';

/// Settings screen hosting app preferences placeholders and entry to About DALOY.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.screenMargin,
          vertical: AppSizes.spaceLg,
        ),
        children: [
          // --- Research & Documentation Section ---
          Text(
            'Research & Documentation',
            style: AppTypography.titleMedium.copyWith(fontSize: 14.0, color: AppColors.primaryDark),
          ),
          const SizedBox(height: AppSizes.spaceSm),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              leading: Container(
                width: 40.0,
                height: 40.0,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: const Icon(Icons.info_outline_rounded, color: AppColors.primary),
              ),
              title: Text(
                'About DALOY',
                style: AppTypography.labelLarge.copyWith(fontSize: 16.0),
              ),
              subtitle: Text(
                'Research objectives, scope, team, and academic adviser',
                style: AppTypography.bodyMedium.copyWith(fontSize: 12.5),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              onTap: () => context.push('/settings/about'),
            ),
          ),
          const SizedBox(height: AppSizes.spaceXl),

          // --- Telemetry & System Preferences (Placeholders) ---
          Text(
            'System Configuration',
            style: AppTypography.titleMedium.copyWith(fontSize: 14.0, color: AppColors.primaryDark),
          ),
          const SizedBox(height: AppSizes.spaceSm),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Data Mode'),
                  subtitle: const Text('Decoupled Mock Repository (ESP32/Firebase Ready)'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(6.0),
                    ),
                    child: const Text(
                      'Mock Stage',
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                const ListTile(
                  title: Text('Measurement Unit'),
                  subtitle: Text('Metric (Centimeters & Meters)'),
                  trailing: Icon(Icons.check_rounded, color: AppColors.primary, size: 20),
                ),
                const Divider(height: 1),
                const ListTile(
                  title: Text('Map Source'),
                  subtitle: Text('OpenStreetMap raster tiles (flutter_map)'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.spaceXl),

          // --- App Version Footer ---
          Center(
            child: Column(
              children: [
                Text(
                  '${AppStrings.appName} ${AppStrings.appVersion}',
                  style: AppTypography.labelMedium.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 4.0),
                Text(
                  'Research Project Prototype',
                  style: AppTypography.labelSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
