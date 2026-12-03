import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../core/domain/freshness_evaluator.dart';
import '../../core/domain/station_mapper.dart';
import '../../core/models/monitoring_station.dart';
import '../dtos/dto_contract.dart';
import '../dtos/latest_reading_dto.dart';
import '../dtos/monitoring_point_dto.dart';
import '../dtos/threshold_dto.dart';
import '../repositories/station_repository.dart';
import 'firebase_read_path.dart';

/// Live [StationRepository] backed by Realtime Database listeners.
///
/// Points and `thresholds/current` are watched once; each point's
/// `latestReadings/{pointId}` is watched when the point appears and cancelled
/// when it disappears. Parsing is strict; a malformed record surfaces as an
/// error instead of being filled with invented values.
class FirebaseStationRepository implements StationRepository {
  FirebaseStationRepository({
    required FirebaseReadPath readPath,
    required FirebaseDatabase database,
    required int? freshnessWindowSeconds,
    DateTime Function() clock = DateTime.now,
    Stream<void>? reevaluateTriggers,
  })  : _readPath = readPath,
        _database = database,
        _freshnessWindowSeconds = freshnessWindowSeconds,
        _clock = clock,
        _reevaluateTriggers = reevaluateTriggers;

  final FirebaseReadPath _readPath;
  final FirebaseDatabase _database;
  final int? _freshnessWindowSeconds;
  final DateTime Function() _clock;
  final Stream<void>? _reevaluateTriggers;

  @override
  Future<List<MonitoringStation>> getStations() => watchStations().first;

  @override
  Stream<List<MonitoringStation>> watchStations() {
    final controller = StreamController<List<MonitoringStation>>();
    final latestSubscriptions = <String, StreamSubscription<DatabaseEvent>>{};
    final latestReadings = <String, LatestReadingDto?>{};
    Map<String, MonitoringPointDto>? points;
    ThresholdDto? thresholds;
    var stopped = false;

    Object normalize(Object error) {
      if (error is ReadFailure || error is DataContractException) return error;
      if (error is FirebaseException) return mapFirebaseReadError(error);
      return const ReadTransportException();
    }

    void fail(Object error, StackTrace stackTrace) {
      if (!controller.isClosed) controller.addError(normalize(error), stackTrace);
    }

    void emit() {
      final parsedPoints = points;
      if (stopped || parsedPoints == null || controller.isClosed) return;
      controller.add(
        parsedPoints.values
            .map(
              (point) => mapStationToDomain(
                point: point,
                latestReading: latestReadings[point.pointId],
                thresholds: thresholds,
                freshnessWindowSeconds: _freshnessWindowSeconds,
                now: _clock(),
              ),
            )
            .toList(growable: false),
      );
    }

    void syncLatestSubscriptions(Set<String> pointIds) {
      for (final pointId in pointIds) {
        if (latestSubscriptions.containsKey(pointId)) continue;
        latestReadings[pointId] = null;
        latestSubscriptions[pointId] = _database
            .ref('latestReadings/$pointId')
            .onValue
            .listen(
          (event) {
            try {
              latestReadings[pointId] = LatestReadingDto.fromBody(
                pointId,
                event.snapshot.value,
              );
              emit();
            } catch (error, stackTrace) {
              fail(error, stackTrace);
            }
          },
          onError: fail,
        );
      }

      for (final pointId in latestSubscriptions.keys.toList()) {
        if (pointIds.contains(pointId)) continue;
        latestSubscriptions.remove(pointId)?.cancel();
        latestReadings.remove(pointId);
      }
    }

    final pointsSubscription = _database
        .ref('monitoringPoints')
        .onValue
        .listen(
      (event) {
        try {
          final value = event.snapshot.value;
          final map = value == null
              ? const <String, Object?>{}
              : requireMap(value, 'monitoringPoints');
          points = {
            for (final entry in map.entries)
              entry.key: MonitoringPointDto.fromMap(entry.key, entry.value),
          };
          syncLatestSubscriptions(points!.keys.toSet());
          emit();
        } catch (error, stackTrace) {
          fail(error, stackTrace);
        }
      },
      onError: fail,
    );

    final thresholdsSubscription = _database
        .ref('thresholds')
        .onValue
        .listen(
      (event) {
        try {
          thresholds = ThresholdDto.fromBody(event.snapshot.value);
          emit();
        } catch (error, stackTrace) {
          fail(error, stackTrace);
        }
      },
      onError: fail,
    );

    controller.onCancel = () async {
      stopped = true;
      await pointsSubscription.cancel();
      await thresholdsSubscription.cancel();
      for (final subscription in latestSubscriptions.values) {
        await subscription.cancel();
      }
      latestSubscriptions.clear();
    };

    return withFreshnessReevaluation(
      controller.stream,
      freshnessWindowSeconds: _freshnessWindowSeconds,
      now: _clock,
      reevaluateTriggers: _reevaluateTriggers,
    );
  }

  @override
  Future<MonitoringStation?> getStationById(String id) async {
    final point = await _readPath.readMonitoringPoint(id);
    if (point == null) return null;

    final latestReading = await _readPath.readLatestReading(id);
    final thresholds = await _readPath.readThresholds();

    return mapStationToDomain(
      point: point,
      latestReading: latestReading,
      thresholds: thresholds,
      freshnessWindowSeconds: _freshnessWindowSeconds,
      now: _clock(),
    );
  }
}
