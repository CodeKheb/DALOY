import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/relative_time_formatter.dart';

/// Rebuilds its child at minute boundaries relative to [timestamp] so relative
/// age labels (`>10s`, `1 min ago`, `2 min ago`, ...) stay current without
/// manual refreshes.
class RelativeTimeBuilder extends StatefulWidget {
  final DateTime? timestamp;
  final Widget Function(BuildContext context, DateTime now) builder;
  final DateTime Function() clock;

  const RelativeTimeBuilder({
    super.key,
    required this.timestamp,
    required this.builder,
    this.clock = DateTime.now,
  });

  @override
  State<RelativeTimeBuilder> createState() => _RelativeTimeBuilderState();
}

class _RelativeTimeBuilderState extends State<RelativeTimeBuilder> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scheduleNextTick();
  }

  @override
  void didUpdateWidget(covariant RelativeTimeBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.timestamp != oldWidget.timestamp) {
      _scheduleNextTick();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  void _scheduleNextTick() {
    _timer?.cancel();
    _timer = null;
    final ts = widget.timestamp;
    if (ts == null) return;

    final delay = nextRelativeAgeTickDelay(ts, now: widget.clock());
    _timer = Timer(delay, () {
      if (!mounted) return;
      setState(() {});
      _scheduleNextTick();
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, widget.clock());
  }
}
