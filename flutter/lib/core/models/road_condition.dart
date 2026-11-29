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

  Color colorFor(DaloyColors c) {
    switch (this) {
      case RoadCondition.safe:
        return c.safe;
      case RoadCondition.caution:
        return c.caution;
      case RoadCondition.notPassable:
        return c.notPassable;
    }
  }

  Color containerColorFor(DaloyColors c) {
    switch (this) {
      case RoadCondition.safe:
        return c.safeContainer;
      case RoadCondition.caution:
        return c.cautionContainer;
      case RoadCondition.notPassable:
        return c.notPassableContainer;
    }
  }

  Color borderColorFor(DaloyColors c) =>
      colorFor(c).withValues(alpha: 0.32);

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

  bool get isDangerous =>
      this == RoadCondition.caution || this == RoadCondition.notPassable;
}
