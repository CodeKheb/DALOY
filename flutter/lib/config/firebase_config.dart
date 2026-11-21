import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'env.dart';

/// Builds [FirebaseOptions] from the gitignored `.env` file.
///
/// No `google-services.json` / `GoogleService-Info.plist` is required; the
/// options are constructed at runtime. Platforms whose application ID is not
/// defined in `.env` fail with a configuration error rather than guessing.
class FirebaseConfig {
  const FirebaseConfig._();

  /// Firebase options for the current platform.
  ///
  /// Stage 1 configures Android only. iOS needs a Firebase *application ID*
  /// (not just the bundle ID), and web needs a web app ID; neither is defined
  /// in `.env` yet, so those platforms raise [AppConfigException].
  static FirebaseOptions optionsForCurrentPlatform() {
    if (kIsWeb) {
      throw const AppConfigException(
        'Firebase is not configured for web: .env defines no web application '
        'ID. Add web support when that target is planned.',
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return _androidOptions();
      case TargetPlatform.iOS:
        throw const AppConfigException(
          'Firebase is not configured for iOS: .env has FIREBASE_IOS_BUNDLE_ID '
          'but no iOS application ID. Add the iOS app to the plan first.',
        );
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
      case TargetPlatform.fuchsia:
        throw const AppConfigException(
          'Firebase is only configured for Android in this build. '
          'Run on a connected Android device or emulator.',
        );
    }
  }

  static FirebaseOptions _androidOptions() {
    return FirebaseOptions(
      apiKey: Env.require('FIREBASE_API_KEY'),
      appId: Env.require('FIREBASE_ANDROID_APP_ID'),
      projectId: Env.require('FIREBASE_PROJECT_ID'),
      messagingSenderId: Env.require('FIREBASE_MESSAGING_SENDER_ID'),
      databaseURL: Env.require('FIREBASE_DATABASE_URL'),
      authDomain: Env.firebaseAuthDomain,
    );
  }
}
