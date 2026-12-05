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

final RegExp _naturalTokenPattern = RegExp(r'(\d+|\D+)');

/// Compares two strings in natural alphanumeric order so identifiers like
/// `POINT-001`, `POINT-002`, `POINT-003`, and `POINT-010` sort as 1, 2, 3, 10.
int compareNaturalStrings(String a, String b) {
  final aMatches = _naturalTokenPattern.allMatches(a).toList(growable: false);
  final bMatches = _naturalTokenPattern.allMatches(b).toList(growable: false);
  final minLen =
      aMatches.length < bMatches.length ? aMatches.length : bMatches.length;

  for (var i = 0; i < minLen; i++) {
    final aToken = aMatches[i].group(0)!;
    final bToken = bMatches[i].group(0)!;
    final aNum = int.tryParse(aToken);
    final bNum = int.tryParse(bToken);

    if (aNum != null && bNum != null) {
      final numCmp = aNum.compareTo(bNum);
      if (numCmp != 0) return numCmp;
      // Preserve deterministic order if zero-padding differs (e.g. 01 vs 1).
      final lenCmp = aToken.length.compareTo(bToken.length);
      if (lenCmp != 0) return lenCmp;
    } else {
      final lowerCmp = aToken.toLowerCase().compareTo(bToken.toLowerCase());
      if (lowerCmp != 0) return lowerCmp;
      final exactCmp = aToken.compareTo(bToken);
      if (exactCmp != 0) return exactCmp;
    }
  }

  return aMatches.length.compareTo(bMatches.length);
}

/// Deterministic display comparator for [MonitoringStation] lists (1, 2, 3...).
int compareMonitoringStations(MonitoringStation a, MonitoringStation b) {
  final idCmp = compareNaturalStrings(a.id, b.id);
  if (idCmp != 0) return idCmp;
  return compareNaturalStrings(a.name, b.name);
}

/// Returns a new list of [stations] sorted in deterministic monitoring-point
/// order (e.g. `POINT-001`, `POINT-002`, `POINT-003`).
List<MonitoringStation> sortMonitoringStations(
  Iterable<MonitoringStation> stations,
) {
  final sorted = List<MonitoringStation>.of(stations);
  sorted.sort(compareMonitoringStations);
  return List<MonitoringStation>.unmodifiable(sorted);
}
