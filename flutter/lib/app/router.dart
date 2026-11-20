import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../config/app_strings.dart';
import '../config/app_theme.dart';
import '../core/widgets/daloy_app_bar.dart';
import '../data/repositories/station_repository.dart';
import '../features/history/screens/history_screen.dart';
import '../features/history/screens/station_history_detail_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/map/screens/map_screen.dart';
import '../features/settings/screens/about_screen.dart';
import '../features/settings/screens/settings_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Declarative GoRouter configuration supporting bottom tab navigation and deep linking.
final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/home',
  routes: [
    // --- Stateful Shell Route for Bottom Navigation ---
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return Scaffold(
          appBar: const DaloyAppBar(),
          body: navigationShell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: (index) {
              // When the Map tab is tapped, clear any selected station so the
              // map shows an overview of all nodes instead of the last focused one.
              if (index == 1) {
                ProviderScope.containerOf(context)
                    .read(selectedStationIdProvider.notifier)
                    .state = null;
              }
              navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              );
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: AppStrings.navHome,
              ),
              NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map_rounded),
                label: AppStrings.navMap,
              ),
              NavigationDestination(
                icon: Icon(Icons.timeline_rounded),
                selectedIcon: Icon(Icons.timeline_rounded),
                label: AppStrings.navHistory,
              ),
            ],
          ),
        );
      },
      branches: [
        // Tab 1: Home
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),

        // Tab 2: Map
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/map',
              builder: (context, state) => const MapScreen(),
            ),
          ],
        ),

        // Tab 3: History
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/history',
              builder: (context, state) => const HistoryScreen(),
            ),
          ],
        ),
      ],
    ),

    // --- Sub-Pages (Pushed above Bottom Nav) ---
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/history/detail/:id',
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? 'station-01';
        return StationHistoryDetailScreen(stationId: id);
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
      routes: [
        GoRoute(
          parentNavigatorKey: _rootNavigatorKey,
          path: 'about',
          builder: (context, state) => const AboutScreen(),
        ),
      ],
    ),
  ],
);
