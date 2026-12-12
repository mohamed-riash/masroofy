import 'package:equatable/equatable.dart';
import 'package:masroofy/data/models/enums.dart';
import 'package:masroofy/domain/analytics.dart';
import 'package:masroofy/domain/money.dart';
import 'package:masroofy/domain/smart_parser.dart';
import 'package:masroofy/domain/text_utils.dart';

class SmsParseResult extends Equatable {
  const SmsParseResult({
    required this.amount,
    required this.type,
    this.merchant,
    this.categoryId,
    this.date,
    this.walletHint,
    this.balanceAfter,
  });

  final double amount;

  /// ATM withdrawals come back as [TxType.transfer] (bank → cash).
  final TxType type;
  final String? merchant;
  final String? categoryId;
  final DateTime? date;
  final WalletType? walletHint;
  final double? balanceAfter;

  @override
  List<Object?> get props =>
      [amount, type, merchant, categoryId, date, walletHint, balanceAfter];
}

/// Reads transaction SMS from Egyptian banks and mobile wallets that the
/// user pastes into the app. No SMS permission is needed.
abstract final class SmsParser {
  static const String _currency =
      r'(?:egp|e\.g\.p|l\.e\.?|le|جنيه(?:ا|ات)?|جنية|ج\.م\.?|جم|ج)';
  static const String _num = r'(\d{1,3}(?:,\d{3})+(?:\.\d+)?|\d+(?:\.\d+)?)';

  static const List<String> _incomeKeys = [
    'credited', 'received', 'deposit', 'deposited', 'refund', 'refunded',
    'reversal', 'cash in', 'incoming', 'ايداع', 'استلام', 'استلمت', 'اضافه',
    'اضافة', 'وارد', 'واردة', 'استرداد', 'تم ايداع', 'حوالة واردة',
  ];

  static const List<String> _expenseKeys = [
    'debited', 'charged', 'purchase', 'purchased', 'withdrawal', 'withdrawn',
    'withdraw', 'paid', 'payment', 'sent', 'transferred', 'spent', 'خصم',
    'سحب', 'شراء', 'دفع', 'تحويل', 'سداد', 'مشتريات', 'ارسال',
  ];

  static const List<String> _withdrawalKeys = [
    'atm', 'cash withdrawal', 'سحب نقدي', 'ماكينة', 'ماكينه', 'سحب من',
    'سحب مبلغ', 'تم سحب',
  ];

  static const List<String> _balanceKeys = [
    'balance', 'available', 'avail', 'limit', 'رصيد', 'الرصيد', 'المتاح',
    'رصيدك',
  ];

  static SmsParseResult? parse(String input, {DateTime? now}) {
    if (input.trim().isEmpty) return null;
    final raw = _unifyLetters(Analytics.normalizeDigits(input))
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final lower = raw.toLowerCase();

    final amounts = _currencyAmounts(raw);
    var spend = amounts.where((a) => !a.isBalance).toList();
    final balance = amounts.where((a) => a.isBalance).toList();

    double? amount = spend.isNotEmpty ? spend.first.value : null;
    amount ??= _amountAfterMarker(raw);
    if (amount == null || amount <= 0 || !Money.isValid(amount)) return null;

    final incomeIdx = _firstIndex(lower, _incomeKeys);
    final expenseIdx = _firstIndex(lower, _expenseKeys);
    if (incomeIdx < 0 && expenseIdx < 0) return null;
    var type = (incomeIdx >= 0 && (expenseIdx < 0 || incomeIdx < expenseIdx))
        ? TxType.income
        : TxType.expense;
    if (type == TxType.expense && _firstIndex(lower, _withdrawalKeys) >= 0) {
      type = TxType.transfer;
    }

    final merchant = type == TxType.transfer ? null : _merchant(raw, type);
    final categoryId = type == TxType.transfer
        ? null
        : _guessCategory('${merchant ?? ''} $raw', type);

    return SmsParseResult(
      amount: amount,
      type: type,
      merchant: merchant,
      categoryId: categoryId,
      date: _date(raw, now ?? DateTime.now()),
      walletHint: _walletHint(lower),
      balanceAfter: balance.isEmpty ? null : balance.first.value,
    );
  }

  static String _unifyLetters(String s) => s
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp('[ً-ٟـ]'), '');

  static int _firstIndex(String text, List<String> keys) {
    var best = -1;
    for (final k in keys) {
      final i = TextUtils.indexOfWord(text, k);
      if (i >= 0 && (best < 0 || i < best)) best = i;
    }
    return best;
  }

  static List<({double value, bool isBalance})> _currencyAmounts(String raw) {
    final before = RegExp('$_currency\\s*$_num', caseSensitive: false);
    final after = RegExp(
        '(?<![\\d*x])$_num\\s*$_currency(?![\\p{L}])',
        caseSensitive: false,
        unicode: true);
    final found = <({int index, double value})>[];
    for (final m in before.allMatches(raw)) {
      final v = TextUtils.parseNumber(m.group(1)!);
      if (v != null) found.add((index: m.start, value: v));
    }
    for (final m in after.allMatches(raw)) {
      final v = TextUtils.parseNumber(m.group(1)!);
      if (v != null && !found.any((f) => (f.index - m.start).abs() < 12)) {
        found.add((index: m.start, value: v));
      }
    }
    found.sort((a, b) => a.index.compareTo(b.index));
    final lower = raw.toLowerCase();
    return [
      for (final f in found)
        (value: f.value, isBalance: _isBalanceContext(lower, f.index)),
    ];
  }

  static bool _isBalanceContext(String lower, int index) {
    final start = (index - 28).clamp(0, lower.length);
    final window = lower.substring(start, index);
    return _balanceKeys.any(window.contains);
  }

  /// Fallback when no currency is written: "مبلغ 250" / "amount 250".
  static double? _amountAfterMarker(String raw) {
    final m = RegExp(
      '(?:مبلغ|بمبلغ|amount|of|with|for)\\s*:?\\s*$_num(?!\\d)',
      caseSensitive: false,
    ).firstMatch(raw);
    return m == null ? null : TextUtils.parseNumber(m.group(1)!);
  }

  static const List<String> _stopWords = [
    ' on ', ' using', ' via', ' with ', ' ref', ' date', ' card', ' at ',
    ' بتاريخ', ' يوم', ' في ', ' بطاق', ' كارت', ' الرصيد', ' رصيد', ' بنجاح',
    ' عن طريق', ' من خلال', ' برقم مرجعي', ' رقم العمليه', ' رقم العملية',
    '. ', ', ', '،', ' - ', ' avail', ' balance', ' thank', ' شكرا',
  ];

  static String? _merchant(String raw, TxType type) {
    final markers = type == TxType.income
        ? const [' from ', ' من رقم ', ' من ', ' by ']
        : const [
            ' at ', ' لدي ', ' لدى ', ' عند ', ' to ', ' لرقم ', ' الي رقم ',
            ' الى ', ' الي ', ' إلى ', ' من ', ' for ',
          ];
    final lower = ' ${raw.toLowerCase()} ';
    final padded = ' $raw ';
    for (final marker in markers) {
      var from = 0;
      while (true) {
        final idx = lower.indexOf(marker, from);
        if (idx < 0) break;
        from = idx + marker.length;
        var rest = padded.substring(idx + marker.length);
        var end = rest.length;
        for (final stop in _stopWords) {
          final s = rest.toLowerCase().indexOf(stop);
          if (s >= 0 && s < end) end = s;
        }
        rest = rest.substring(0, end).trim();
        rest = rest.replaceAll(RegExp(r'[.,:;]+$'), '').trim();
        if (rest.isEmpty || rest.length > 40) continue;
        final l = rest.toLowerCase();
        const skip = [
          'your', 'حسابك', 'حساب', 'بطاقتك', 'بطاقه', 'بطاقة', 'محفظتك',
          'account', 'card', 'egp', 'جنيه', 'مبلغ',
        ];
        if (skip.any(l.startsWith)) continue;
        if (RegExp(r'^[\d,.\s]+$').hasMatch(rest) && rest.length < 9) {
          continue;
        }
        return rest;
      }
    }
    return null;
  }

  static String? _guessCategory(String text, TxType type) {
    final normalized = TextUtils.normalize(text);
    for (final entry in SmartParser.categoryKeywords.entries) {
      final isIncomeCat = SmartParser.incomeCategoryIds.contains(entry.key);
      if (isIncomeCat != (type == TxType.income)) continue;
      for (final kw in entry.value) {
        if (TextUtils.containsWord(normalized, kw)) return entry.key;
      }
    }
    return null;
  }

  static DateTime? _date(String raw, DateTime now) {
    final m = RegExp(r'(?<!\d)(\d{1,2})[/\-.](\d{1,2})(?:[/\-.](\d{2,4}))?(?!\d)')
        .firstMatch(raw);
    if (m == null) return null;
    final day = int.parse(m.group(1)!);
    final month = int.parse(m.group(2)!);
    var year = now.year;
    if (m.group(3) != null) {
      year = int.parse(m.group(3)!);
      if (year < 100) year += 2000;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final date = DateTime(year, month, day);
    // Ignore implausible dates (e.g. version numbers).
    if (date.isAfter(now.add(const Duration(days: 1))) ||
        date.isBefore(now.subtract(const Duration(days: 400)))) {
      return null;
    }
    return date;
  }

  static WalletType? _walletHint(String lower) {
    const mobile = [
      'vodafone cash', 'فودافون كاش', 'etisalat cash', 'اتصالات كاش',
      'orange cash', 'اورانج كاش', 'we pay', 'instapay', 'انستاباي',
      'محفظتك', 'المحفظه', 'المحفظة', 'wallet',
    ];
    if (mobile.any(lower.contains)) return WalletType.mobileWallet;
    if (['card', 'بطاقه', 'بطاقة', 'كارت'].any(lower.contains)) {
      return WalletType.card;
    }
    if (['account', 'حساب', 'a/c'].any(lower.contains)) return WalletType.bank;
    return null;
  }
}
