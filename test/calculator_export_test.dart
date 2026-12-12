import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/core/l10n/strings.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/domain/calculator.dart';
import 'package:personal_expense_tracker/logic/finance/finance_state.dart';
import 'package:personal_expense_tracker/services/export_service.dart';

String type(String keys) {
  var expr = '';
  for (final k in keys.split('')) {
    expr = Calculator.press(expr, k);
  }
  return expr;
}

void main() {
  group('Calculator.evaluate', () {
    test('respects precedence', () {
      expect(Calculator.evaluate('2+3×4'), 14);
      expect(Calculator.evaluate('10−4÷2'), 8);
    });
    test('rounds floating point noise', () {
      expect(Calculator.evaluate('0.1+0.2'), 0.3);
    });
    test('ignores a trailing operator', () {
      expect(Calculator.evaluate('50+'), 50);
    });
    test('division by zero and junk return null', () {
      expect(Calculator.evaluate('5÷0'), isNull);
      expect(Calculator.evaluate(''), isNull);
      expect(Calculator.evaluate('abc'), isNull);
    });
  });

  group('Calculator.press', () {
    test('replaces repeated operators', () {
      expect(type('5+×'), '5×');
    });
    test('no leading operator', () {
      expect(type('+5'), '5');
    });
    test('single decimal point and max two decimals', () {
      expect(type('1.2.345'), '1.23');
      expect(type('.5'), '0.5');
    });
    test('no leading zeros', () {
      expect(type('007'), '7');
    });
    test('backspace', () {
      expect(Calculator.press('12', '⌫'), '1');
      expect(Calculator.press('', '⌫'), '');
    });
  });

  group('ExportService.buildCsv', () {
    final data = FinanceState(loaded: true);
    final txns = [
      Txn(
        id: '1',
        amount: 120,
        type: TxType.expense,
        categoryId: 'food',
        walletId: kDefaultWalletId,
        date: DateTime(2026, 3, 5, 9, 7),
        note: 'Lunch, "koshary"',
      ),
      Txn(
        id: '2',
        amount: 5000,
        type: TxType.income,
        categoryId: 'salary',
        walletId: kDefaultWalletId,
        date: DateTime(2026, 3, 1),
      ),
    ];

    test('starts with a BOM, uses CRLF and signs expenses', () {
      final csv = ExportService.buildCsv(txns, data, const S(false));
      expect(csv.startsWith('﻿'), isTrue);
      final lines = csv.substring(1).split('\r\n');
      expect(lines, hasLength(3));
      expect(lines[1], startsWith('2026-03-05 09:07,'));
      expect(lines[1], contains(',-120.0,'));
      expect(lines[1], contains('Cash'));
      expect(lines[2], contains(',5000.0,'));
    });

    test('quotes cells containing commas and quotes', () {
      final csv = ExportService.buildCsv(txns, data, const S(false));
      expect(csv, contains('"Lunch, ""koshary"""'));
    });

    test('Arabic headers', () {
      final csv = ExportService.buildCsv(txns, data, const S(true));
      expect(csv.split('\r\n').first, contains('التاريخ'));
    });
  });
}
