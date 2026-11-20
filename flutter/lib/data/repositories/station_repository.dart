import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../core/models/monitoring_station.dart';
import '../mock/mock_stations.dart';

/// Abstract contract for station telemetry.
/// In Stage 6, this can be seamlessly swapped for FirebaseStationRepository.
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

// --- Riverpod Providers ---

final stationRepositoryProvider = Provider<StationRepository>((ref) {
  return MockStationRepository();
});

final stationsProvider = FutureProvider<List<MonitoringStation>>((ref) async {
  final repo = ref.watch(stationRepositoryProvider);
  return repo.getStations();
});

final stationByIdProvider = FutureProvider.family<MonitoringStation?, String>((ref, id) async {
  final repo = ref.watch(stationRepositoryProvider);
  return repo.getStationById(id);
});

/// Shared state for the currently focused station (used for deep-linking Home -> Map -> History).
final selectedStationIdProvider = StateProvider<String?>((ref) => null);
