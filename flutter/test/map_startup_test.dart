import 'dart:async';

import 'package:daloy/config/app_theme.dart';
import 'package:daloy/core/models/monitoring_station.dart';
import 'package:daloy/data/repositories/station_repository.dart';
import 'package:daloy/features/map/screens/map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'MapScreen mounts FlutterMap immediately while stationsProvider is still loading',
    (WidgetTester tester) async {
      dotenv.loadFromString(envString: 'USE_MOCK=true');
      final controller = StreamController<List<MonitoringStation>>();
      addTearDown(controller.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            stationsProvider.overrideWith((ref) => controller.stream),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            home: const MapScreen(),
          ),
        ),
      );

      // Frame 1: FlutterMap should already be mounted alongside the non-blocking
      // "Syncing sensors…" pill instead of blocking behind a full-screen spinner.
      await tester.pump();
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.text('Syncing sensors…'), findsOneWidget);
    },
  );
}
