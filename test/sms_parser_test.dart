import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/data/models/enums.dart';
import 'package:personal_expense_tracker/domain/sms_parser.dart';

void main() {
  final now = DateTime(2026, 12, 12, 15);

  SmsParseResult parse(String s) {
    final r = SmsParser.parse(s, now: now);
    expect(r, isNotNull, reason: s);
    return r!;
  }

  test('CIB card purchase in English', () {
    final r = parse(
        'Your CIB card ending with 1234 was charged for EGP 250.00 at CARREFOUR MAADI on 12/12/2026 14:30. Available balance EGP 5,000.00');
    expect(r.amount, 250);
    expect(r.type, TxType.expense);
    expect(r.merchant, 'CARREFOUR MAADI');
    expect(r.categoryId, 'groceries');
    expect(r.balanceAfter, 5000);
    expect(r.date, DateTime(2026, 12, 12));
    expect(r.walletHint, WalletType.card);
  });

  test('Arabic debit with balance after the amount', () {
    final r = parse(
        'تم خصم مبلغ 500.00 جنيه من حسابك رقم ***1234 لدى UBER يوم 11/12 الرصيد المتاح 3,450.00 جنيه');
    expect(r.amount, 500);
    expect(r.type, TxType.expense);
    expect(r.merchant, 'UBER');
    expect(r.categoryId, 'transport');
    expect(r.balanceAfter, 3450);
    expect(r.date, DateTime(2026, 12, 11));
  });

  test('Arabic salary deposit is income', () {
    final r = parse('تم إيداع مبلغ 12,000.00 جنيه في حسابك رقم ***5678 بتاريخ 01/12/2026');
    expect(r.amount, 12000);
    expect(r.type, TxType.income);
    expect(r.walletHint, WalletType.bank);
  });

  test('Vodafone Cash transfer out', () {
    final r = parse(
        'تم تحويل 200 جنيه لرقم 01012345678 بنجاح من فودافون كاش. رصيدك الحالي 350.50 جنيه');
    expect(r.amount, 200);
    expect(r.type, TxType.expense);
    expect(r.merchant, '01012345678');
    expect(r.walletHint, WalletType.mobileWallet);
    expect(r.balanceAfter, 350.5);
  });

  test('Vodafone Cash money received', () {
    final r = parse('تم استلام مبلغ 750 جنيه من رقم 01123456789 رصيدك الحالي 1100.5 جنيه');
    expect(r.amount, 750);
    expect(r.type, TxType.income);
    expect(r.merchant, '01123456789');
  });

  test('InstaPay received in English', () {
    final r = parse('You have received EGP 1,500.00 from AHMED M via InstaPay. Ref 123456');
    expect(r.amount, 1500);
    expect(r.type, TxType.income);
    expect(r.merchant, 'AHMED M');
    expect(r.walletHint, WalletType.mobileWallet);
  });

  test('purchase with currency after the amount', () {
    final r = parse('تم شراء بمبلغ 89.99 EGP من NOON بطاقة رقم 1234');
    expect(r.amount, 89.99);
    expect(r.type, TxType.expense);
    expect(r.merchant, 'NOON');
    expect(r.categoryId, 'shopping');
  });

  test('ATM withdrawal becomes a transfer', () {
    final r = parse('Your account 1234 has been debited with EGP 3,000.00 ATM cash withdrawal');
    expect(r.amount, 3000);
    expect(r.type, TxType.transfer);
  });

  test('Arabic-Indic digits', () {
    final r = parse('تم خصم ١٥٠ جنيه من بطاقتك لدى طلبات');
    expect(r.amount, 150);
    expect(r.categoryId, 'food');
  });

  test('credited message', () {
    final r = parse('Dear customer, EGP 450.00 has been credited to your account');
    expect(r.amount, 450);
    expect(r.type, TxType.income);
  });

  test('non-transaction text returns null', () {
    expect(SmsParser.parse('Your OTP is 123456', now: now), isNull);
    expect(SmsParser.parse('', now: now), isNull);
    expect(SmsParser.parse('أهلا بيك عامل ايه', now: now), isNull);
  });
}
