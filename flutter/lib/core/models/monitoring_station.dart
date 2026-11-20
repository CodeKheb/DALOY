import 'data_freshness.dart';
import 'road_condition.dart';
import 'water_reading.dart';

/// Represents a physical flood-monitored road or bridge station.
class MonitoringStation {
  final String id;
  final String name;
  final String municipality;
  final double latitude;
  final double longitude;
  final RoadCondition roadCondition;
  final DataFreshness freshness;
  final double currentWaterLevelCm;
  final double cautionThresholdCm;
  final double dangerThresholdCm;
  final String waterStage;
  final String trend; // 'Rising', 'Stable', 'Receding'
  final double rateOfRiseCmPerHour;
  final DateTime lastUpdated;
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
    required this.waterStage,
    required this.trend,
    required this.rateOfRiseCmPerHour,
    required this.lastUpdated,
    this.historicalReadings = const [],
  });

  /// Formatted depth string (e.g. "42.0 cm")
  String get formattedWaterLevel => '${currentWaterLevelCm.toStringAsFixed(1)} cm';

  /// Indicates if this station is safe but has stale data, meaning
  /// it CANNOT be confirmed as currently safe.
  bool get isStaleSafeReading =>
      freshness.isStale && roadCondition == RoadCondition.safe;

  /// Effective display status taking freshness safety rules into account.
  bool get canConfirmSafe =>
      roadCondition == RoadCondition.safe && freshness.isCurrent;

  MonitoringStation copyWith({
    String? id,
    String? name,
    String? municipality,
    double? latitude,
    double? longitude,
    RoadCondition? roadCondition,
    DataFreshness? freshness,
    double? currentWaterLevelCm,
    double? cautionThresholdCm,
    double? dangerThresholdCm,
    String? waterStage,
    String? trend,
    double? rateOfRiseCmPerHour,
    DateTime? lastUpdated,
    List<WaterReading>? historicalReadings,
  }) {
    return MonitoringStation(
      id: id ?? this.id,
      name: name ?? this.name,
      municipality: municipality ?? this.municipality,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      roadCondition: roadCondition ?? this.roadCondition,
      freshness: freshness ?? this.freshness,
      currentWaterLevelCm: currentWaterLevelCm ?? this.currentWaterLevelCm,
      cautionThresholdCm: cautionThresholdCm ?? this.cautionThresholdCm,
      dangerThresholdCm: dangerThresholdCm ?? this.dangerThresholdCm,
      waterStage: waterStage ?? this.waterStage,
      trend: trend ?? this.trend,
      rateOfRiseCmPerHour: rateOfRiseCmPerHour ?? this.rateOfRiseCmPerHour,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      historicalReadings: historicalReadings ?? this.historicalReadings,
    );
  }
}
