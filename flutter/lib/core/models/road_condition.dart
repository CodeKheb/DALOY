import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../config/app_strings.dart';

/// Road passability condition classification.
enum RoadCondition {
  safe,
  caution,
  notPassable;

  String get label {
    switch (this) {
      case RoadCondition.safe:
        return AppStrings.conditionSafe;
      case RoadCondition.caution:
        return AppStrings.conditionCaution;
      case RoadCondition.notPassable:
        return AppStrings.conditionNotPassable;
    }
  }

  String get description {
    switch (this) {
      case RoadCondition.safe:
        return AppStrings.conditionSafeDesc;
      case RoadCondition.caution:
        return AppStrings.conditionCautionDesc;
      case RoadCondition.notPassable:
        return AppStrings.conditionNotPassableDesc;
    }
  }

  Color get color {
    switch (this) {
      case RoadCondition.safe:
        return AppColors.safe;
      case RoadCondition.caution:
        return AppColors.caution;
      case RoadCondition.notPassable:
        return AppColors.notPassable;
    }
  }

  Color get containerColor {
    switch (this) {
      case RoadCondition.safe:
        return AppColors.safeContainer;
      case RoadCondition.caution:
        return AppColors.cautionContainer;
      case RoadCondition.notPassable:
        return AppColors.notPassableContainer;
    }
  }

  Color get borderColor {
    switch (this) {
      case RoadCondition.safe:
        return AppColors.safeBorder;
      case RoadCondition.caution:
        return AppColors.cautionBorder;
      case RoadCondition.notPassable:
        return AppColors.notPassableBorder;
    }
  }

  IconData get icon {
    switch (this) {
      case RoadCondition.safe:
        return Icons.check_circle_rounded;
      case RoadCondition.caution:
        return Icons.warning_amber_rounded;
      case RoadCondition.notPassable:
        return Icons.dangerous_rounded;
    }
  }

  bool get isDangerous => this == RoadCondition.caution || this == RoadCondition.notPassable;
}
