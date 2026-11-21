import '../models/data_freshness.dart';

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
  required int? freshnessWindowMinutes,
  DateTime? now,
}) {
  if (measuredAtEpochMs == null) return DataFreshness.unavailable;

  final window = freshnessWindowMinutes;
  if (window == null || window <= 0) return DataFreshness.unavailable;

  final reference = now ?? DateTime.now();
  final age = reference.difference(
    DateTime.fromMillisecondsSinceEpoch(measuredAtEpochMs),
  );
  return age <= Duration(minutes: window)
      ? DataFreshness.current
      : DataFreshness.stale;
}
