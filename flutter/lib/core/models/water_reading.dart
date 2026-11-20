/// A timestamped historical water level reading from a monitoring sensor node.
class WaterReading {
  final DateTime timestamp;
  final double waterLevelCm;
  final String stageLabel;

  const WaterReading({
    required this.timestamp,
    required this.waterLevelCm,
    this.stageLabel = 'Normal',
  });
}
