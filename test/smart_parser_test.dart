import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/data/models/enums.dart';
import 'package:personal_expense_tracker/domain/smart_parser.dart';

void main() {
  final now = DateTime(2026, 12, 12, 20);

  test('Egyptian Arabic expense with category and place', () {
    final r = SmartParser.parse('صرفت 150 جنيه أكل في كشري التحرير', now: now);
    expect(r.amount, 150);
    expect(r.type, TxType.expense);
    expect(r.categoryId, 'food');
    expect(r.date, DateTime(2026, 12, 12));
    expect(r.note, 'أكل في كشري التحرير');
  });

  test('salary with Arabic digits and thousand word', () {
    final r = SmartParser.parse('قبضت المرتب ١٢ ألف', now: now);
    expect(r.amount, 12000);
    expect(r.type, TxType.income);
    expect(r.categoryId, 'salary');
    expect(r.note, 'المرتب');
  });

  test('English with yesterday', () {
    final r = SmartParser.parse('uber 85 yesterday', now: now);
    expect(r.amount, 85);
    expect(r.type, TxType.expense);
    expect(r.categoryId, 'transport');
    expect(r.date, DateTime(2026, 12, 11));
    expect(r.note, 'uber');
  });

  test('decimals and thousands separators', () {
    final r = SmartParser.parse('paid 1,250.75 for electricity bill', now: now);
    expect(r.amount, 1250.75);
    expect(r.categoryId, 'bills');
  });

  test('k suffix', () {
    final r = SmartParser.parse('rent 5k', now: now);
    expect(r.amount, 5000);
    expect(r.categoryId, 'housing');
  });

  test('word number when no digits', () {
    final r = SmartParser.parse('دفعت ميتين جنيه بنزين امبارح', now: now);
    expect(r.amount, 200);
    expect(r.categoryId, 'car');
    expect(r.date, DateTime(2026, 12, 11));
  });

  test('no amount', () {
    final r = SmartParser.parse('قهوة', now: now);
    expect(r.amount, isNull);
    expect(r.isComplete, isFalse);
    expect(r.categoryId, 'food');
  });

  test('day before yesterday', () {
    final r = SmartParser.parse('اول امبارح 60 مواصلات', now: now);
    expect(r.date, DateTime(2026, 12, 10));
    expect(r.amount, 60);
    expect(r.categoryId, 'transport');
  });
}
