/// Formats how long ago [lastUpdated] occurred relative to [now].
///
/// Under 1 minute, readings that are [isStale] or older than 10 seconds render
/// as `>10s` rather than `Just now`, then switch to minute-based labels
/// (`1 min ago`, `2 min ago`, ...).
String formatRelativeAge(
  DateTime lastUpdated, {
  bool isStale = false,
  bool includeAgo = true,
  DateTime? now,
}) {
  final diff = (now ?? DateTime.now()).difference(lastUpdated);
  final suffix = includeAgo ? ' ago' : '';

  if (diff.inMinutes < 1) {
    if (isStale || diff > const Duration(seconds: 10)) {
      return '>10s';
    }
    return 'Just now';
  }
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes} min$suffix';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours}h ${diff.inMinutes % 60}m$suffix';
  }
  return '${diff.inDays}d$suffix';
}

/// Returns the delay until [lastUpdated]'s relative age crosses the next
/// minute boundary so minute labels advance automatically.
Duration nextRelativeAgeTickDelay(
  DateTime lastUpdated, {
  DateTime? now,
}) {
  final elapsedMs = (now ?? DateTime.now()).difference(lastUpdated).inMilliseconds;
  if (elapsedMs < 0) {
    return Duration(
      milliseconds: (-elapsedMs).clamp(1000, Duration.millisecondsPerMinute),
    );
  }
  final msIntoMinute = elapsedMs % Duration.millisecondsPerMinute;
  final delayMs = Duration.millisecondsPerMinute - msIntoMinute;
  return Duration(
    milliseconds: delayMs < 1 ? Duration.millisecondsPerMinute : delayMs,
  );
}
