import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_strings.dart';
import '../config/app_theme.dart';
import 'router.dart';

/// Root Application Widget for DALOY.
class DaloyApp extends StatelessWidget {
  const DaloyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderScope(child: _DaloyMaterialApp());
  }
}

class _DaloyMaterialApp extends ConsumerWidget {
  const _DaloyMaterialApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: appRouter,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.noScaling,
          ),
          child: child!,
        );
      },
    );
  }
}
