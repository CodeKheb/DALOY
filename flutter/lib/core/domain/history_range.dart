import '../models/water_reading.dart';

/// Time-window options for historical water-level charts and statistics.
enum HistoryRange {
  last24Hours(
    label: '24h',
    peakLabel: 'PEAK (24H)',
    duration: Duration(hours: 24),
    queryLimit: 200,
  ),
  last7Days(
    label: '7d',
    peakLabel: 'PEAK (7D)',
    duration: Duration(days: 7),
    queryLimit: 500,
  ),
  last30Days(
    label: '30d',
    peakLabel: 'PEAK (30D)',
    duration: Duration(days: 30),
    queryLimit: 1000,
  );

  const HistoryRange({
    required this.label,
    required this.peakLabel,
    required this.duration,
    required this.queryLimit,
  });

  final String label;
  final String peakLabel;
  final Duration duration;
  final int queryLimit;

  DateTime cutoffFrom(DateTime now) => now.subtract(duration);
}

const List<String> _monthAbbrevs = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Filters [readings] to those at or after `range.cutoffFrom(now)`, preserving
/// the original ordering.
List<WaterReading> filterReadingsByRange(
  List<WaterReading> readings,
  HistoryRange range, {
  DateTime? now,
}) {
  final cutoff = range.cutoffFrom(now ?? DateTime.now());
  return [
    for (final reading in readings)
      if (!reading.timestamp.isBefore(cutoff)) reading,
  ];
}

/// Returns the maximum water level in [readings], or `null` when empty.
double? computePeakWaterLevel(List<WaterReading> readings) {
  if (readings.isEmpty) return null;
  var peak = readings.first.waterLevelCm;
  for (final reading in readings.skip(1)) {
    if (reading.waterLevelCm > peak) {
      peak = reading.waterLevelCm;
    }
  }
  return peak;
}

/// Computes the net rate of water-level change in cm/h across [readings], or
/// `null` when fewer than two readings exist or the span is shorter than
/// [minSpan].
double? computeTrendRateCmPerHour(
  List<WaterReading> readings, {
  Duration minSpan = const Duration(minutes: 1),
}) {
  if (readings.length < 2) return null;
  final first = readings.first;
  final last = readings.last;
  final span = last.timestamp.difference(first.timestamp);
  if (span < minSpan) return null;
  final hours = span.inMilliseconds / Duration.millisecondsPerHour;
  return (last.waterLevelCm - first.waterLevelCm) / hours;
}

/// Formats a trend rate in cm/h for display, avoiding `-0.0 cm/h` and returning
/// `-- cm/h` when unavailable.
String formatTrendRate(double? rateCmPerHour) {
  if (rateCmPerHour == null) return '-- cm/h';
  if (rateCmPerHour.abs() < 0.05) return '0.0 cm/h';
  if (rateCmPerHour > 0) return '+${rateCmPerHour.toStringAsFixed(1)} cm/h';
  return '${rateCmPerHour.toStringAsFixed(1)} cm/h';
}

/// Formats a reading timestamp for chart axes (`HH:mm` for 24h, `MMM d` for
/// multi-day) or log entries (`MMM d, HH:mm` when [includeTimeForMultiDay]).
String formatHistoryTimestamp(
  DateTime timestamp,
  HistoryRange range, {
  bool includeTimeForMultiDay = false,
}) {
  final hhmm =
      '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  if (range == HistoryRange.last24Hours) return hhmm;

  final month = _monthAbbrevs[timestamp.month - 1];
  return includeTimeForMultiDay
      ? '$month ${timestamp.day}, $hhmm'
      : '$month ${timestamp.day}';
}
