import 'package:masroofy/domain/analytics.dart';

/// Text helpers shared by the smart-entry and SMS parsers.
abstract final class TextUtils {
  static final RegExp _diacritics = RegExp('[ً-ٰٟـ]');

  /// Lower-cases, converts digits to ASCII and unifies Arabic letter forms
  /// so keyword matching is forgiving (أ/إ/آ → ا, ى → ي, ة → ه).
  static String normalize(String input) {
    var s = Analytics.normalizeDigits(input).toLowerCase();
    s = s.replaceAll(_diacritics, '');
    s = s
        .replaceAll(RegExp('[أإآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Number with optional thousands separators and decimals.
  static final RegExp number =
      RegExp(r'(?<![\d.])(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d+))?(?![\d])');

  /// Null for unparsable input and for digit strings so long they do not
  /// fit a double (e.g. 400 nines).
  static double? parseNumber(String raw) {
    final v = double.tryParse(raw.replaceAll(',', ''));
    return v == null || !v.isFinite ? null : v;
  }

  /// Whether [text] contains [keyword] as a whole word / phrase.
  /// Arabic words may carry the prefixes و / ب / ل / ف / ال.
  static bool containsWord(String text, String keyword) =>
      indexOfWord(text, keyword) >= 0;

  static int indexOfWord(String text, String keyword) {
    final escaped = RegExp.escape(keyword);
    final isArabic = RegExp('[؀-ۿ]').hasMatch(keyword);
    final prefix = isArabic ? '(?:و|ب|ل|ف|ال|بال|وال|لل)?' : '';
    final pattern = RegExp(
      '(?:^|[^\\p{L}\\p{N}])$prefix$escaped(?=\$|[^\\p{L}\\p{N}])',
      unicode: true,
    );
    final m = pattern.firstMatch(text);
    return m?.start ?? -1;
  }
}
