import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../core/domain/station_mapper.dart';
import '../dtos/account_role_dto.dart';
import '../dtos/dto_contract.dart';
import '../dtos/historical_readings_dtos.dart';
import '../dtos/latest_reading_dto.dart';
import '../dtos/monitoring_point_dto.dart';
import '../dtos/threshold_dto.dart';

/// Base class for failed reads, exposing a UI-safe message. Never contains a
/// token, an `auth` parameter, a request URL, or a credential.
sealed class ReadFailure implements Exception {
  final String userMessage;

  const ReadFailure(this.userMessage);

  @override
  String toString() => userMessage;
}

/// Rules denial. Not recoverable by retrying.
class ReadDeniedException extends ReadFailure {
  const ReadDeniedException()
      : super(
          'Not authorized to read this data. The account role may not permit '
          'it; contact the project administrator.',
        );
}

/// The session token expired and could not be refreshed. Sign in again.
class ReadSessionExpiredException extends ReadFailure {
  const ReadSessionExpiredException()
      : super('The session expired. Sign in again to continue.');
}

/// Network/timeout/unknown transport failure. Cached data may still be shown.
class ReadTransportException extends ReadFailure {
  const ReadTransportException()
      : super(
          'Could not reach Firebase. Showing cached data where available.',
        );
}

/// Maps a Realtime Database/Firestore-style [FirebaseException] to a UI-safe
/// read failure. Shared with listener-based repositories.
ReadFailure mapFirebaseReadError(FirebaseException error) {
  final message = error.message?.toLowerCase() ?? '';
  final code = error.code.toLowerCase();

  if (code == 'permission-denied' || message.contains('permission denied')) {
    return const ReadDeniedException();
  }
  if (message.contains('expired')) {
    return const ReadSessionExpiredException();
  }
  return const ReadTransportException();
}

/// Thin typed helpers over the five mobile read paths.
///
/// Every record is parsed strictly; a malformed record raises
/// [DataContractException] instead of being filled with invented values.
class FirebaseReadPath {
  FirebaseReadPath({FirebaseDatabase? database, FirebaseAuth? auth})
      : _database = database ?? FirebaseDatabase.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseDatabase _database;
  final FirebaseAuth _auth;

  static const int defaultHistoryLimit = 50;

  Future<Map<String, MonitoringPointDto>> readMonitoringPoints() async {
    final snapshot = await _get(
      _database.ref('monitoringPoints'),
      'monitoringPoints',
    );
    final value = snapshot.value;
    if (value == null) return const {};

    final map = requireMap(value, 'monitoringPoints');
    final entries = map.entries.toList()
      ..sort((a, b) => compareNaturalStrings(a.key, b.key));
    return {
      for (final entry in entries)
        entry.key: MonitoringPointDto.fromMap(entry.key, entry.value),
    };
  }

  /// One monitoring point, or `null` when the record is absent.
  Future<MonitoringPointDto?> readMonitoringPoint(String pointId) async {
    _requireKeySegment(pointId, 'pointId');
    final snapshot = await _get(
      _database.ref('monitoringPoints/$pointId'),
      'monitoringPoints/$pointId',
    );
    final value = snapshot.value;
    return value == null
        ? null
        : MonitoringPointDto.fromMap(pointId, value);
  }

  /// Returns `null` when `/thresholds/current` is absent. Never falls back to
  /// hardcoded thresholds.
  Future<ThresholdDto?> readThresholds() async {
    final snapshot = await _get(_database.ref('thresholds'), 'thresholds');
    return ThresholdDto.fromBody(snapshot.value);
  }

  /// Returns `null` when the point has no latest reading (unavailable).
  Future<LatestReadingDto?> readLatestReading(String pointId) async {
    _requireKeySegment(pointId, 'pointId');
    final snapshot = await _get(
      _database.ref('latestReadings/$pointId'),
      'latestReadings/$pointId',
    );
    return LatestReadingDto.fromBody(pointId, snapshot.value);
  }

  Query _historicalReadingsQuery(
    String pointId, {
    required int limitToLast,
    int? startAtEpochMs,
  }) {
    _requireKeySegment(pointId, 'pointId');
    if (limitToLast <= 0) {
      throw ArgumentError.value(limitToLast, 'limitToLast', 'must be positive');
    }

    Query query = _database.ref('readings/$pointId').orderByChild('measuredAt');
    if (startAtEpochMs != null) {
      query = query.startAt(startAtEpochMs);
    }
    return query.limitToLast(limitToLast);
  }

  /// Live history listener for one point, ordered by `measuredAt` in the app.
  /// Malformed records and rule denials surface as stream errors.
  Stream<List<HistoricalReadingDto>> watchHistoricalReadings(
    String pointId, {
    int limitToLast = defaultHistoryLimit,
    int? startAtEpochMs,
  }) {
    return _historicalReadingsQuery(
      pointId,
      limitToLast: limitToLast,
      startAtEpochMs: startAtEpochMs,
    )
        .onValue
        .map(
          (event) => HistoricalReadings.fromBody(
            pointId,
            event.snapshot.value,
          ).readings,
        )
        .handleError((Object error) {
          if (error is FirebaseException) throw mapFirebaseReadError(error);
          throw error;
        });
  }

  /// Reads one point's history, ordered by `measuredAt` in the app as well.
  Future<List<HistoricalReadingDto>> readHistoricalReadings(
    String pointId, {
    int limitToLast = defaultHistoryLimit,
    int? startAtEpochMs,
  }) async {
    final snapshot = await _get(
      _historicalReadingsQuery(
        pointId,
        limitToLast: limitToLast,
        startAtEpochMs: startAtEpochMs,
      ),
      'readings/$pointId',
    );
    return HistoricalReadings.fromBody(pointId, snapshot.value).readings;
  }

  /// Reads the signed-in account's own role record.
  Future<AccountRoleDto?> readAccountRole(String uid) async {
    _requireKeySegment(uid, 'uid');
    final snapshot = await _get(
      _database.ref('accountRoles/$uid'),
      'accountRoles record',
    );
    return AccountRoleDto.fromBody(snapshot.value);
  }

  Future<DataSnapshot> _get(Query query, String resource) async {
    try {
      return await query.get();
    } on FirebaseException catch (error) {
      if (!_isExpiredToken(error)) throw mapFirebaseReadError(error);

      final user = _auth.currentUser;
      if (user == null) throw const ReadSessionExpiredException();
      try {
        await user.getIdToken(true);
      } on FirebaseAuthException {
        throw const ReadSessionExpiredException();
      }

      try {
        return await query.get();
      } on FirebaseException catch (retryError) {
        throw mapFirebaseReadError(retryError);
      }
    }
  }

  static bool _isExpiredToken(FirebaseException error) {
    final message = error.message?.toLowerCase() ?? '';
    return message.contains('expired');
  }

  /// Realtime Database keys cannot contain `/`; reject accidental path escapes.
  static void _requireKeySegment(String value, String name) {
    if (value.isEmpty ||
        value.contains('/') ||
        value.contains('.') ||
        value.contains('#') ||
        value.contains(r'$') ||
        value.contains('[') ||
        value.contains(']')) {
      throw ArgumentError.value(value, name, 'is not a valid database key');
    }
  }
}
