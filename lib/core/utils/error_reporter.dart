import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Sends handled-but-unexpected errors to Crashlytics (release builds only).
abstract final class ErrorReporter {
  /// Switched on by `bootstrap()` once Crashlytics is ready.
  static bool enabled = false;

  static void report(Object error, StackTrace? stack, {String? reason}) {
    debugPrint('${reason ?? 'Error'}: $error');
    if (!enabled) return;
    unawaited(
      FirebaseCrashlytics.instance.recordError(error, stack, reason: reason),
    );
  }
}
