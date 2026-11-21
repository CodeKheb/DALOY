import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app/app.dart';
import 'app/startup_error_app.dart';
import 'config/env.dart';
import 'config/firebase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    runApp(
      const StartupErrorApp(
        message: 'The .env configuration asset is missing or unreadable. '
            'Copy .env.example to .env and fill in the Firebase values.',
      ),
    );
    return;
  }

  // `USE_MOCK=true` keeps the in-memory data layer for offline UI work and
  // intentionally skips Firebase initialization.
  if (!Env.useMock) {
    try {
      await Firebase.initializeApp(
        options: FirebaseConfig.optionsForCurrentPlatform(),
      );
      // Cache reads on disk for offline display. Must run before any database
      // use; cached data is always labeled by the offline banner.
      FirebaseDatabase.instance.setPersistenceEnabled(true);
    } on AppConfigException catch (error) {
      runApp(StartupErrorApp(message: error.message));
      return;
    } catch (_) {
      runApp(
        const StartupErrorApp(
          message: 'Firebase could not be initialized. Check the Firebase '
              'project values in .env and the network connection.',
        ),
      );
      return;
    }
  }

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const DaloyApp());
}
