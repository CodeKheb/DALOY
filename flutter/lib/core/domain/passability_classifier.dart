import '../../data/dtos/threshold_dto.dart';
import '../models/road_condition.dart';

/// Classifies a water level against the deployed threshold boundaries.
///
/// Exclusive boundaries (FLUTTER_PLAN D7):
/// - `level < safeMaxExclusiveCm` -> safe
/// - `safeMaxExclusiveCm <= level < cautionMaxExclusiveCm` -> caution
/// - `level >= cautionMaxExclusiveCm` -> not passable
///
/// Returns `null` when classification is unavailable: no reading, no
/// thresholds, invalid data, or a unit other than centimeters. Never returns
/// Safe for missing data.
///
/// `warningMaxExclusiveCm` is intentionally not used: its relationship to the
/// three statuses is unresolved.
RoadCondition? classifyPassability({
  required double? waterLevelCm,
  required ThresholdDto? thresholds,
}) {
  if (waterLevelCm == null || thresholds == null) return null;
  if (!waterLevelCm.isFinite || waterLevelCm < 0) return null;
  if (thresholds.unit.trim().toLowerCase() != 'cm') return null;

  if (waterLevelCm < thresholds.safeMaxExclusiveCm) {
    return RoadCondition.safe;
  }
  if (waterLevelCm < thresholds.cautionMaxExclusiveCm) {
    return RoadCondition.caution;
  }
  return RoadCondition.notPassable;
}
