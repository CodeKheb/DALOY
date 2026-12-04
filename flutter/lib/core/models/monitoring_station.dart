import '../../config/app_strings.dart';
import 'data_freshness.dart';
import 'road_condition.dart';
import 'water_reading.dart';

/// Represents a physical flood-monitored road or bridge station.
///
/// Reading-dependent fields are nullable so missing data has an honest
/// "unavailable" representation. `null` never means zero or Safe.
class MonitoringStation {
  final String id;
  final String name;
  final String municipality;
  final double latitude;
  final double longitude;
  final RoadCondition? roadCondition;
  final DataFreshness freshness;
  final double? currentWaterLevelCm;
  final double? cautionThresholdCm;
  final double? dangerThresholdCm;

  /// `null` when thresholds are unavailable; `false` means the deployed values
  /// are explicitly not officially validated and must stay labeled as such.
  final bool? thresholdsOfficiallyValidated;
  final String waterStage;
  final String trend; // 'Rising', 'Stable', 'Receding', 'Unknown'
  final double rateOfRiseCmPerHour;
  final DateTime? lastUpdated;
  final List<WaterReading> historicalReadings;

  const MonitoringStation({
    required this.id,
    required this.name,
    required this.municipality,
    required this.latitude,
    required this.longitude,
    required this.roadCondition,
    required this.freshness,
    required this.currentWaterLevelCm,
    required this.cautionThresholdCm,
    required this.dangerThresholdCm,
    this.thresholdsOfficiallyValidated,
    required this.waterStage,
    required this.trend,
    required this.rateOfRiseCmPerHour,
    required this.lastUpdated,
    this.historicalReadings = const [],
  });

  MonitoringStation copyWith({DataFreshness? freshness}) {
    return MonitoringStation(
      id: id,
      name: name,
      municipality: municipality,
      latitude: latitude,
      longitude: longitude,
      roadCondition: roadCondition,
      freshness: freshness ?? this.freshness,
      currentWaterLevelCm: currentWaterLevelCm,
      cautionThresholdCm: cautionThresholdCm,
      dangerThresholdCm: dangerThresholdCm,
      thresholdsOfficiallyValidated: thresholdsOfficiallyValidated,
      waterStage: waterStage,
      trend: trend,
      rateOfRiseCmPerHour: rateOfRiseCmPerHour,
      lastUpdated: lastUpdated,
      historicalReadings: historicalReadings,
    );
  }

  /// `0,0` is a deployed placeholder, not a real location.
  bool get hasSurveyedLocation => latitude != 0 || longitude != 0;

  bool get hasUsableReading =>
      currentWaterLevelCm != null && lastUpdated != null;

  /// Condition that may be presented as a current road state.
  ///
  /// When freshness is unavailable (including an unset freshness window), the
  /// reading cannot be confirmed as current, so no passability status is shown.
  RoadCondition? get displayedCondition =>
      freshness.isUnavailable ? null : roadCondition;

  /// Formatted depth string (e.g. "42.0 cm") or "-- cm" when unavailable.
  String get formattedWaterLevel => currentWaterLevelCm == null
      ? AppStrings.waterLevelUnavailable
      : '${currentWaterLevelCm!.toStringAsFixed(1)} cm';

  /// Indicates if this station is safe but has stale data, meaning
  /// it CANNOT be confirmed as currently safe.
  bool get isStaleSafeReading =>
      freshness.isStale && roadCondition == RoadCondition.safe;

  /// Effective display status taking freshness safety rules into account.
  bool get canConfirmSafe =>
      roadCondition == RoadCondition.safe && freshness.isCurrent;
}
