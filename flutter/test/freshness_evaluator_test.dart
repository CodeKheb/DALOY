import 'package:daloy/core/domain/freshness_evaluator.dart';
import 'package:daloy/core/models/data_freshness.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 1, 1, 12);

  int at(Duration ago) =>
      now.subtract(ago).millisecondsSinceEpoch;

  group('evaluateFreshness', () {
    test('no measurable reading is unavailable', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs: null,
          freshnessWindowMinutes: 10,
          now: now,
        ),
        DataFreshness.unavailable,
      );
    });

    test('an unset window is unavailable, never invented', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs: at(const Duration(minutes: 1)),
          freshnessWindowMinutes: null,
          now: now,
        ),
        DataFreshness.unavailable,
      );
    });

    test('a non-positive window is unavailable', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs: at(const Duration(minutes: 1)),
          freshnessWindowMinutes: 0,
          now: now,
        ),
        DataFreshness.unavailable,
      );
    });

    test('reading exactly at the window edge is current', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs: at(const Duration(minutes: 10)),
          freshnessWindowMinutes: 10,
          now: now,
        ),
        DataFreshness.current,
      );
    });

    test('reading one millisecond past the window is stale', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs:
              at(const Duration(minutes: 10, milliseconds: 1)),
          freshnessWindowMinutes: 10,
          now: now,
        ),
        DataFreshness.stale,
      );
    });

    test('a fresh reading inside the window is current', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs: at(const Duration(seconds: 30)),
          freshnessWindowMinutes: 1,
          now: now,
        ),
        DataFreshness.current,
      );
    });
  });
}
