import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/core/l10n/strings.dart';
import 'package:personal_expense_tracker/data/repositories/auth_repository.dart';
import 'package:personal_expense_tracker/ui/auth/auth_messages.dart';
import 'package:personal_expense_tracker/ui/settings/account_screen.dart';

void main() {
  group('initialsFor', () {
    test('two words → two letters', () {
      expect(initialsFor('Ahmed Fayez', null), 'AF');
      expect(initialsFor('محمد فايز', null), 'مف');
    });
    test('extra spaces and long names', () {
      expect(initialsFor('  sara   ali  hassan ', null), 'SA');
    });
    test('falls back to the email', () {
      expect(initialsFor('', 'zeina@mail.com'), 'Z');
      expect(initialsFor(null, null), '؟');
    });
  });

  test('every auth failure has a message in both languages', () {
    for (final s in const [S(true), S(false)]) {
      for (final f in AuthFailure.values) {
        expect(authFailureMessage(s, f), isNotEmpty);
      }
    }
    expect(authFailureMessage(const S(true), AuthFailure.wrongPassword),
        'كلمة السر الحالية غلط');
  });

  test('account errors map to friendly text', () {
    const s = S(false);
    expect(accountErrorText(s, const AuthException(AuthFailure.network)),
        s.noInternet);
    expect(accountErrorText(s, Exception('boom')), s.somethingWrong);
  });
}
