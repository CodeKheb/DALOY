import '../../core/models/data_freshness.dart';
import '../../core/models/monitoring_station.dart';
import '../../core/models/road_condition.dart';
import '../../core/models/water_reading.dart';

/// 3 initial realistic mock sensor nodes for DALOY.
/// All stations are located in barangay Sibacan, Balanga City, Bataan, Philippines.
/// Designed to test all core conditions:
/// 1. Node 1: Live & Safe
/// 2. Node 2: Live & Caution (Dangerous / Rising / Radar Pulse Marker)
/// 3. Node 3: Safe reading but STALE (Enforcing strict safety warning)
final List<MonitoringStation> mockMonitoringStations = [
  // --- Station 1: Live & Safe ---
  MonitoringStation(
    id: 'station-01',
    name: 'Sibacan Bridge Crossing',
    municipality: 'Sibacan',
    latitude: 14.6892,
    longitude: 120.5464,
    roadCondition: RoadCondition.safe,
    freshness: DataFreshness.current,
    currentWaterLevelCm: 32.5,
    cautionThresholdCm: 60.0,
    dangerThresholdCm: 100.0,
    waterStage: 'Normal Stage',
    trend: 'Stable',
    rateOfRiseCmPerHour: 0.2,
    lastUpdated: DateTime.now().subtract(const Duration(minutes: 3)),
    historicalReadings: _generateMockReadings(
      baseLevel: 30.0,
      variance: 6.0,
      peak: 45.0,
      hoursCount: 24,
    ),
  ),

  // --- Station 2: Live & Caution (Rising, Dangerous, Pulsing Marker) ---
  MonitoringStation(
    id: 'station-02',
    name: 'Sibacan River Crossing',
    municipality: 'Sibacan',
    latitude: 14.6880,
    longitude: 120.5475,
    roadCondition: RoadCondition.caution,
    freshness: DataFreshness.current,
    currentWaterLevelCm: 68.4,
    cautionThresholdCm: 60.0,
    dangerThresholdCm: 95.0,
    waterStage: 'Alert Level 1',
    trend: 'Rising',
    rateOfRiseCmPerHour: 4.8,
    lastUpdated: DateTime.now().subtract(const Duration(minutes: 5)),
    historicalReadings: _generateMockReadings(
      baseLevel: 45.0,
      variance: 28.0,
      peak: 72.0,
      hoursCount: 24,
    ),
  ),

  // --- Station 3: Stale Safe Reading (Crucial safety enforcement test) ---
  MonitoringStation(
    id: 'station-03',
    name: 'Sibacan Low-Lying Corridor',
    municipality: 'Sibacan',
    latitude: 14.6895,
    longitude: 120.5455,
    roadCondition: RoadCondition.safe,
    freshness: DataFreshness.stale, // STALE!
    currentWaterLevelCm: 38.0,
    cautionThresholdCm: 65.0,
    dangerThresholdCm: 105.0,
    waterStage: 'Unconfirmed (Stale)',
    trend: 'Unknown',
    rateOfRiseCmPerHour: 0.0,
    lastUpdated: DateTime.now().subtract(const Duration(hours: 3, minutes: 25)),
    historicalReadings: _generateMockReadings(
      baseLevel: 35.0,
      variance: 8.0,
      peak: 42.0,
      hoursCount: 24,
    ),
  ),
];

/// Helper generator for realistic time-series curve readings.
List<WaterReading> _generateMockReadings({
  required double baseLevel,
  required double variance,
  required double peak,
  required int hoursCount,
}) {
  final now = DateTime.now();
  final List<WaterReading> readings = [];

  for (int i = hoursCount; i >= 0; i--) {
    final timestamp = now.subtract(Duration(hours: i));
    // Sine-wave variation for realistic curve
    final factor = (i % 6) / 6.0;
    final level = baseLevel + (variance * factor);
    final finalLevel = level > peak ? peak : level;
    readings.add(
      WaterReading(
        timestamp: timestamp,
        waterLevelCm: double.parse(finalLevel.toStringAsFixed(1)),
        stageLabel: finalLevel > 60.0 ? 'Alert' : 'Normal',
      ),
    );
  }
  return readings;
}