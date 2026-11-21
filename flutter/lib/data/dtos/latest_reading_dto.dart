import 'dto_contract.dart';

/// `GET /latestReadings/{pointId}.json`
///
/// The `pointId` comes from the request path, never from the body. A `null`
/// body means the reading is unavailable; it never becomes water level 0.
class LatestReadingDto {
  final String pointId;
  final String nodeId;
  final double waterLevelCm;
  final int measuredAt;
  final int receivedAt;
  final int? sequenceNumber;

  const LatestReadingDto({
    required this.pointId,
    required this.nodeId,
    required this.waterLevelCm,
    required this.measuredAt,
    required this.receivedAt,
    this.sequenceNumber,
  });

  static LatestReadingDto? fromBody(String pointId, Object? body) {
    // A `null` child or an empty placeholder object means no reading yet.
    if (body == null) return null;
    if (body is Map && body.isEmpty) return null;

    final context = 'latestReadings/$pointId';
    final map = requireMap(body, context);
    final waterLevelCm = requireDouble(map, 'waterLevelCm', context: context);
    if (waterLevelCm < 0) {
      throw DataContractException('$context has a negative waterLevelCm.');
    }

    return LatestReadingDto(
      pointId: pointId,
      nodeId: requireString(map, 'nodeId', context: context),
      waterLevelCm: waterLevelCm,
      measuredAt: requireEpochMillis(map, 'measuredAt', context: context),
      receivedAt: requireEpochMillis(map, 'receivedAt', context: context),
      sequenceNumber: optionalInt(map, 'sequenceNumber', context: context),
    );
  }
}
