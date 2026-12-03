import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Raised when a required runtime configuration value is missing or unusable.
///
/// The message must never contain a secret value, only key names.
class AppConfigException implements Exception {
  final String message;

  const AppConfigException(this.message);

  @override
  String toString() => message;
}

/// Typed accessors for the gitignored `.env` file.
///
/// Accessors return `null` rather than inventing defaults when a value is
/// absent, so callers can decide how to present an unresolved configuration.
class Env {
  const Env._();

  static const String _freshnessWindowKey = 'FRESHNESS_WINDOW_SECONDS';

  static String _value(String key) => (dotenv.maybeGet(key) ?? '').trim();

  /// Returns the trimmed value, or `null` when it is blank.
  static String? optional(String key) {
    final value = _value(key);
    return value.isEmpty ? null : value;
  }

  /// Returns the trimmed value or throws [AppConfigException] naming [key].
  static String require(String key) {
    final value = optional(key);
    if (value == null) {
      throw AppConfigException(
        'Missing required configuration value: $key. '
        'Set it in flutter/.env (see .env.example).',
      );
    }
    return value;
  }

  static String? get firebaseApiKey => optional('FIREBASE_API_KEY');
  static String? get firebaseAuthDomain => optional('FIREBASE_AUTH_DOMAIN');
  static String? get firebaseProjectId => optional('FIREBASE_PROJECT_ID');
  static String? get firebaseMessagingSenderId =>
      optional('FIREBASE_MESSAGING_SENDER_ID');
  static String? get firebaseDatabaseUrl => optional('FIREBASE_DATABASE_URL');
  static String? get firebaseAndroidAppId => optional('FIREBASE_ANDROID_APP_ID');
  static String? get firebaseIosBundleId => optional('FIREBASE_IOS_BUNDLE_ID');

  static String? get mobileTestEmail => optional('MOBILE_TEST_EMAIL');
  static String? get mobileTestPassword => optional('MOBILE_TEST_PASSWORD');

  /// Approved freshness window in seconds, or `null` while it is unapproved.
  ///
  /// A blank or non-positive value means "not configured"; freshness must then
  /// be reported as Unavailable instead of assuming a duration.
  static int? get freshnessWindowSeconds {
    final raw = optional(_freshnessWindowKey);
    if (raw == null) return null;
    final seconds = int.tryParse(raw);
    if (seconds == null || seconds <= 0) return null;
    return seconds;
  }

  static bool get useMock => _value('USE_MOCK').toLowerCase() == 'true';

  static String? get cartoApiKey => optional('CARTO_API_KEY');

  /// CARTO Voyager (light) / Dark Matter (dark) raster tile URL.
  ///
  /// Appends `?key=...` when `CARTO_API_KEY` is configured in `.env`.
  static String cartoTileUrl({required bool isDark}) {
    final base = isDark
        ? 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png'
        : 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png';
    final key = cartoApiKey;
    return key == null ? base : '$base?key=${Uri.encodeQueryComponent(key)}';
  }
}
