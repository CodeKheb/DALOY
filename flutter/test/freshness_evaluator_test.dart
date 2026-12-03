import 'dart:async';

import 'package:daloy/config/env.dart';
import 'package:daloy/core/domain/freshness_evaluator.dart';
import 'package:daloy/core/models/data_freshness.dart';
import 'package:daloy/core/models/monitoring_station.dart';
import 'package:daloy/core/models/road_condition.dart';
import 'package:daloy/data/repositories/station_repository.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTimer implements Timer {
  _FakeTimer(this.delay, this.callback);

  final Duration delay;
  final void Function() callback;
  bool cancelled = false;
  bool fired = false;

  @override
  bool get isActive => !cancelled && !fired;

  @override
  int get tick => fired ? 1 : 0;

  @override
  void cancel() {
    cancelled = true;
  }

  void fire() {
    if (cancelled || fired) return;
    fired = true;
    callback();
  }
}

MonitoringStation _station({
  required String id,
  required DateTime? lastUpdated,
  DataFreshness freshness = DataFreshness.current,
}) {
  return MonitoringStation(
    id: id,
    name: 'Station $id',
    municipality: 'Sibacan',
    latitude: 14.689,
    longitude: 120.546,
    roadCondition: RoadCondition.safe,
    freshness: freshness,
    currentWaterLevelCm: 2.0,
    cautionThresholdCm: 5.0,
    dangerThresholdCm: 10.0,
    thresholdsOfficiallyValidated: false,
    waterStage: 'Safe',
    trend: 'Stable',
    rateOfRiseCmPerHour: 0.0,
    lastUpdated: lastUpdated,
  );
}

void main() {
  final now = DateTime.utc(2026, 1, 1, 12);

  int at(Duration ago) =>
      now.subtract(ago).millisecondsSinceEpoch;

  group('evaluateFreshness', () {
    test('no measurable reading is unavailable', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs: null,
          freshnessWindowSeconds: 10,
          now: now,
        ),
        DataFreshness.unavailable,
      );
    });

    test('an unset window is unavailable, never invented', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs: at(const Duration(seconds: 5)),
          freshnessWindowSeconds: null,
          now: now,
        ),
        DataFreshness.unavailable,
      );
    });

    test('a non-positive window is unavailable', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs: at(const Duration(seconds: 5)),
          freshnessWindowSeconds: 0,
          now: now,
        ),
        DataFreshness.unavailable,
      );
      expect(
        evaluateFreshness(
          measuredAtEpochMs: at(const Duration(seconds: 5)),
          freshnessWindowSeconds: -5,
          now: now,
        ),
        DataFreshness.unavailable,
      );
    });

    test('reading exactly at the window edge is current', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs: at(const Duration(seconds: 10)),
          freshnessWindowSeconds: 10,
          now: now,
        ),
        DataFreshness.current,
      );
    });

    test('reading one millisecond past the window is stale', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs:
              at(const Duration(seconds: 10, milliseconds: 1)),
          freshnessWindowSeconds: 10,
          now: now,
        ),
        DataFreshness.stale,
      );
    });

    test('a fresh reading inside the window is current', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs: at(const Duration(seconds: 5)),
          freshnessWindowSeconds: 10,
          now: now,
        ),
        DataFreshness.current,
      );
    });

    test('one-minute-old reading is stale under a 10-second window', () {
      expect(
        evaluateFreshness(
          measuredAtEpochMs: at(const Duration(minutes: 1)),
          freshnessWindowSeconds: 10,
          now: now,
        ),
        DataFreshness.stale,
      );
    });
  });

  group('Env.freshnessWindowSeconds', () {
    test('parses positive integer seconds from FRESHNESS_WINDOW_SECONDS', () {
      dotenv.loadFromString(envString: 'FRESHNESS_WINDOW_SECONDS=10');
      expect(Env.freshnessWindowSeconds, 10);
    });

    test('returns null for blank, non-positive, invalid, or legacy minute keys',
        () {
      dotenv.loadFromString(envString: 'FRESHNESS_WINDOW_SECONDS=');
      expect(Env.freshnessWindowSeconds, isNull);

      dotenv.loadFromString(envString: 'FRESHNESS_WINDOW_SECONDS=0');
      expect(Env.freshnessWindowSeconds, isNull);

      dotenv.loadFromString(envString: 'FRESHNESS_WINDOW_SECONDS=-1');
      expect(Env.freshnessWindowSeconds, isNull);

      dotenv.loadFromString(envString: 'FRESHNESS_WINDOW_SECONDS=abc');
      expect(Env.freshnessWindowSeconds, isNull);

      dotenv.loadFromString(envString: 'FRESHNESS_WINDOW_MINUTES=10');
      expect(Env.freshnessWindowSeconds, isNull);
    });
  });

  group('nextFreshnessTransitionDelay', () {
    test('returns null when window is null, zero, or negative', () {
      expect(
        nextFreshnessTransitionDelay(
          measuredAtEpochMsValues: [at(const Duration(seconds: 1))],
          freshnessWindowSeconds: null,
          now: now,
        ),
        isNull,
      );
      expect(
        nextFreshnessTransitionDelay(
          measuredAtEpochMsValues: [at(const Duration(seconds: 1))],
          freshnessWindowSeconds: 0,
          now: now,
        ),
        isNull,
      );
      expect(
        nextFreshnessTransitionDelay(
          measuredAtEpochMsValues: [at(const Duration(seconds: 1))],
          freshnessWindowSeconds: -10,
          now: now,
        ),
        isNull,
      );
    });

    test('returns null when readings are empty, null, or already stale', () {
      expect(
        nextFreshnessTransitionDelay(
          measuredAtEpochMsValues: const [],
          freshnessWindowSeconds: 10,
          now: now,
        ),
        isNull,
      );
      expect(
        nextFreshnessTransitionDelay(
          measuredAtEpochMsValues: const [null],
          freshnessWindowSeconds: 10,
          now: now,
        ),
        isNull,
      );
      expect(
        nextFreshnessTransitionDelay(
          measuredAtEpochMsValues: [
            at(const Duration(seconds: 10, milliseconds: 1)),
          ],
          freshnessWindowSeconds: 10,
          now: now,
        ),
        isNull,
      );
    });

    test('returns 1ms at exact window edge', () {
      expect(
        nextFreshnessTransitionDelay(
          measuredAtEpochMsValues: [at(const Duration(seconds: 10))],
          freshnessWindowSeconds: 10,
          now: now,
        ),
        const Duration(milliseconds: 1),
      );
    });

    test('returns earliest expiry delay across mixed readings', () {
      expect(
        nextFreshnessTransitionDelay(
          measuredAtEpochMsValues: [
            null,
            at(const Duration(seconds: 25)), // already stale
            at(const Duration(seconds: 2)), // expires in 8s + 1ms
            at(const Duration(seconds: 7)), // expires in 3s + 1ms
          ],
          freshnessWindowSeconds: 10,
          now: now,
        ),
        const Duration(seconds: 3, milliseconds: 1),
      );
    });

    test('handles slight future measuredAt timestamps (clock skew)', () {
      final futureMs =
          now.add(const Duration(seconds: 2)).millisecondsSinceEpoch;
      expect(
        nextFreshnessTransitionDelay(
          measuredAtEpochMsValues: [futureMs],
          freshnessWindowSeconds: 10,
          now: now,
        ),
        const Duration(seconds: 12, milliseconds: 1),
      );
    });
  });

  group('withFreshnessReevaluation', () {
    test('unset or non-positive window passes source through with zero timers',
        () async {
      final source = StreamController<List<MonitoringStation>>();
      var timersCreated = 0;

      final stream = withFreshnessReevaluation(
        source.stream,
        freshnessWindowSeconds: null,
        createTimer: (delay, cb) {
          timersCreated++;
          return _FakeTimer(delay, cb);
        },
      );

      final emissions = <List<MonitoringStation>>[];
      final sub = stream.listen(emissions.add);

      source.add([
        _station(
          id: 'p1',
          lastUpdated: now.subtract(const Duration(seconds: 2)),
          freshness: DataFreshness.unavailable,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(emissions, hasLength(1));
      expect(emissions.single.single.freshness, DataFreshness.unavailable);
      expect(timersCreated, 0);

      await sub.cancel();
      await source.close();
    });

    test('fresh station transitions to stale at deadline and stops scheduling',
        () async {
      var currentTime = now;
      final source = StreamController<List<MonitoringStation>>();
      final timers = <_FakeTimer>[];

      final stream = withFreshnessReevaluation(
        source.stream,
        freshnessWindowSeconds: 10,
        now: () => currentTime,
        createTimer: (delay, cb) {
          final timer = _FakeTimer(delay, cb);
          timers.add(timer);
          return timer;
        },
      );

      final emissions = <List<MonitoringStation>>[];
      final sub = stream.listen(emissions.add);

      source.add([
        _station(
          id: 'p1',
          lastUpdated: currentTime.subtract(const Duration(seconds: 4)),
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(emissions, hasLength(1));
      expect(emissions[0].single.freshness, DataFreshness.current);
      expect(timers, hasLength(1));
      expect(timers[0].delay, const Duration(seconds: 6, milliseconds: 1));

      currentTime = currentTime.add(timers[0].delay);
      timers[0].fire();
      await Future<void>.delayed(Duration.zero);

      expect(emissions, hasLength(2));
      expect(emissions[1].single.freshness, DataFreshness.stale);
      expect(timers, hasLength(1));

      await sub.cancel();
      await source.close();
    });

    test('multiple stations expire sequentially at staggered deadlines',
        () async {
      var currentTime = now;
      final source = StreamController<List<MonitoringStation>>();
      final timers = <_FakeTimer>[];

      final stream = withFreshnessReevaluation(
        source.stream,
        freshnessWindowSeconds: 10,
        now: () => currentTime,
        createTimer: (delay, cb) {
          final timer = _FakeTimer(delay, cb);
          timers.add(timer);
          return timer;
        },
      );

      final emissions = <List<MonitoringStation>>[];
      final sub = stream.listen(emissions.add);

      source.add([
        _station(
          id: 'p1',
          lastUpdated: currentTime.subtract(const Duration(seconds: 7)),
        ),
        _station(
          id: 'p2',
          lastUpdated: currentTime.subtract(const Duration(seconds: 2)),
        ),
        _station(id: 'p3', lastUpdated: null),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(emissions, hasLength(1));
      expect(
        emissions[0].map((s) => s.freshness).toList(),
        [
          DataFreshness.current,
          DataFreshness.current,
          DataFreshness.unavailable,
        ],
      );
      expect(timers, hasLength(1));
      expect(timers[0].delay, const Duration(seconds: 3, milliseconds: 1));

      // First station expires at +3.001s; second still has 5s remaining.
      currentTime = currentTime.add(timers[0].delay);
      timers[0].fire();
      await Future<void>.delayed(Duration.zero);

      expect(emissions, hasLength(2));
      expect(
        emissions[1].map((s) => s.freshness).toList(),
        [
          DataFreshness.stale,
          DataFreshness.current,
          DataFreshness.unavailable,
        ],
      );
      expect(timers, hasLength(2));
      expect(timers[1].delay, const Duration(seconds: 5));

      // Second station expires at +5s.
      currentTime = currentTime.add(timers[1].delay);
      timers[1].fire();
      await Future<void>.delayed(Duration.zero);

      expect(emissions, hasLength(3));
      expect(
        emissions[2].map((s) => s.freshness).toList(),
        [
          DataFreshness.stale,
          DataFreshness.stale,
          DataFreshness.unavailable,
        ],
      );
      // No further timers once all stations are stale/unavailable.
      expect(timers, hasLength(2));

      await sub.cancel();
      await source.close();
    });

    test('new upstream reading cancels previous timer and reschedules',
        () async {
      var currentTime = now;
      final source = StreamController<List<MonitoringStation>>();
      final timers = <_FakeTimer>[];

      final stream = withFreshnessReevaluation(
        source.stream,
        freshnessWindowSeconds: 10,
        now: () => currentTime,
        createTimer: (delay, cb) {
          final timer = _FakeTimer(delay, cb);
          timers.add(timer);
          return timer;
        },
      );

      final emissions = <List<MonitoringStation>>[];
      final sub = stream.listen(emissions.add);

      source.add([
        _station(
          id: 'p1',
          lastUpdated: currentTime.subtract(const Duration(seconds: 5)),
        ),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(timers, hasLength(1));
      expect(timers[0].delay, const Duration(seconds: 5, milliseconds: 1));

      currentTime = currentTime.add(const Duration(seconds: 2));
      source.add([
        _station(
          id: 'p1',
          lastUpdated: currentTime,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(timers[0].cancelled, isTrue);
      expect(timers, hasLength(2));
      expect(timers[1].delay, const Duration(seconds: 10, milliseconds: 1));
      expect(emissions, hasLength(2));

      await sub.cancel();
      await source.close();
    });

    test('early timer fire emits no duplicate event and reschedules remaining',
        () async {
      var currentTime = now;
      final source = StreamController<List<MonitoringStation>>();
      final timers = <_FakeTimer>[];

      final stream = withFreshnessReevaluation(
        source.stream,
        freshnessWindowSeconds: 10,
        now: () => currentTime,
        createTimer: (delay, cb) {
          final timer = _FakeTimer(delay, cb);
          timers.add(timer);
          return timer;
        },
      );

      final emissions = <List<MonitoringStation>>[];
      final sub = stream.listen(emissions.add);

      source.add([_station(id: 'p1', lastUpdated: currentTime)]);
      await Future<void>.delayed(Duration.zero);
      expect(emissions, hasLength(1));
      expect(timers, hasLength(1));

      // Advance only 4s (< 10s window) and fire early.
      currentTime = currentTime.add(const Duration(seconds: 4));
      timers[0].fire();

      expect(emissions, hasLength(1));
      expect(timers, hasLength(2));
      expect(timers[1].delay, const Duration(seconds: 6, milliseconds: 1));

      await sub.cancel();
      await source.close();
    });

    test('reevaluateTriggers emits stale on clock jump and ignores no-ops',
        () async {
      var currentTime = now;
      final source = StreamController<List<MonitoringStation>>();
      final triggers = StreamController<void>.broadcast();
      final timers = <_FakeTimer>[];

      final stream = withFreshnessReevaluation(
        source.stream,
        freshnessWindowSeconds: 10,
        now: () => currentTime,
        reevaluateTriggers: triggers.stream,
        createTimer: (delay, cb) {
          final timer = _FakeTimer(delay, cb);
          timers.add(timer);
          return timer;
        },
      );

      final emissions = <List<MonitoringStation>>[];
      final sub = stream.listen(emissions.add);

      source.add([_station(id: 'p1', lastUpdated: currentTime)]);
      await Future<void>.delayed(Duration.zero);
      expect(emissions, hasLength(1));
      expect(timers, hasLength(1));

      // No-op resume while still within window.
      currentTime = currentTime.add(const Duration(seconds: 3));
      triggers.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(emissions, hasLength(1));
      expect(timers, hasLength(2));
      expect(timers[0].cancelled, isTrue);

      // Clock jumps past window (e.g. device sleep).
      currentTime = currentTime.add(const Duration(seconds: 8));
      triggers.add(null);
      await Future<void>.delayed(Duration.zero);

      expect(emissions, hasLength(2));
      expect(emissions[1].single.freshness, DataFreshness.stale);
      expect(timers[1].cancelled, isTrue);
      expect(timers, hasLength(2));

      await sub.cancel();
      await triggers.close();
      await source.close();
    });

    test('cancelling downstream cancels active timer and trigger subscription',
        () async {
      final source = StreamController<List<MonitoringStation>>();
      final triggers = StreamController<void>.broadcast();
      final timers = <_FakeTimer>[];

      final stream = withFreshnessReevaluation(
        source.stream,
        freshnessWindowSeconds: 10,
        now: () => now,
        reevaluateTriggers: triggers.stream,
        createTimer: (delay, cb) {
          final timer = _FakeTimer(delay, cb);
          timers.add(timer);
          return timer;
        },
      );

      final sub = stream.listen((_) {});
      source.add([_station(id: 'p1', lastUpdated: now)]);
      await Future<void>.delayed(Duration.zero);

      expect(timers, hasLength(1));
      expect(timers[0].isActive, isTrue);
      expect(triggers.hasListener, isTrue);

      await sub.cancel();
      expect(timers[0].cancelled, isTrue);
      expect(triggers.hasListener, isFalse);

      await triggers.close();
      await source.close();
    });

    test('propagates upstream errors and closes cleanly on done', () async {
      final source = StreamController<List<MonitoringStation>>();
      final timers = <_FakeTimer>[];

      final stream = withFreshnessReevaluation(
        source.stream,
        freshnessWindowSeconds: 10,
        now: () => now,
        createTimer: (delay, cb) {
          final timer = _FakeTimer(delay, cb);
          timers.add(timer);
          return timer;
        },
      );

      final errors = <Object>[];
      var done = false;
      final sub = stream.listen(
        (_) {},
        onError: errors.add,
        onDone: () => done = true,
      );

      source.add([_station(id: 'p1', lastUpdated: now)]);
      source.addError(StateError('boom'));
      await Future<void>.delayed(Duration.zero);

      expect(errors, hasLength(1));
      expect(errors.single, isA<StateError>());
      expect(timers, hasLength(1));

      await source.close();
      await Future<void>.delayed(Duration.zero);

      expect(timers[0].cancelled, isTrue);
      expect(done, isTrue);
      await sub.cancel();
    });
  });

  testWidgets(
      'real Timer.new flips stationsProvider and stationByIdProvider to stale',
      (tester) async {
    var currentTime = now;
    final source = StreamController<List<MonitoringStation>>();
    addTearDown(source.close);

    final container = ProviderContainer(
      overrides: [
        stationsProvider.overrideWith(
          (ref) => withFreshnessReevaluation(
            source.stream,
            freshnessWindowSeconds: 10,
            now: () => currentTime,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final listSub = container.listen(stationsProvider, (_, _) {});
    final detailSub = container.listen(stationByIdProvider('p1'), (_, _) {});
    addTearDown(listSub.close);
    addTearDown(detailSub.close);

    source.add([_station(id: 'p1', lastUpdated: currentTime)]);
    await tester.pump();

    expect(
      container.read(stationsProvider).asData?.value.single.freshness,
      DataFreshness.current,
    );
    expect(
      container.read(stationByIdProvider('p1')).asData?.value?.freshness,
      DataFreshness.current,
    );

    currentTime = currentTime.add(const Duration(seconds: 10, milliseconds: 1));
    await tester.pump(const Duration(seconds: 10, milliseconds: 1));
    await tester.pump();

    expect(
      container.read(stationsProvider).asData?.value.single.freshness,
      DataFreshness.stale,
    );
    expect(
      container.read(stationByIdProvider('p1')).asData?.value?.freshness,
      DataFreshness.stale,
    );
  });
}
