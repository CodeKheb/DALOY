import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_theme.dart';
import '../../../config/app_typography.dart';

/// Material 3 Settings screen hosting appearance (Dark Mode toggle), system
/// configuration metadata, and entry to About DALOY.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.daloyColors;
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: c.surface,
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
          // --- Appearance Section ---
          Text(
            'APPEARANCE',
            style: AppTypography.microLabel.copyWith(color: c.primary),
          ),
          const SizedBox(height: AppSizes.spaceSm),
          Card(
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 6.0,
              ),
              secondary: Container(
                width: 40.0,
                height: 40.0,
                decoration: BoxDecoration(
                  color: c.primaryContainer,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  color: c.onPrimaryContainer,
                ),
              ),
              title: Text(
                'Dark Mode',
                style: AppTypography.labelLarge.copyWith(
                  fontSize: 16.0,
                  color: c.onSurface,
                ),
              ),
              subtitle: Text(
                'Follows system by default',
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: 12.5,
                  color: c.onSurfaceVariant,
                ),
              ),
              value: isDark,
              onChanged: (value) {
                ref.read(themeModeProvider.notifier).state =
                    value ? ThemeMode.dark : ThemeMode.light;
              },
            ),
          ),
          const SizedBox(height: AppSizes.spaceXl),

          // --- Research & Documentation Section ---
          Text(
            'RESEARCH & DOCUMENTATION',
            style: AppTypography.microLabel.copyWith(color: c.primary),
          ),
          const SizedBox(height: AppSizes.spaceSm),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              leading: Container(
                width: 40.0,
                height: 40.0,
                decoration: BoxDecoration(
                  color: c.primaryContainer,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Icon(
                  Icons.info_outline_rounded,
                  color: c.onPrimaryContainer,
                ),
              ),
              title: Text(
                'About DALOY',
                style: AppTypography.labelLarge.copyWith(
                  fontSize: 16.0,
                  color: c.onSurface,
                ),
              ),
              subtitle: Text(
                'Research objectives, scope, team, and academic adviser',
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: 12.5,
                  color: c.onSurfaceVariant,
                ),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: c.onSurfaceVariant,
              ),
              onTap: () => context.push('/settings/about'),
            ),
          ),
          const SizedBox(height: AppSizes.spaceXl),

          // --- Telemetry & System Preferences ---
          Text(
            'SYSTEM CONFIGURATION',
            style: AppTypography.microLabel.copyWith(color: c.primary),
          ),
          const SizedBox(height: AppSizes.spaceSm),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  title: const Text('Data Mode'),
                  subtitle: Text(
                    'Decoupled Mock Repository (ESP32/Firebase Ready)',
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 12.5,
                      color: c.onSurfaceVariant,
                    ),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 4.0,
                    ),
                    decoration: BoxDecoration(
                      color: c.secondaryContainer,
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Text(
                      'Mock Stage',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11.0,
                        fontWeight: FontWeight.bold,
                        color: c.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Measurement Unit'),
                  subtitle: Text(
                    'Metric (Centimeters & Meters)',
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 12.5,
                      color: c.onSurfaceVariant,
                    ),
                  ),
                  trailing: Icon(
                    Icons.check_rounded,
                    color: c.primary,
                    size: 20,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Map Source'),
                  subtitle: Text(
                    'CARTO Voyager / Dark Matter (OSM data)',
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 12.5,
                      color: c.onSurfaceVariant,
                    ),
                  ),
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
                  style: AppTypography.labelMedium.copyWith(
                    color: c.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  'Research Project Prototype',
                  style: AppTypography.labelSmall.copyWith(
                    color: c.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
