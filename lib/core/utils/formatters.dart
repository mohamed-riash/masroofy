import 'package:intl/intl.dart';
import 'package:masroofy/core/l10n/strings.dart';
import 'package:masroofy/core/utils/dates.dart';
import 'package:masroofy/domain/analytics.dart';

class CurrencyInfo {
  const CurrencyInfo(this.code, this.symbolAr, this.symbolEn);

  final String code;
  final String symbolAr;
  final String symbolEn;

  static const List<CurrencyInfo> supported = [
    CurrencyInfo('EGP', 'ج.م', 'EGP'),
    CurrencyInfo('SAR', 'ر.س', 'SAR'),
    CurrencyInfo('AED', 'د.إ', 'AED'),
    CurrencyInfo('KWD', 'د.ك', 'KWD'),
    CurrencyInfo('QAR', 'ر.ق', 'QAR'),
    CurrencyInfo('USD', r'$', r'$'),
    CurrencyInfo('EUR', '€', '€'),
    CurrencyInfo('GBP', '£', '£'),
  ];

  static CurrencyInfo byCode(String code) => supported.firstWhere(
        (c) => c.code == code,
        orElse: () => supported.first,
      );
}

/// Formats money and dates for the active language and currency.
/// Digits are always Western (0-9) for a consistent look.
class Formatter {
  Formatter({
    required this.s,
    required this.currency,
    this.hideAmounts = false,
  })  : _locale = s.isArabic ? 'ar' : 'en',
        _number = NumberFormat('#,##0.##', 'en'),
        _whole = NumberFormat('#,##0', 'en');

  final S s;
  final CurrencyInfo currency;
  final bool hideAmounts;
  final String _locale;
  final NumberFormat _number;
  final NumberFormat _whole;

  static const String hidden = '••••';

  String get symbol => s.isArabic ? currency.symbolAr : currency.symbolEn;

  String number(double v, {bool whole = false}) =>
      v.isFinite ? (whole ? _whole : _number).format(v) : '—';

  /// "1,250.5 ج.م" / "EGP 1,250.5". [signed] adds +/−.
  String money(
    double value, {
    bool signed = false,
    bool whole = false,
    bool ignoreHidden = false,
  }) {
    if (hideAmounts && !ignoreHidden) return hidden;
    if (!value.isFinite) return '—';
    final abs = value.abs();
    final n = (whole || abs >= 100000) ? _whole.format(abs) : _number.format(abs);
    final sign = !signed
        ? (value < 0 ? '−' : '')
        : (value > 0 ? '+' : (value < 0 ? '−' : ''));
    if (s.isArabic) return '$sign$n $symbol';
    final sep = currency.symbolEn.length > 1 ? ' ' : '';
    return '$sign${currency.symbolEn}$sep$n';
  }

  /// Short form for charts: 1.2K / 3.4M.
  String compact(double value) {
    if (hideAmounts) return hidden;
    if (!value.isFinite) return '—';
    final f = NumberFormat.compact(locale: 'en');
    return f.format(value);
  }

  String percent(double ratio) =>
      ratio.isFinite ? '${(ratio * 100).round()}%' : '—';

  String _fmt(String pattern, DateTime d) =>
      Analytics.normalizeDigits(DateFormat(pattern, _locale).format(d));

  String dayLabel(DateTime d, {DateTime? now}) {
    final today = Dates.dateOnly(now ?? DateTime.now());
    final diff = Dates.daysBetween(d, today);
    if (diff == 0) return s.today;
    if (diff == 1) return s.yesterday;
    if (d.year == today.year) {
      return _fmt(s.isArabic ? 'EEEE، d MMMM' : 'EEEE, d MMMM', d);
    }
    return _fmt('d MMMM y', d);
  }

  String shortDate(DateTime d) =>
      d.year == DateTime.now().year ? _fmt('d MMM', d) : _fmt('d MMM y', d);
  String fullDate(DateTime d) => _fmt('d MMMM y', d);
  String monthYear(DateTime d) => _fmt('MMMM y', d);
  String monthShort(DateTime d) => _fmt('MMM', d);
  String time(DateTime d) => _fmt('h:mm a', d);
  String weekdayShort(DateTime d) => _fmt('E', d);

  /// "Today" / "Tomorrow" / "in 3 days" / "3 days ago".
  String relativeDay(DateTime d, {DateTime? now}) {
    final diff = Dates.daysBetween(now ?? DateTime.now(), d);
    if (diff == 0) return s.today;
    if (diff == 1) return s.tomorrow;
    if (diff == -1) return s.yesterday;
    return diff > 0 ? s.inDays(diff) : s.daysAgo(-diff);
  }
}
