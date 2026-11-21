/// Raised when a database record does not match the documented mobile
/// contract. Messages name the path/field only; never values, credentials, or
/// request URLs.
class DataContractException implements Exception {
  final String message;

  const DataContractException(this.message);

  @override
  String toString() => message;
}

/// Realtime Database returns `Map<Object?, Object?>`; normalize to string keys.
Map<String, Object?> requireMap(Object? value, String context) {
  if (value is! Map) {
    throw DataContractException('$context is not a JSON object.');
  }
  final result = <String, Object?>{};
  for (final entry in value.entries) {
    final key = entry.key;
    if (key is! String) {
      throw DataContractException('$context has a non-string key.');
    }
    result[key] = entry.value;
  }
  return result;
}

String requireString(
  Map<String, Object?> map,
  String field, {
  required String context,
}) {
  final value = map[field];
  if (value is! String || value.trim().isEmpty) {
    throw DataContractException('$context is missing a valid $field.');
  }
  return value;
}

String? optionalString(
  Map<String, Object?> map,
  String field, {
  required String context,
}) {
  final value = map[field];
  if (value == null) return null;
  if (value is! String) {
    throw DataContractException('$context has a non-string $field.');
  }
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

double requireDouble(
  Map<String, Object?> map,
  String field, {
  required String context,
}) {
  final value = map[field];
  if (value is! num || !value.isFinite) {
    throw DataContractException('$context is missing a numeric $field.');
  }
  return value.toDouble();
}

double? optionalDouble(
  Map<String, Object?> map,
  String field, {
  required String context,
}) {
  final value = map[field];
  if (value == null) return null;
  if (value is! num || !value.isFinite) {
    throw DataContractException('$context has a non-numeric $field.');
  }
  return value.toDouble();
}

bool requireBool(
  Map<String, Object?> map,
  String field, {
  required String context,
}) {
  final value = map[field];
  if (value is! bool) {
    throw DataContractException('$context is missing a boolean $field.');
  }
  return value;
}

bool? optionalBool(
  Map<String, Object?> map,
  String field, {
  required String context,
}) {
  final value = map[field];
  if (value == null) return null;
  if (value is! bool) {
    throw DataContractException('$context has a non-boolean $field.');
  }
  return value;
}

int requireInt(
  Map<String, Object?> map,
  String field, {
  required String context,
}) {
  final value = map[field];
  if (value is! num || !value.isFinite) {
    throw DataContractException('$context is missing a numeric $field.');
  }
  final number = value.round();
  if (value != number) {
    throw DataContractException('$context has a non-integer $field.');
  }
  return number;
}

/// Required whole-number epoch milliseconds (non-negative).
int requireEpochMillis(
  Map<String, Object?> map,
  String field, {
  required String context,
}) {
  final value = map[field];
  if (value is! num || !value.isFinite) {
    throw DataContractException('$context is missing a numeric $field.');
  }
  final millis = value.round();
  if (value != millis || millis < 0) {
    throw DataContractException(
      '$context has an invalid $field (expected non-negative epoch '
      'milliseconds).',
    );
  }
  return millis;
}

/// Optional whole-number value (for example `sequenceNumber`).
int? optionalInt(
  Map<String, Object?> map,
  String field, {
  required String context,
}) {
  final value = map[field];
  if (value == null) return null;
  if (value is! num || !value.isFinite) {
    throw DataContractException('$context has a non-numeric $field.');
  }
  final number = value.round();
  if (value != number) {
    throw DataContractException('$context has a non-integer $field.');
  }
  return number;
}
