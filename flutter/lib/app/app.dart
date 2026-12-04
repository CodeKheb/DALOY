import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_strings.dart';
import '../config/app_theme.dart';
import '../config/theme_mode_store.dart';
import 'router.dart';

/// Root Application Widget for DALOY.
class DaloyApp extends StatelessWidget {
  /// Device-backed theme preference supplied by `main.dart`.
  final ThemeModeStore? themeModeStore;

  const DaloyApp({super.key, this.themeModeStore});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        if (themeModeStore != null)
          themeModeStoreProvider.overrideWithValue(themeModeStore!),
      ],
      child: const _DaloyMaterialApp(),
    );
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
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.noScaling),
          child: child!,
        );
      },
    );
  }
}
