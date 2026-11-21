import 'dto_contract.dart';

/// `GET /monitoringPoints.json` child.
///
/// The child key is the `pointId`; it is never stored inside the value.
class MonitoringPointDto {
  final String pointId;
  final String? name;
  final String? roadName;
  final double? latitude;
  final double? longitude;
  final bool? isActive;

  const MonitoringPointDto({
    required this.pointId,
    this.name,
    this.roadName,
    this.latitude,
    this.longitude,
    this.isActive,
  });

  /// `0,0` is a deployed placeholder, not a real location.
  bool get hasSurveyedCoordinates {
    final lat = latitude;
    final lng = longitude;
    if (lat == null || lng == null) return false;
    return lat != 0 || lng != 0;
  }

  /// `TBD` is a deployed placeholder road name.
  bool get hasConfirmedRoadName {
    final road = roadName;
    return road != null && road.toUpperCase() != 'TBD';
  }

  static MonitoringPointDto fromMap(String pointId, Object? body) {
    final context = 'monitoringPoints/$pointId';
    final map = requireMap(body, context);
    return MonitoringPointDto(
      pointId: pointId,
      name: optionalString(map, 'name', context: context),
      roadName: optionalString(map, 'roadName', context: context),
      latitude: optionalDouble(map, 'latitude', context: context),
      longitude: optionalDouble(map, 'longitude', context: context),
      isActive: optionalBool(map, 'isActive', context: context),
    );
  }
}
