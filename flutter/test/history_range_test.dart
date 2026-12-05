import 'package:daloy/config/app_theme.dart';
import 'package:daloy/core/domain/history_range.dart';
import 'package:daloy/core/models/data_freshness.dart';
import 'package:daloy/core/models/monitoring_station.dart';
import 'package:daloy/core/models/road_condition.dart';
import 'package:daloy/core/models/water_reading.dart';
import 'package:daloy/data/repositories/station_repository.dart';
import 'package:daloy/features/history/screens/station_history_detail_screen.dart';
import 'package:daloy/features/history/widgets/water_level_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

MonitoringStation _station() {
  return MonitoringStation(
    id: 'POINT-001',
    name: 'Sibacan Bridge',
    municipality: 'Balanga City',
    latitude: 14.689,
    longitude: 120.546,
    roadCondition: RoadCondition.caution,
    freshness: DataFreshness.current,
    currentWaterLevelCm: 7.4,
    cautionThresholdCm: 5.0,
    dangerThresholdCm: 10.0,
    thresholdsOfficiallyValidated: false,
    waterStage: 'Caution',
    trend: 'Stable',
    rateOfRiseCmPerHour: 0.0,
    lastUpdated: DateTime(2026, 12, 3, 22, 35),
  );
}

void main() {
  final now = DateTime(2026, 12, 3, 22, 35);

  group('HistoryRange helpers', () {
    test('filterReadingsByRange filters by 24h, 7d, and 30d cutoffs', () {
      final readings = [
        WaterReading(
          timestamp: now.subtract(const Duration(days: 31)),
          waterLevelCm: 2.0,
        ),
        WaterReading(
          timestamp: now.subtract(const Duration(days: 30)),
          waterLevelCm: 3.0,
        ),
        WaterReading(
          timestamp: now.subtract(const Duration(days: 8)),
          waterLevelCm: 4.0,
        ),
        WaterReading(
          timestamp: now.subtract(const Duration(days: 7)),
          waterLevelCm: 5.0,
        ),
        WaterReading(
          timestamp: now.subtract(const Duration(hours: 25)),
          waterLevelCm: 6.0,
        ),
        WaterReading(
          timestamp: now.subtract(const Duration(hours: 24)),
          waterLevelCm: 7.0,
        ),
        WaterReading(
          timestamp: now.subtract(const Duration(hours: 2)),
          waterLevelCm: 8.0,
        ),
      ];

      expect(
        filterReadingsByRange(readings, HistoryRange.last24Hours, now: now)
            .map((r) => r.waterLevelCm)
            .toList(),
        [7.0, 8.0],
      );
      expect(
        filterReadingsByRange(readings, HistoryRange.last7Days, now: now)
            .map((r) => r.waterLevelCm)
            .toList(),
        [5.0, 6.0, 7.0, 8.0],
      );
      expect(
        filterReadingsByRange(readings, HistoryRange.last30Days, now: now)
            .map((r) => r.waterLevelCm)
            .toList(),
        [3.0, 4.0, 5.0, 6.0, 7.0, 8.0],
      );
    });

    test('computePeakWaterLevel returns null when empty and max otherwise', () {
      expect(computePeakWaterLevel(const []), isNull);
      expect(
        computePeakWaterLevel([
          WaterReading(timestamp: now, waterLevelCm: 4.2),
          WaterReading(timestamp: now, waterLevelCm: 9.3),
          WaterReading(timestamp: now, waterLevelCm: 7.4),
        ]),
        9.3,
      );
    });

    test('computeTrendRateCmPerHour handles insufficient, rising, receding, flat',
        () {
      expect(computeTrendRateCmPerHour(const []), isNull);
      expect(
        computeTrendRateCmPerHour([
          WaterReading(timestamp: now, waterLevelCm: 5.0),
        ]),
        isNull,
      );
      expect(
        computeTrendRateCmPerHour([
          WaterReading(
            timestamp: now.subtract(const Duration(seconds: 30)),
            waterLevelCm: 5.0,
          ),
          WaterReading(timestamp: now, waterLevelCm: 6.0),
        ]),
        isNull,
      );

      final rising = computeTrendRateCmPerHour([
        WaterReading(
          timestamp: now.subtract(const Duration(hours: 2)),
          waterLevelCm: 4.0,
        ),
        WaterReading(timestamp: now, waterLevelCm: 9.0),
      ]);
      expect(rising, closeTo(2.5, 0.0001));

      final receding = computeTrendRateCmPerHour([
        WaterReading(
          timestamp: now.subtract(const Duration(hours: 2)),
          waterLevelCm: 9.0,
        ),
        WaterReading(timestamp: now, waterLevelCm: 6.2),
      ]);
      expect(receding, closeTo(-1.4, 0.0001));

      final flat = computeTrendRateCmPerHour([
        WaterReading(
          timestamp: now.subtract(const Duration(hours: 2)),
          waterLevelCm: 5.0,
        ),
        WaterReading(timestamp: now, waterLevelCm: 5.0),
      ]);
      expect(flat, 0.0);
    });

    test('formatTrendRate handles null, near-zero, positive, and negative', () {
      expect(formatTrendRate(null), '-- cm/h');
      expect(formatTrendRate(0.0), '0.0 cm/h');
      expect(formatTrendRate(-0.01), '0.0 cm/h');
      expect(formatTrendRate(2.5), '+2.5 cm/h');
      expect(formatTrendRate(-1.4), '-1.4 cm/h');
    });

    test('formatHistoryTimestamp formats 24h vs multi-day timestamps', () {
      final dt = DateTime(2026, 12, 3, 9, 5);
      expect(formatHistoryTimestamp(dt, HistoryRange.last24Hours), '09:05');
      expect(formatHistoryTimestamp(dt, HistoryRange.last7Days), 'Dec 3');
      expect(
        formatHistoryTimestamp(
          dt,
          HistoryRange.last30Days,
          includeTimeForMultiDay: true,
        ),
        'Dec 3, 09:05',
      );
    });
  });

  group('StationHistoryDetailScreen range selector', () {
    testWidgets('switching 24h / 7d / 30d updates chart, peak, and trend rate',
        (tester) async {
      final reference = DateTime.now();
      final allReadings = [
        // 15 days ago: 2.0 cm (30d only)
        WaterReading(
          timestamp: reference.subtract(const Duration(days: 15)),
          waterLevelCm: 2.0,
        ),
        // 3 days ago: 14.5 cm (7d and 30d)
        WaterReading(
          timestamp: reference.subtract(const Duration(days: 3)),
          waterLevelCm: 14.5,
        ),
        // 2 hours ago: 5.4 cm (24h, 7d, 30d)
        WaterReading(
          timestamp: reference.subtract(const Duration(hours: 2)),
          waterLevelCm: 5.4,
        ),
        // Now: 7.4 cm -> 24h rate = +1.0 cm/h, peak = 7.4 cm
        WaterReading(
          timestamp: reference,
          waterLevelCm: 7.4,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            stationByIdProvider.overrideWith((ref, id) async => _station()),
            historyReadingsForRangeProvider.overrideWith(
              (ref, query) => Stream.value(
                filterReadingsByRange(allReadings, query.range, now: reference),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const StationHistoryDetailScreen(stationId: 'POINT-001'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 24h: peak 7.4 cm, rate +1.0 cm/h
      expect(find.text('PEAK (24H)'), findsOneWidget);
      expect(find.text('7.4 cm'), findsNWidgets(2)); // CURRENT and PEAK (24H)
      expect(find.text('+1.0 cm/h'), findsOneWidget);

      // Switch to 7d: peak 14.5 cm, rate (7.4 - 14.5) / 72h = -0.1 cm/h
      await tester.tap(find.text('7d'));
      await tester.pumpAndSettle();

      expect(find.text('PEAK (7D)'), findsOneWidget);
      expect(find.text('14.5 cm'), findsOneWidget);
      expect(find.text('-0.1 cm/h'), findsOneWidget);

      // Switch to 30d: peak 14.5 cm, rate (7.4 - 2.0) / 360h = 0.0 cm/h
      await tester.tap(find.text('30d'));
      await tester.pumpAndSettle();

      expect(find.text('PEAK (30D)'), findsOneWidget);
      expect(find.text('14.5 cm'), findsOneWidget);
      expect(find.text('0.0 cm/h'), findsOneWidget);
    });

    testWidgets('range selector remains visible when 24h has no readings',
        (tester) async {
      final reference = DateTime.now();
      final olderReadings = [
        WaterReading(
          timestamp: reference.subtract(const Duration(days: 3, hours: 2)),
          waterLevelCm: 6.0,
        ),
        WaterReading(
          timestamp: reference.subtract(const Duration(days: 3)),
          waterLevelCm: 11.0,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            stationByIdProvider.overrideWith((ref, id) async => _station()),
            historyReadingsForRangeProvider.overrideWith(
              (ref, query) => Stream.value(
                filterReadingsByRange(
                  olderReadings,
                  query.range,
                  now: reference,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const StationHistoryDetailScreen(stationId: 'POINT-001'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No readings in the last 24h.'), findsOneWidget);
      expect(find.text('-- cm/h'), findsOneWidget);
      expect(find.text('7d'), findsOneWidget);

      await tester.tap(find.text('7d'));
      await tester.pumpAndSettle();

      expect(find.text('PEAK (7D)'), findsOneWidget);
      expect(find.text('11.0 cm'), findsOneWidget);
      expect(find.text('+2.5 cm/h'), findsOneWidget);
    });
  });

  group('WaterLevelChart bottom-axis timestamp spacing', () {
    test('computeBottomAxisStep and shouldShowBottomAxisLabel cap dense logs',
        () {
      for (final count in [1, 2, 3, 4, 5, 6, 8, 18, 200, 500, 1000]) {
        for (final maxLabels in [2, 3, 4, 5]) {
          final step = computeBottomAxisStep(
            readingCount: count,
            maxLabels: maxLabels,
          );
          final shown = <int>[];
          for (var i = 0; i < count; i++) {
            if (shouldShowBottomAxisLabel(
              value: i.toDouble(),
              readingCount: count,
              step: step,
            )) {
              shown.add(i);
            }
          }

          expect(shown, isNotEmpty);
          expect(shown.first, 0);
          expect(shown.last, count - 1);
          expect(shown.length, lessThanOrEqualTo(maxLabels));

          if (shown.length >= 2 && count > maxLabels) {
            final minGap = (step * 0.6).ceil();
            for (var i = 1; i < shown.length; i++) {
              expect(
                shown[i] - shown[i - 1],
                greaterThanOrEqualTo(minGap),
                reason:
                    'Gap too small for count=$count maxLabels=$maxLabels shown=$shown',
              );
            }
          }
        }
      }
    });

    testWidgets(
      '200 readings at 5-second intervals render non-overlapping X-axis timestamps',
      (tester) async {
        final start = DateTime(2026, 12, 5, 15, 9, 0);
        final denseReadings = List<WaterReading>.generate(
          200,
          (i) => WaterReading(
            timestamp: start.add(Duration(seconds: i * 5)),
            waterLevelCm: (i % 25).toDouble(),
          ),
        );

        for (final width in [320.0, 360.0, 390.0]) {
          tester.view.physicalSize = Size(width, 600);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(20),
                  child: WaterLevelChart(
                    station: _station(),
                    readings: denseReadings,
                    selectedRange: HistoryRange.last24Hours,
                    onRangeChanged: (_) {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final labelFinder = find.descendant(
            of: find.byType(SideTitleWidget),
            matching: find.byType(Text),
          );
          final labelElements = labelFinder.evaluate().toList();
          expect(labelElements.length, inInclusiveRange(2, 4));

          final rects = labelElements
              .map((el) => tester.getRect(find.byElementPredicate((e) => e == el)))
              .toList()
            ..sort((a, b) => a.left.compareTo(b.left));

          for (var i = 1; i < rects.length; i++) {
            expect(
              rects[i - 1].right,
              lessThan(rects[i].left),
              reason:
                  'Bottom timestamps overlapped at width=$width: ${rects[i - 1]} vs ${rects[i]}',
            );
          }
        }
      },
    );
  });
}
