import 'dto_contract.dart';

/// One child of `GET /readings/{pointId}.json`.
///
/// The child key is the `readingId`; it is never stored inside the record.
/// `pointId` is request context, also not stored.
class HistoricalReadingDto {
  final String readingId;
  final String pointId;
  final String nodeId;
  final double waterLevelCm;
  final int measuredAt;
  final int receivedAt;
  final int? sequenceNumber;

  const HistoricalReadingDto({
    required this.readingId,
    required this.pointId,
    required this.nodeId,
    required this.waterLevelCm,
    required this.measuredAt,
    required this.receivedAt,
    this.sequenceNumber,
  });

  static HistoricalReadingDto fromMap(
    String pointId,
    String readingId,
    Object? body,
  ) {
    final context = 'readings/$pointId/$readingId';
    final map = requireMap(body, context);
    final waterLevelCm = requireDouble(map, 'waterLevelCm', context: context);
    if (waterLevelCm < 0) {
      throw DataContractException('$context has a negative waterLevelCm.');
    }

    return HistoricalReadingDto(
      readingId: readingId,
      pointId: pointId,
      nodeId: requireString(map, 'nodeId', context: context),
      waterLevelCm: waterLevelCm,
      measuredAt: requireEpochMillis(map, 'measuredAt', context: context),
      receivedAt: requireEpochMillis(map, 'receivedAt', context: context),
      sequenceNumber: optionalInt(map, 'sequenceNumber', context: context),
    );
  }
}

/// Parsed history for one point, ordered by `measuredAt` ascending.
///
/// Out-of-order and duplicate-timestamp readings are kept: history records what
/// happened. Tie-break on `readingId` so ordering is deterministic.
class HistoricalReadings {
  final List<HistoricalReadingDto> readings;

  HistoricalReadings({required List<HistoricalReadingDto> readings})
      : readings = List.unmodifiable(
          [...readings]..sort((a, b) {
            final byTime = a.measuredAt.compareTo(b.measuredAt);
            return byTime != 0 ? byTime : a.readingId.compareTo(b.readingId);
          }),
        );

  bool get isEmpty => readings.isEmpty;

  static HistoricalReadings fromBody(String pointId, Object? body) {
    if (body == null) return HistoricalReadings(readings: const []);

    final context = 'readings/$pointId';
    final map = requireMap(body, context);
    final readings = <HistoricalReadingDto>[];
    for (final entry in map.entries) {
      readings.add(
        HistoricalReadingDto.fromMap(pointId, entry.key, entry.value),
      );
    }
    return HistoricalReadings(readings: readings);
  }
}
