import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:personal_expense_tracker/core/utils/error_reporter.dart';
import 'package:personal_expense_tracker/firebase_options.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `--dart-define=USE_FIREBASE_EMULATOR=true` points Auth and Firestore at the
/// Firebase Local Emulator Suite instead of production. Used by the
/// integration tests so they never touch real accounts.
const useFirebaseEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');

/// Host of the emulator suite as seen from the device. The default works on a
/// physical phone after `adb reverse tcp:9099 tcp:9099` (and 8080); use
/// `10.0.2.2` on an Android emulator.
const firebaseEmulatorHost = String.fromEnvironment(
  'FIREBASE_EMULATOR_HOST',
  defaultValue: '127.0.0.1',
);

/// Everything the app needs before the first frame.
Future<SharedPreferences> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await _setUpCrashReporting();

  // Offline-first: keep every document cached on the device so the app works
  // without a connection and syncs when it comes back. Tests start clean.
  FirebaseFirestore.instance.settings = Settings(
    persistenceEnabled: !useFirebaseEmulator,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  if (useFirebaseEmulator) {
    await FirebaseAuth.instance.useAuthEmulator(
      firebaseEmulatorHost,
      9099,
      automaticHostMapping: false,
    );
    FirebaseFirestore.instance.useFirestoreEmulator(
      firebaseEmulatorHost,
      8080,
      automaticHostMapping: false,
    );
  }

  await initializeDateFormatting();
  return SharedPreferences.getInstance();
}

Future<void> _setUpCrashReporting() async {
  // Crashlytics has no desktop/web implementation.
  final supported =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (!supported) return;

  // Crash reports only make sense for real users on release builds.
  final enabled = kReleaseMode && !useFirebaseEmulator;
  final crashlytics = FirebaseCrashlytics.instance;
  await crashlytics.setCrashlyticsCollectionEnabled(enabled);
  if (!enabled) return;
  ErrorReporter.enabled = true;

  // Framework errors (build/layout/paint) and uncaught async errors.
  FlutterError.onError = crashlytics.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(crashlytics.recordError(error, stack, fatal: true));
    return true;
  };
}
