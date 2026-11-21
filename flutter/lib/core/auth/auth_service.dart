import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/env.dart';
import '../../data/dtos/account_role_dto.dart';

export '../../data/dtos/account_role_dto.dart' show AccountRole;

/// Thrown when data access is attempted without an authorized session.
class AuthRequiredException implements Exception {
  final String userMessage;

  const AuthRequiredException(this.userMessage);

  @override
  String toString() => userMessage;
}

/// Lifecycle of the app's Firebase Authentication + authorization bootstrap.
enum AuthPhase {
  /// Signed in and authorized by an `accountRoles` record.
  authorized,

  /// No session, and no usable test credentials were configured.
  unauthenticated,

  /// Signed in, but the role record is missing, unrecognized, or a device role.
  unresolvedAuthorization,

  /// Sign-in or the role read failed (network, wrong password, rules, etc.).
  failure,
}

/// Safe-to-display authentication result. Never carries tokens or passwords.
class AuthSession {
  final AuthPhase phase;
  final AccountRole? role;

  /// Human-readable explanation for non-authorized phases. Contains no
  /// credentials, email addresses, tokens, or request URLs.
  final String? message;

  const AuthSession({required this.phase, this.role, this.message});

  bool get isAuthorized => phase == AuthPhase.authorized;
}

/// Wraps [FirebaseAuth] and the one-time `accountRoles` self-registration.
///
/// Flow (per FLUTTER_PLAN Stage 2):
/// 1. Reuse the persisted session when present.
/// 2. Otherwise sign in with `MOBILE_TEST_EMAIL` / `MOBILE_TEST_PASSWORD`.
/// 3. Read `accountRoles/{uid}/role`; create `{role: 'user'}` once when absent.
/// 4. `user` / `admin` proceed; `device` and unrecognized values are unresolved.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseDatabase? database})
      : _auth = auth ?? FirebaseAuth.instance,
        _database = database ?? FirebaseDatabase.instance;

  final FirebaseAuth _auth;
  final FirebaseDatabase _database;

  /// Emits the current session, then re-resolves whenever the SDK's auth
  /// session changes (sign-in, sign-out, token invalidation).
  Stream<AuthSession> watch() async* {
    yield await resolve();
    yield* _auth.authStateChanges().asyncMap((_) => resolve());
  }

  /// Resolves (and if needed establishes) the current session and role.
  Future<AuthSession> resolve() async {
    try {
      final user = await _ensureSignedIn();
      if (user == null) {
        return const AuthSession(
          phase: AuthPhase.unauthenticated,
          message: 'Sign-in is not configured. Set MOBILE_TEST_EMAIL and '
              'MOBILE_TEST_PASSWORD in flutter/.env, then restart the app.',
        );
      }
      return await _resolveRole(user);
    } on FirebaseAuthException catch (error) {
      return AuthSession(
        phase: AuthPhase.failure,
        message: _describeAuthError(error),
      );
    } on FirebaseException catch (error) {
      return AuthSession(
        phase: AuthPhase.failure,
        message: _describeDatabaseError(error),
      );
    } catch (_) {
      return const AuthSession(
        phase: AuthPhase.failure,
        message: 'Authentication could not be completed. Check the network '
            'connection and Firebase configuration, then try again.',
      );
    }
  }

  Future<User?> _ensureSignedIn() async {
    final existing = _auth.currentUser;
    if (existing != null) return existing;

    final email = Env.mobileTestEmail;
    final password = Env.mobileTestPassword;
    if (email == null || password == null) return null;

    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return credential.user;
  }

  Future<AuthSession> _resolveRole(User user) async {
    final uid = user.uid;
    final roleRef = _database.ref('accountRoles/$uid/role');

    Object? rawRole;
    try {
      rawRole = (await _readWithOneTokenRefresh(roleRef)).value;
    } on FirebaseException catch (error) {
      return AuthSession(
        phase: AuthPhase.unresolvedAuthorization,
        message: 'The account role could not be read: '
            '${_describeDatabaseError(error)}',
      );
    }

    if (rawRole == null) {
      final registered = await _registerUserRole(uid);
      if (!registered) {
        return const AuthSession(
          phase: AuthPhase.unresolvedAuthorization,
          message: 'This account has no role record and one could not be '
              'created. Reads will be denied until authorization is resolved.',
        );
      }
      rawRole = 'user';
    }

    final role = parseAccountRole(rawRole);
    if (role == null) {
      return const AuthSession(
        phase: AuthPhase.unresolvedAuthorization,
        message: 'This account has an unrecognized role. Authorization is '
            'unresolved; contact the project administrator.',
      );
    }
    if (role == AccountRole.device) {
      return const AuthSession(
        phase: AuthPhase.unresolvedAuthorization,
        message: 'This is a sensor-device account, not a mobile user account.',
      );
    }

    return AuthSession(phase: AuthPhase.authorized, role: role);
  }

  /// Creates `accountRoles/{uid}` with `role: user` exactly once.
  Future<bool> _registerUserRole(String uid) async {
    try {
      await _database.ref('accountRoles/$uid').set({'role': 'user'});
      return true;
    } on FirebaseException {
      // Rules allow this only for the caller's own missing record. A denial is
      // reported as unresolved authorization; never retried in a loop.
      return false;
    }
  }

  Future<DataSnapshot> _readWithOneTokenRefresh(
    DatabaseReference reference,
  ) async {
    try {
      return await reference.get();
    } on FirebaseException catch (error) {
      if (!_isExpiredToken(error)) rethrow;
      final user = _auth.currentUser;
      if (user == null) rethrow;
      await user.getIdToken(true);
      return reference.get();
    }
  }

  static bool _isExpiredToken(FirebaseException error) {
    final message = error.message?.toLowerCase() ?? '';
    return message.contains('expired');
  }

  static String _describeAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-not-found':
        return 'Sign-in failed: the configured email or password is incorrect.';
      case 'user-disabled':
        return 'Sign-in failed: this account is disabled.';
      case 'operation-not-allowed':
        return 'Sign-in failed: email/password sign-in is not enabled for '
            'this Firebase project.';
      case 'too-many-requests':
        return 'Sign-in failed: too many attempts. Try again later.';
      case 'network-request-failed':
        return 'Sign-in failed: the device could not reach Firebase.';
      default:
        return 'Sign-in failed (${error.code}). Check the Firebase '
            'configuration and the test account.';
    }
  }

  static String _describeDatabaseError(FirebaseException error) {
    final message = error.message?.toLowerCase() ?? '';
    if (message.contains('permission denied')) {
      return 'permission denied by the database rules';
    }
    if (message.contains('expired')) {
      return 'the authentication token expired';
    }
    if (message.contains('network') || message.contains('timeout')) {
      return 'the device could not reach Firebase';
    }
    return 'database error (${error.code})';
  }
}

// --- Providers ---

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firebaseDatabaseProvider = Provider<FirebaseDatabase>((ref) {
  return FirebaseDatabase.instance;
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    auth: ref.watch(firebaseAuthProvider),
    database: ref.watch(firebaseDatabaseProvider),
  );
});

/// Auth status plus role resolution. Stages 5+ gate reads on an authorized
/// session; mock mode never evaluates this provider.
final authStateProvider = StreamProvider<AuthSession>((ref) {
  return ref.watch(authServiceProvider).watch();
});
