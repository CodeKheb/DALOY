import 'dart:async';

import '../models/data_freshness.dart';
import '../models/monitoring_station.dart';

/// Evaluates reading freshness from `measuredAt` only.
///
/// Rules (FLUTTER_PLAN D8):
/// - No usable reading -> unavailable.
/// - No approved freshness window -> unavailable. No duration is invented.
/// - `now - measuredAt <= window` -> current, otherwise stale.
///
/// `receivedAt` is never substituted for `measuredAt`.
DataFreshness evaluateFreshness({
  required int? measuredAtEpochMs,
  required int? freshnessWindowSeconds,
  DateTime? now,
}) {
  if (measuredAtEpochMs == null) return DataFreshness.unavailable;

  final window = freshnessWindowSeconds;
  if (window == null || window <= 0) return DataFreshness.unavailable;

  final reference = now ?? DateTime.now();
  final age = reference.difference(
    DateTime.fromMillisecondsSinceEpoch(measuredAtEpochMs),
  );
  return age <= Duration(seconds: window)
      ? DataFreshness.current
      : DataFreshness.stale;
}

/// Returns the delay until the earliest currently-fresh reading expires, or
/// `null` when no reading can transition from `current` to `stale`.
Duration? nextFreshnessTransitionDelay({
  required Iterable<int?> measuredAtEpochMsValues,
  required int? freshnessWindowSeconds,
  DateTime? now,
}) {
  final window = freshnessWindowSeconds;
  if (window == null || window <= 0) return null;

  final referenceMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
  final windowMs = window * 1000;
  int? earliestExpiryMs;

  for (final measuredAtMs in measuredAtEpochMsValues) {
    if (measuredAtMs == null) continue;
    if (referenceMs - measuredAtMs > windowMs) continue;

    final expiryMs = measuredAtMs + windowMs + 1;
    if (earliestExpiryMs == null || expiryMs < earliestExpiryMs) {
      earliestExpiryMs = expiryMs;
    }
  }

  if (earliestExpiryMs == null) return null;
  final delayMs = earliestExpiryMs - referenceMs;
  return Duration(milliseconds: delayMs < 1 ? 1 : delayMs);
}

/// Wraps a station stream so readings automatically transition from
/// [DataFreshness.current] to [DataFreshness.stale] when [freshnessWindowSeconds]
/// elapses, even if [source] emits no new events.
Stream<List<MonitoringStation>> withFreshnessReevaluation(
  Stream<List<MonitoringStation>> source, {
  required int? freshnessWindowSeconds,
  DateTime Function() now = DateTime.now,
  Stream<void>? reevaluateTriggers,
  Timer Function(Duration, void Function()) createTimer = Timer.new,
}) {
  final window = freshnessWindowSeconds;
  if (window == null || window <= 0) return source;

  late final StreamController<List<MonitoringStation>> controller;
  List<MonitoringStation>? latestStations;
  Timer? expiryTimer;
  StreamSubscription<List<MonitoringStation>>? sourceSub;
  StreamSubscription<void>? triggerSub;
  var stopped = false;

  void cancelTimer() {
    expiryTimer?.cancel();
    expiryTimer = null;
  }

  List<MonitoringStation> reevaluate(
    List<MonitoringStation> stations,
    DateTime reference,
  ) {
    return [
      for (final station in stations)
        station.copyWith(
          freshness: evaluateFreshness(
            measuredAtEpochMs: station.lastUpdated?.millisecondsSinceEpoch,
            freshnessWindowSeconds: window,
            now: reference,
          ),
        ),
    ];
  }

  bool freshnessChanged(
    List<MonitoringStation> previous,
    List<MonitoringStation> next,
  ) {
    if (previous.length != next.length) return true;
    for (var i = 0; i < previous.length; i++) {
      if (previous[i].freshness != next[i].freshness) return true;
    }
    return false;
  }

  late void Function() handleReevaluation;

  void scheduleNext(List<MonitoringStation> stations, DateTime reference) {
    cancelTimer();
    if (stopped || controller.isClosed) return;
    final delay = nextFreshnessTransitionDelay(
      measuredAtEpochMsValues:
          stations.map((s) => s.lastUpdated?.millisecondsSinceEpoch),
      freshnessWindowSeconds: window,
      now: reference,
    );
    if (delay != null) {
      expiryTimer = createTimer(delay, handleReevaluation);
    }
  }

  handleReevaluation = () {
    cancelTimer();
    final current = latestStations;
    if (stopped || controller.isClosed || current == null) return;

    final reference = now();
    final updated = reevaluate(current, reference);
    latestStations = updated;
    if (freshnessChanged(current, updated)) {
      controller.add(List<MonitoringStation>.unmodifiable(updated));
    }
    scheduleNext(updated, reference);
  };

  controller = StreamController<List<MonitoringStation>>(
    onListen: () {
      sourceSub = source.listen(
        (stations) {
          if (stopped || controller.isClosed) return;
          final reference = now();
          final evaluated = reevaluate(stations, reference);
          latestStations = evaluated;
          controller.add(List<MonitoringStation>.unmodifiable(evaluated));
          scheduleNext(evaluated, reference);
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!stopped && !controller.isClosed) {
            controller.addError(error, stackTrace);
          }
        },
        onDone: () {
          cancelTimer();
          triggerSub?.cancel();
          triggerSub = null;
          if (!controller.isClosed) {
            controller.close();
          }
        },
      );

      if (reevaluateTriggers != null) {
        triggerSub = reevaluateTriggers.listen((_) => handleReevaluation());
      }
    },
    onPause: () {
      sourceSub?.pause();
      cancelTimer();
    },
    onResume: () {
      sourceSub?.resume();
      handleReevaluation();
    },
    onCancel: () async {
      stopped = true;
      cancelTimer();
      await triggerSub?.cancel();
      triggerSub = null;
      await sourceSub?.cancel();
      sourceSub = null;
    },
  );

  return controller.stream;
}
