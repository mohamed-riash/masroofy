import 'package:flutter_test/flutter_test.dart';
import 'package:masroofy/core/utils/parse.dart';
import 'package:masroofy/domain/calculator.dart';
import 'package:masroofy/domain/money.dart';
import 'package:masroofy/domain/smart_parser.dart';
import 'package:masroofy/domain/text_utils.dart';
import 'package:masroofy/ui/common/form_widgets.dart';

String type(String keys, [String start = '']) =>
    keys.split('').fold(start, Calculator.press);

void main() {
  group('Calculator limits', () {
    test('stops at 9 digits before the decimal point', () {
      expect(type('123456789999'), '123456789');
      expect(Calculator.exceedsLimit('123456789', '9'), isTrue);
      // Decimals are still allowed after 9 digits.
      expect(type('.55', '12345678'), '12345678.55');
      expect(type('.5', '999999999'), '999999999.');
    });

    test('refuses an operation whose result exceeds the maximum', () {
      final e = type('999999999×');
      expect(Calculator.press(e, '2'), e);
      expect(Calculator.exceedsLimit(e, '2'), isTrue);
      expect(Calculator.press(e, '1'), '999999999×1');
      expect(Calculator.press('999999999', '+'), '999999999+');
      expect(Calculator.press('999999999+', '1'), '999999999+');
    });

    test('mashing digits and × never reaches Infinity', () {
      var e = '';
      for (var i = 0; i < 200; i++) {
        e = Calculator.press(e, i % 11 == 10 ? Calculator.times : '9');
      }
      expect(e.length, lessThanOrEqualTo(Calculator.maxLength));
      final v = Calculator.evaluate(e);
      expect(v == null || Money.isValid(v), isTrue);
    });

    test('caps the expression length', () {
      var e = '';
      for (var i = 0; i < 40; i++) {
        e = Calculator.press(e, '1');
        e = Calculator.press(e, Calculator.plus);
      }
      expect(e.length, lessThanOrEqualTo(Calculator.maxLength));
    });

    test('backspace and normal keys are not limit errors', () {
      expect(Calculator.exceedsLimit('123', '⌫'), isFalse);
      expect(Calculator.exceedsLimit('123', '4'), isFalse);
      // Refused for syntax, not size: a third decimal.
      expect(Calculator.exceedsLimit('1.25', '5'), isFalse);
    });

    test('evaluate rejects out-of-range results', () {
      expect(Calculator.evaluate('999999999'), 999999999);
      expect(Calculator.evaluate('9999999999'), isNull);
    });
  });

  group('Amount fields', () {
    test('parseAmount rejects values above the maximum', () {
      expect(parseAmount('999,999,999'), Money.max);
      expect(parseAmount('999999999.5'), isNull);
      expect(parseAmount('1000000000'), isNull);
      expect(parseAmount('9' * 400), isNull);
      expect(parseAmount('١٬٢٥٠٫٥'), 1250.5);
    });

    test('formatter keeps the old text when the new one is too large', () {
      const old = TextEditingValue(text: '999999999');
      const next = TextEditingValue(text: '9999999999');
      var value = next;
      for (final f in amountInputFormatters) {
        value = f.formatEditUpdate(old, value);
      }
      expect(value.text, '999999999');
    });
  });

  group('Parsers', () {
    test('text numbers too long for a double are ignored', () {
      expect(TextUtils.parseNumber('9' * 400), isNull);
    });

    test('smart add ignores amounts above the maximum', () {
      final r = SmartParser.parse('دفعت 5000000000 أكل', now: DateTime(2026));
      expect(r.amount, isNull);
    });
  });

  group('Firestore readers', () {
    test('non-finite numbers fall back instead of crashing', () {
      expect(readDouble(double.infinity), 0);
      expect(readDouble(double.nan, 5), 5);
      expect(readInt(double.infinity), 0);
      expect(readDouble(12.5), 12.5);
      expect(readInt(7.9), 7);
    });
  });
}
