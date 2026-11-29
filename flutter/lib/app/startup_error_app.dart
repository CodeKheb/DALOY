import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import '../config/app_strings.dart';
import '../config/app_theme.dart';
import '../config/app_typography.dart';

/// Honest startup failure screen.
///
/// Shown when runtime configuration is missing or Firebase cannot initialize,
/// instead of running a dashboard that would have no data or fabricated data.
/// Messages must only name configuration keys, never values.
class StartupErrorApp extends StatelessWidget {
  final String message;

  const StartupErrorApp({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: Builder(
        builder: (context) {
          final c = context.daloyColors;
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.settings_suggest_rounded,
                        size: 48,
                        color: c.caution,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Configuration required',
                        style: AppTypography.titleLarge.copyWith(
                          color: c.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium.copyWith(
                          color: c.onSurface,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Fill in flutter/.env using .env.example as the template, '
                        'then restart the app.',
                        textAlign: TextAlign.center,
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 12,
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
