import '../../config/app_strings.dart';
import '../../data/dtos/historical_readings_dtos.dart';
import '../../data/dtos/latest_reading_dto.dart';
import '../../data/dtos/monitoring_point_dto.dart';
import '../../data/dtos/threshold_dto.dart';
import '../models/monitoring_station.dart';
import '../models/water_reading.dart';
import 'freshness_evaluator.dart';
import 'passability_classifier.dart';

/// Builds the display model from the three independent reads.
///
/// Missing pieces stay null/unavailable; nothing is fabricated:
/// - no reading -> unavailable level, condition, and timestamp
/// - no thresholds -> classification unavailable
/// - unset freshness window -> freshness unavailable
MonitoringStation mapStationToDomain({
  required MonitoringPointDto point,
  required LatestReadingDto? latestReading,
  required ThresholdDto? thresholds,
  required int? freshnessWindowSeconds,
  DateTime? now,
}) {
  final condition = classifyPassability(
    waterLevelCm: latestReading?.waterLevelCm,
    thresholds: thresholds,
  );
  final freshness = evaluateFreshness(
    measuredAtEpochMs: latestReading?.measuredAt,
    freshnessWindowSeconds: freshnessWindowSeconds,
    now: now,
  );

  return MonitoringStation(
    id: point.pointId,
    name: point.name ?? point.pointId,
    // `roadName` is the deployed area subtitle; `TBD` is a placeholder.
    municipality: point.hasConfirmedRoadName ? point.roadName! : '',
    latitude: point.latitude ?? 0,
    longitude: point.longitude ?? 0,
    roadCondition: condition,
    freshness: freshness,
    currentWaterLevelCm: latestReading?.waterLevelCm,
    cautionThresholdCm: thresholds?.safeMaxExclusiveCm,
    dangerThresholdCm: thresholds?.cautionMaxExclusiveCm,
    thresholdsOfficiallyValidated: thresholds?.isOfficiallyValidated,
    // No separate stage is stored or approved; reuse the passability label
    // rather than inventing a hydrological stage.
    waterStage: condition?.label ?? AppStrings.freshnessUnavailable,
    trend: 'Unknown',
    rateOfRiseCmPerHour: 0,
    lastUpdated: latestReading == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(latestReading.measuredAt),
  );
}

/// Converts a historical record into the chart/log domain model.
///
/// No hydrological stage is stored, so `stageLabel` stays blank rather than
/// inventing one.
WaterReading mapHistoricalReadingToDomain(HistoricalReadingDto reading) {
  return WaterReading(
    timestamp: DateTime.fromMillisecondsSinceEpoch(reading.measuredAt),
    waterLevelCm: reading.waterLevelCm,
    stageLabel: '',
  );
}
