import 'package:daloy/core/domain/passability_classifier.dart';
import 'package:daloy/core/models/road_condition.dart';
import 'package:daloy/data/dtos/threshold_dto.dart';
import 'package:flutter_test/flutter_test.dart';

ThresholdDto thresholds({
  String unit = 'cm',
  double safe = 5,
  double caution = 10,
  double warning = 15,
}) {
  return ThresholdDto(
    version: 1,
    unit: unit,
    safeMaxExclusiveCm: safe,
    cautionMaxExclusiveCm: caution,
    warningMaxExclusiveCm: warning,
    isOfficiallyValidated: false,
  );
}

void main() {
  group('classifyPassability', () {
    test('returns null without a reading', () {
      expect(
        classifyPassability(waterLevelCm: null, thresholds: thresholds()),
        isNull,
      );
    });

    test('returns null without thresholds', () {
      expect(
        classifyPassability(waterLevelCm: 4, thresholds: null),
        isNull,
      );
    });

    test('returns null for a negative level', () {
      expect(
        classifyPassability(waterLevelCm: -0.1, thresholds: thresholds()),
        isNull,
      );
    });

    test('returns null when the threshold unit is not centimeters', () {
      expect(
        classifyPassability(
          waterLevelCm: 4,
          thresholds: thresholds(unit: 'in'),
        ),
        isNull,
      );
    });

    test('level below safeMaxExclusiveCm is safe', () {
      expect(
        classifyPassability(waterLevelCm: 4.99, thresholds: thresholds()),
        RoadCondition.safe,
      );
    });

    test('level equal to safeMaxExclusiveCm is already caution', () {
      expect(
        classifyPassability(waterLevelCm: 5, thresholds: thresholds()),
        RoadCondition.caution,
      );
    });

    test('level just below cautionMaxExclusiveCm is caution', () {
      expect(
        classifyPassability(waterLevelCm: 9.99, thresholds: thresholds()),
        RoadCondition.caution,
      );
    });

    test('level equal to cautionMaxExclusiveCm is not passable', () {
      expect(
        classifyPassability(waterLevelCm: 10, thresholds: thresholds()),
        RoadCondition.notPassable,
      );
    });

    test('warningMaxExclusiveCm is not used for classification', () {
      expect(
        classifyPassability(waterLevelCm: 15, thresholds: thresholds()),
        RoadCondition.notPassable,
      );
      expect(
        classifyPassability(waterLevelCm: 12, thresholds: thresholds()),
        RoadCondition.notPassable,
      );
    });

    test('zero is a real reading, not unavailable', () {
      expect(
        classifyPassability(waterLevelCm: 0, thresholds: thresholds()),
        RoadCondition.safe,
      );
    });
  });
}
