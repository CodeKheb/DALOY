import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../config/app_strings.dart';

/// Data freshness classification, maintained strictly independent from road condition.
enum DataFreshness {
  current,
  stale,
  unavailable;

  String get label {
    switch (this) {
      case DataFreshness.current:
        return AppStrings.freshnessCurrent;
      case DataFreshness.stale:
        return AppStrings.freshnessStale;
      case DataFreshness.unavailable:
        return AppStrings.freshnessUnavailable;
    }
  }

  Color get color {
    switch (this) {
      case DataFreshness.current:
        return AppColors.fresh;
      case DataFreshness.stale:
        return AppColors.stale;
      case DataFreshness.unavailable:
        return AppColors.unavailable;
    }
  }

  IconData get icon {
    switch (this) {
      case DataFreshness.current:
        return Icons.circle;
      case DataFreshness.stale:
        return Icons.access_time_rounded;
      case DataFreshness.unavailable:
        return Icons.cloud_off_rounded;
    }
  }

  bool get isStale => this == DataFreshness.stale;
  bool get isUnavailable => this == DataFreshness.unavailable;
  bool get isCurrent => this == DataFreshness.current;
}
