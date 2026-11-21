import 'dto_contract.dart';

/// Roles the deployed rules allow under `accountRoles/{uid}/role`.
enum AccountRole { user, admin, device }

/// Parse a raw role value. Anything unrecognized returns `null` so callers can
/// report unresolved authorization instead of assuming a role.
AccountRole? parseAccountRole(Object? raw) {
  switch (raw) {
    case 'user':
      return AccountRole.user;
    case 'admin':
      return AccountRole.admin;
    case 'device':
      return AccountRole.device;
    default:
      return null;
  }
}

/// `GET /accountRoles/{uid}.json`
///
/// `null` body means no role record (unresolved authorization), not `user`.
class AccountRoleDto {
  final AccountRole role;

  /// Present only for `device` roles.
  final String? nodeId;

  /// Present only for `device` roles.
  final String? pointId;

  const AccountRoleDto({
    required this.role,
    this.nodeId,
    this.pointId,
  });

  static AccountRoleDto? fromBody(Object? body) {
    if (body == null) return null;

    final map = requireMap(body, 'accountRoles record');
    final rawRole = map['role'];
    final role = parseAccountRole(rawRole);
    if (role == null) {
      throw const DataContractException(
        'accountRoles record is missing a recognized role.',
      );
    }

    if (role == AccountRole.device) {
      return AccountRoleDto(
        role: role,
        nodeId: requireString(map, 'nodeId', context: 'device role'),
        pointId: requireString(map, 'pointId', context: 'device role'),
      );
    }

    return AccountRoleDto(role: role);
  }
}
