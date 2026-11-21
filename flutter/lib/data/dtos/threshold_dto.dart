import 'dto_contract.dart';

/// `GET /thresholds.json` -> `current`.
///
/// Uses the deployed `*ExclusiveCm` names. `warningMaxExclusiveCm` is carried
/// for display only; its relationship to a passability status is unresolved.
/// `isOfficiallyValidated` is preserved and never flipped.
class ThresholdDto {
  final int version;
  final String unit;
  final double safeMaxExclusiveCm;
  final double cautionMaxExclusiveCm;
  final double warningMaxExclusiveCm;
  final bool isOfficiallyValidated;

  const ThresholdDto({
    required this.version,
    required this.unit,
    required this.safeMaxExclusiveCm,
    required this.cautionMaxExclusiveCm,
    required this.warningMaxExclusiveCm,
    required this.isOfficiallyValidated,
  });

  /// Parses the `/thresholds` body. `null` or a missing `current` child means
  /// classification is unavailable; no fallback thresholds are invented.
  static ThresholdDto? fromBody(Object? body) {
    if (body == null) return null;

    final root = requireMap(body, 'thresholds');
    final current = root['current'];
    if (current == null) return null;

    return fromCurrentMap(current);
  }

  static ThresholdDto fromCurrentMap(Object? current) {
    final context = 'thresholds/current';
    final map = requireMap(current, context);

    final safe = requireDouble(map, 'safeMaxExclusiveCm', context: context);
    final caution = requireDouble(
      map,
      'cautionMaxExclusiveCm',
      context: context,
    );
    final warning = requireDouble(
      map,
      'warningMaxExclusiveCm',
      context: context,
    );
    if (safe < 0 || caution < 0 || warning < 0) {
      throw const DataContractException(
        'thresholds/current has a negative boundary.',
      );
    }

    return ThresholdDto(
      version: requireInt(map, 'version', context: context),
      unit: requireString(map, 'unit', context: context),
      safeMaxExclusiveCm: safe,
      cautionMaxExclusiveCm: caution,
      warningMaxExclusiveCm: warning,
      isOfficiallyValidated: requireBool(
        map,
        'isOfficiallyValidated',
        context: context,
      ),
    );
  }
}
