import 'package:personal_expense_tracker/core/l10n/strings.dart';
import 'package:personal_expense_tracker/data/repositories/auth_repository.dart';

/// User-facing text for an [AuthFailure].
String authFailureMessage(S s, AuthFailure f) => switch (f) {
      AuthFailure.invalidEmail => s.invalidEmail,
      AuthFailure.weakPassword => s.weakPassword,
      AuthFailure.emailInUse => s.emailInUse,
      AuthFailure.wrongCredentials => s.wrongCredentials,
      AuthFailure.wrongPassword => s.wrongPassword,
      AuthFailure.requiresRecentLogin => s.requiresRecentLogin,
      AuthFailure.tooManyRequests => s.tooManyRequests,
      AuthFailure.network => s.noInternet,
      AuthFailure.unknown => s.somethingWrong,
    };
