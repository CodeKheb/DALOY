import 'package:daloy/config/app_theme.dart';
import 'package:daloy/core/models/data_freshness.dart';
import 'package:daloy/core/models/monitoring_station.dart';
import 'package:daloy/core/models/road_condition.dart';
import 'package:daloy/core/models/water_reading.dart';
import 'package:daloy/core/widgets/floating_island_dock.dart';
import 'package:daloy/core/widgets/freshness_badge.dart';
import 'package:daloy/core/widgets/road_condition_badge.dart';
import 'package:daloy/data/repositories/station_repository.dart';
import 'package:daloy/features/history/screens/history_screen.dart';
import 'package:daloy/features/history/screens/station_history_detail_screen.dart';
import 'package:daloy/features/home/screens/home_screen.dart';
import 'package:daloy/features/home/widgets/station_card.dart';
import 'package:daloy/features/map/widgets/station_bottom_sheet.dart';
import 'package:daloy/features/search/screens/search_screen.dart';
import 'package:daloy/features/settings/screens/about_screen.dart';
import 'package:daloy/features/settings/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Narrow-screen layout overflow guardrail suite.
///
/// Any `RenderFlex overflowed` error thrown by Flutter while rendering a widget
/// automatically fails the test, preventing regressions on narrow Android
/// viewports (320 dp – 360 dp) with long telemetry strings.
void main() {
  const narrowSizes = <Size>[
    Size(320, 568), // Small phone / zoomed Android Display Size
    Size(360, 800), // Common narrow Android viewport
    Size(390, 844), // Standard phone viewport
  ];

  final now = DateTime.now();

  final stressStations = <MonitoringStation>[
    // Matches the exact screenshot scenario: stale safe reading + Unknown trend.
    MonitoringStation(
      id: 'stress-stale-safe',
      name: 'Sibacan Low-Lying Corridor',
      municipality: 'Balanga City, Bataan',
      latitude: 0.0,
      longitude: 0.0,
      roadCondition: RoadCondition.safe,
      freshness: DataFreshness.stale,
      currentWaterLevelCm: 38.0,
      cautionThresholdCm: 45.0,
      dangerThresholdCm: 80.0,
      thresholdsOfficiallyValidated: false,
      waterStage: 'Normal',
      trend: 'Unknown',
      rateOfRiseCmPerHour: 0.0,
      lastUpdated: now.subtract(const Duration(hours: 3, minutes: 25)),
      historicalReadings: [
        WaterReading(
          timestamp: now.subtract(const Duration(hours: 4)),
          waterLevelCm: 35.0,
        ),
        WaterReading(
          timestamp: now.subtract(const Duration(hours: 3, minutes: 25)),
          waterLevelCm: 38.0,
        ),
      ],
    ),
    // Worst-case 3-digit water level + long station name + long stale timestamp.
    MonitoringStation(
      id: 'stress-long-not-passable',
      name: 'Sibacan Northbound Floodway Bridge & Culvert Crossing',
      municipality: 'Balanga City, Bataan',
      latitude: 0.0,
      longitude: 0.0,
      roadCondition: RoadCondition.notPassable,
      freshness: DataFreshness.stale,
      currentWaterLevelCm: 128.4,
      cautionThresholdCm: 45.0,
      dangerThresholdCm: 80.0,
      thresholdsOfficiallyValidated: false,
      waterStage: 'Critical Flood Level',
      trend: 'Receding',
      rateOfRiseCmPerHour: 12.5,
      lastUpdated: now.subtract(const Duration(hours: 23, minutes: 59)),
      historicalReadings: [
        WaterReading(
          timestamp: now.subtract(const Duration(hours: 2)),
          waterLevelCm: 112.0,
        ),
        WaterReading(
          timestamp: now.subtract(const Duration(hours: 1)),
          waterLevelCm: 134.8,
        ),
        WaterReading(
          timestamp: now,
          waterLevelCm: 128.4,
        ),
      ],
    ),
    // Unavailable reading with null level and timestamp.
    const MonitoringStation(
      id: 'stress-unavailable',
      name: 'Sibacan Riverside Access Road',
      municipality: 'Balanga City, Bataan',
      latitude: 0.0,
      longitude: 0.0,
      roadCondition: null,
      freshness: DataFreshness.unavailable,
      currentWaterLevelCm: null,
      cautionThresholdCm: null,
      dangerThresholdCm: null,
      thresholdsOfficiallyValidated: false,
      waterStage: 'Unavailable',
      trend: 'Unknown',
      rateOfRiseCmPerHour: 0.0,
      lastUpdated: null,
    ),
  ];

  setUpAll(() {
    dotenv.loadFromString(envString: 'USE_MOCK=true');
  });

  Future<void> pumpAtSize(
    WidgetTester tester,
    Size size,
    Widget child, {
    bool isOffline = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          stationsProvider.overrideWith((ref) => Stream.value(stressStations)),
          stationByIdProvider.overrideWith(
            (ref, id) async =>
                stressStations.where((s) => s.id == id).firstOrNull,
          ),
          historyReadingsProvider.overrideWith(
            (ref, id) => Stream.value(
              stressStations
                      .where((s) => s.id == id)
                      .firstOrNull
                      ?.historicalReadings ??
                  const <WaterReading>[],
            ),
          ),
          connectivityProvider.overrideWith((ref) => Stream.value(!isOffline)),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: child,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  for (final size in narrowSizes) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('StationCard has no overflow at $label', (tester) async {
      await pumpAtSize(
        tester,
        size,
        Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              for (final station in stressStations)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: StationCard(station: station, onTap: () {}),
                ),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen (offline + stress stations) has no overflow at $label',
        (tester) async {
      await pumpAtSize(tester, size, const HomeScreen(), isOffline: true);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HistoryScreen (offline + stress stations) has no overflow at $label',
        (tester) async {
      await pumpAtSize(tester, size, const HistoryScreen(), isOffline: true);
      expect(tester.takeException(), isNull);
    });

    testWidgets('StationHistoryDetailScreen (expanded log) has no overflow at $label',
        (tester) async {
      await pumpAtSize(
        tester,
        size,
        const StationHistoryDetailScreen(stationId: 'stress-long-not-passable'),
      );
      await tester.ensureVisible(find.text('Log Entries'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log Entries'));
      await tester.pumpAndSettle();
      expect(find.text('112.0 cm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SearchScreen has no overflow at $label', (tester) async {
      await pumpAtSize(tester, size, const SearchScreen());
      expect(tester.takeException(), isNull);
    });

    testWidgets('StationBottomSheet has no overflow at $label', (tester) async {
      await pumpAtSize(
        tester,
        size,
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                for (final station in stressStations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: StationBottomSheet(
                      station: station,
                      onClose: () {},
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('SettingsScreen, AboutScreen, and dock have no overflow at $label',
        (tester) async {
      await pumpAtSize(tester, size, const SettingsScreen());
      expect(tester.takeException(), isNull);

      await pumpAtSize(tester, size, const AboutScreen());
      expect(tester.takeException(), isNull);

      await pumpAtSize(
        tester,
        size,
        Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: FloatingIslandDock(
              selectedIndex: 1,
              onDestinationSelected: (_) {},
              onSettingsTap: () {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Reusable badges do not overflow in tight 150dp containers',
      (tester) async {
    await pumpAtSize(
      tester,
      const Size(320, 568),
      Scaffold(
        body: Center(
          child: SizedBox(
            width: 150,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FreshnessBadge(
                  freshness: DataFreshness.stale,
                  lastUpdated:
                      now.subtract(const Duration(hours: 23, minutes: 59)),
                ),
                const SizedBox(height: 8),
                const FreshnessBadge(
                  freshness: DataFreshness.unavailable,
                  lastUpdated: null,
                ),
                const SizedBox(height: 8),
                const RoadConditionBadge(
                  condition: RoadCondition.safe,
                  freshness: DataFreshness.stale,
                  showDescription: true,
                ),
                const SizedBox(height: 8),
                const RoadConditionBadge(
                  condition: null,
                  freshness: DataFreshness.unavailable,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
