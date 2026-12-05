import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../config/env.dart';
import '../../core/auth/auth_service.dart';
import '../../core/domain/history_range.dart';
import '../../core/domain/station_mapper.dart';
import '../../core/models/monitoring_station.dart';
import '../../core/models/water_reading.dart';
import '../firebase/firebase_read_path.dart';
import '../firebase/firebase_station_repository.dart';
import '../mock/mock_stations.dart';

/// Abstract contract for station telemetry.
abstract class StationRepository {
  Future<List<MonitoringStation>> getStations();
  Stream<List<MonitoringStation>> watchStations();
  Future<MonitoringStation?> getStationById(String id);
}

/// Mock implementation providing realistic in-memory sensor data.
class MockStationRepository implements StationRepository {
  final List<MonitoringStation> _stations = List.from(mockMonitoringStations);

  @override
  Future<List<MonitoringStation>> getStations() async {
    // Simulate slight local latency
    await Future.delayed(const Duration(milliseconds: 150));
    return _stations;
  }

  @override
  Stream<List<MonitoringStation>> watchStations() async* {
    yield _stations;
  }

  @override
  Future<MonitoringStation?> getStationById(String id) async {
    await Future.delayed(const Duration(milliseconds: 50));
    try {
      return _stations.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }
}

/// True when data should come from the in-memory mock repository: either the
/// explicit `USE_MOCK` flag, or Firebase was never initialized (for example in
/// widget tests that pump the app directly).
bool get _usesMockData => Env.useMock || Firebase.apps.isEmpty;

// --- Riverpod Providers ---

/// Emits when the app resumes from background/sleep so stale readings are
/// flagged immediately even if Dart's monotonic [Timer] was paused by the OS.
final appResumeTriggerProvider = Provider<Stream<void>>((ref) {
  final controller = StreamController<void>.broadcast();
  final listener = AppLifecycleListener(
    onResume: () {
      if (!controller.isClosed) controller.add(null);
    },
  );
  ref.onDispose(() {
    listener.dispose();
    controller.close();
  });
  return controller.stream;
});

final stationRepositoryProvider = Provider<StationRepository>((ref) {
  if (_usesMockData) return MockStationRepository();

  return FirebaseStationRepository(
    readPath: FirebaseReadPath(
      database: ref.watch(firebaseDatabaseProvider),
      auth: ref.watch(firebaseAuthProvider),
    ),
    database: ref.watch(firebaseDatabaseProvider),
    freshnessWindowSeconds: Env.freshnessWindowSeconds,
    reevaluateTriggers: ref.watch(appResumeTriggerProvider),
  );
});

Future<void> _ensureAuthorized(Ref ref) async {
  final session = await ref.watch(authStateProvider.future);
  if (!session.isAuthorized) {
    throw AuthRequiredException(
      session.message ?? 'Authorization is unresolved.',
    );
  }
}

/// Live station list. Live data is gated on an authorized auth session; mock
/// data never touches Firebase Auth.
final stationsProvider = StreamProvider<List<MonitoringStation>>((ref) {
  final repository = ref.watch(stationRepositoryProvider);
  if (_usesMockData) {
    return repository.watchStations().map(sortMonitoringStations);
  }

  return (() async* {
    await _ensureAuthorized(ref);
    yield* repository.watchStations().map(sortMonitoringStations);
  })();
});

final stationByIdProvider =
    FutureProvider.family<MonitoringStation?, String>((ref, id) async {
  final stations = await ref.watch(stationsProvider.future);
  for (final station in stations) {
    if (station.id == id) return station;
  }
  final repository = ref.watch(stationRepositoryProvider);
  if (!_usesMockData) await _ensureAuthorized(ref);
  return repository.getStationById(id);
});

/// Per-point history (last 50 records), live where Firebase is available.
final historyReadingsProvider =
    StreamProvider.family<List<WaterReading>, String>((ref, pointId) {
  final repository = ref.watch(stationRepositoryProvider);
  if (_usesMockData) {
    return Stream.fromFuture(
      repository.getStationById(pointId).then(
            (station) => station?.historicalReadings ?? const <WaterReading>[],
          ),
    );
  }

  final readPath = FirebaseReadPath(
    database: ref.watch(firebaseDatabaseProvider),
    auth: ref.watch(firebaseAuthProvider),
  );
  return (() async* {
    await _ensureAuthorized(ref);
      yield* readPath.watchHistoricalReadings(pointId).map<List<WaterReading>>(
            (readings) => [
              for (final reading in readings)
                mapHistoricalReadingToDomain(reading),
            ],
          );
  })();
});

typedef HistoryRangeQuery = ({String pointId, HistoryRange range});

/// Per-point history filtered and queried for a specific [HistoryRange].
final historyReadingsForRangeProvider =
    StreamProvider.family<List<WaterReading>, HistoryRangeQuery>((ref, query) {
  if (_usesMockData) {
    return (() async* {
      final readings =
          await ref.watch(historyReadingsProvider(query.pointId).future);
      yield filterReadingsByRange(readings, query.range);
    })();
  }

  final readPath = FirebaseReadPath(
    database: ref.watch(firebaseDatabaseProvider),
    auth: ref.watch(firebaseAuthProvider),
  );
  final cutoffEpochMs =
      query.range.cutoffFrom(DateTime.now()).millisecondsSinceEpoch;
  return (() async* {
    await _ensureAuthorized(ref);
    yield* readPath
        .watchHistoricalReadings(
          query.pointId,
          limitToLast: query.range.queryLimit,
          startAtEpochMs: cutoffEpochMs,
        )
        .map<List<WaterReading>>(
          (readings) => filterReadingsByRange(
            [
              for (final reading in readings)
                mapHistoricalReadingToDomain(reading),
            ],
            query.range,
          ),
        );
  })();
});

/// Realtime Database connection state, used to label cached data.
final connectivityProvider = StreamProvider<bool>((ref) {
  if (_usesMockData) return Stream.value(true);
  return ref
      .watch(firebaseDatabaseProvider)
      .ref('.info/connected')
      .onValue
      .map((event) => event.snapshot.value == true);
});

/// Shared state for the currently focused station (used for deep-linking Home -> Map -> History).
final selectedStationIdProvider = StateProvider<String?>((ref) => null);

/// Tracks whether the station modal bottom sheet is currently open on the Map tab.
final isStationSheetOpenProvider = StateProvider<bool>((ref) => false);
