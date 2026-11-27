import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../config/app_sizes.dart';
import '../core/widgets/floating_island_dock.dart';
import '../data/repositories/station_repository.dart';
import '../features/history/screens/history_screen.dart';
import '../features/history/screens/station_history_detail_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/map/providers/route_controller.dart';
import '../features/map/screens/map_screen.dart';
import '../features/search/screens/search_screen.dart';
import '../features/settings/screens/about_screen.dart';
import '../features/settings/screens/settings_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Declarative GoRouter configuration supporting floating island dock navigation
/// and deep linking.
final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/map',
  routes: [
    // --- Stateful Shell Route for Floating Island Dock Navigation ---
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return _DaloyShellScaffold(navigationShell: navigationShell);
      },
      branches: [
        // Tab 1: Map (Default Landing)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/map',
              builder: (context, state) => const MapScreen(),
            ),
          ],
        ),

        // Tab 2: Monitoring (Card Feed)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/monitoring',
              builder: (context, state) => const HomeScreen(),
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
      path: '/search',
      builder: (context, state) => const SearchScreen(),
    ),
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

class _DaloyShellScaffold extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const _DaloyShellScaffold({required this.navigationShell});

  @override
  ConsumerState<_DaloyShellScaffold> createState() =>
      _DaloyShellScaffoldState();
}

class _DaloyShellScaffoldState extends ConsumerState<_DaloyShellScaffold> {
  bool _dockExpandedOverride = false;

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(
      routeControllerProvider.select((s) => s.isPanelVisible),
      (_, _) {
        if (_dockExpandedOverride) {
          setState(() => _dockExpandedOverride = false);
        }
      },
    );
    ref.listen<bool>(
      isStationSheetOpenProvider,
      (_, _) {
        if (_dockExpandedOverride) {
          setState(() => _dockExpandedOverride = false);
        }
      },
    );

    final isRoutePanelVisible = ref.watch(
      routeControllerProvider.select((s) => s.isPanelVisible),
    );
    final isStationSheetOpen = ref.watch(isStationSheetOpenProvider);
    final shouldAutoCollapse = widget.navigationShell.currentIndex == 0 &&
        (isRoutePanelVisible || isStationSheetOpen);
    final showFullDock = !shouldAutoCollapse || _dockExpandedOverride;
    final topSafe = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: widget.navigationShell),
          Positioned(
            right: AppSizes.screenMargin,
            top: topSafe + 128.0,
            child: AnimatedScale(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              scale: shouldAutoCollapse ? 1.0 : 0.75,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: shouldAutoCollapse ? 1.0 : 0.0,
                child: IgnorePointer(
                  ignoring: !shouldAutoCollapse,
                  child: CollapsedDockButton(
                    isExpanded: _dockExpandedOverride,
                    onTap: () => setState(
                      () => _dockExpandedOverride = !_dockExpandedOverride,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              offset: showFullDock ? Offset.zero : const Offset(0, 1.5),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: showFullDock ? 1.0 : 0.0,
                child: IgnorePointer(
                  ignoring: !showFullDock,
                  child: FloatingIslandDock(
                    selectedIndex: widget.navigationShell.currentIndex,
                    onDestinationSelected: (index) {
                      if (_dockExpandedOverride) {
                        setState(() => _dockExpandedOverride = false);
                      }
                      // Map tab is default landing: clear any selected station
                      // so the map shows an overview of all nodes.
                      if (index == 0) {
                        ref.read(selectedStationIdProvider.notifier).state =
                            null;
                      }
                      widget.navigationShell.goBranch(
                        index,
                        initialLocation:
                            index == widget.navigationShell.currentIndex,
                      );
                    },
                    onSettingsTap: () {
                      if (_dockExpandedOverride) {
                        setState(() => _dockExpandedOverride = false);
                      }
                      context.push('/settings');
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
