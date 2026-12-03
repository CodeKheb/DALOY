import 'package:daloy/config/app_theme.dart';
import 'package:daloy/core/domain/relative_time_formatter.dart';
import 'package:daloy/core/models/data_freshness.dart';
import 'package:daloy/core/models/monitoring_station.dart';
import 'package:daloy/core/models/road_condition.dart';
import 'package:daloy/core/widgets/relative_time_builder.dart';
import 'package:daloy/features/home/widgets/station_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 3, 22, 48, 30);

  group('formatRelativeAge', () {
    test('<= 10s and not stale returns Just now', () {
      expect(
        formatRelativeAge(
          now.subtract(const Duration(seconds: 5)),
          now: now,
        ),
        'Just now',
      );
      expect(
        formatRelativeAge(
          now.subtract(const Duration(seconds: 10)),
          now: now,
        ),
        'Just now',
      );
    });

    test('<= 10s but isStale returns >10s (never Just now)', () {
      expect(
        formatRelativeAge(
          now.subtract(const Duration(seconds: 10)),
          isStale: true,
          now: now,
        ),
        '>10s',
      );
    });

    test('11s..59s returns >10s', () {
      expect(
        formatRelativeAge(
          now.subtract(const Duration(seconds: 11)),
          now: now,
        ),
        '>10s',
      );
      expect(
        formatRelativeAge(
          now.subtract(const Duration(seconds: 59)),
          isStale: true,
          now: now,
        ),
        '>10s',
      );
    });

    test('60s..59m59s uses minute-based labels', () {
      expect(
        formatRelativeAge(
          now.subtract(const Duration(minutes: 1)),
          now: now,
        ),
        '1 min ago',
      );
      expect(
        formatRelativeAge(
          now.subtract(const Duration(minutes: 2, seconds: 40)),
          isStale: true,
          now: now,
        ),
        '2 min ago',
      );
      expect(
        formatRelativeAge(
          now.subtract(const Duration(minutes: 2)),
          includeAgo: false,
          now: now,
        ),
        '2 min',
      );
    });

    test('hours and days format as expected', () {
      expect(
        formatRelativeAge(
          now.subtract(const Duration(hours: 1, minutes: 5)),
          now: now,
        ),
        '1h 5m ago',
      );
      expect(
        formatRelativeAge(
          now.subtract(const Duration(days: 2, hours: 3)),
          now: now,
        ),
        '2d ago',
      );
    });
  });

  group('nextRelativeAgeTickDelay', () {
    test('returns remaining time until next minute boundary', () {
      expect(
        nextRelativeAgeTickDelay(
          now.subtract(const Duration(seconds: 10)),
          now: now,
        ),
        const Duration(seconds: 50),
      );
      expect(
        nextRelativeAgeTickDelay(
          now.subtract(const Duration(minutes: 1, seconds: 15)),
          now: now,
        ),
        const Duration(seconds: 45),
      );
      expect(
        nextRelativeAgeTickDelay(
          now.subtract(const Duration(minutes: 2)),
          now: now,
        ),
        const Duration(minutes: 1),
      );
    });
  });

  group('RelativeTimeBuilder and StationCard', () {
    testWidgets('StationCard shows >10s (Stale) instead of Just now (Stale)',
        (tester) async {
      final station = MonitoringStation(
        id: 'POINT-001',
        name: 'Sibacan Bridge',
        municipality: 'Balanga City',
        latitude: 0.0,
        longitude: 0.0,
        roadCondition: RoadCondition.safe,
        freshness: DataFreshness.stale,
        currentWaterLevelCm: 2.0,
        cautionThresholdCm: 5.0,
        dangerThresholdCm: 10.0,
        thresholdsOfficiallyValidated: false,
        waterStage: 'Safe',
        trend: 'Stable',
        rateOfRiseCmPerHour: 0.0,
        lastUpdated: DateTime.now().subtract(const Duration(seconds: 12)),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: StationCard(station: station, onTap: () {}),
            ),
          ),
        ),
      );

      expect(find.text('>10s (Stale)'), findsOneWidget);
      expect(find.text('Just now (Stale)'), findsNothing);
    });

    testWidgets(
        'RelativeTimeBuilder automatically ticks from >10s (Stale) to 1 min ago (Stale) and 2 min ago (Stale)',
        (tester) async {
      final base = DateTime(2026, 12, 3, 22, 48, 0);
      var currentTime = base.add(const Duration(seconds: 12));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RelativeTimeBuilder(
              timestamp: base,
              clock: () => currentTime,
              builder: (context, now) => Text(
                '${formatRelativeAge(base, isStale: true, now: now)} (Stale)',
              ),
            ),
          ),
        ),
      );

      expect(find.text('>10s (Stale)'), findsOneWidget);

      // Advance 48s to reach 1 minute elapsed -> timer fires and updates.
      currentTime = base.add(const Duration(minutes: 1));
      await tester.pump(const Duration(seconds: 48));
      expect(find.text('1 min ago (Stale)'), findsOneWidget);

      // Advance another 1 minute -> timer fires and updates.
      currentTime = base.add(const Duration(minutes: 2));
      await tester.pump(const Duration(minutes: 1));
      expect(find.text('2 min ago (Stale)'), findsOneWidget);
    });
  });
}
