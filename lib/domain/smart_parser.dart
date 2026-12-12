import 'package:equatable/equatable.dart';
import 'package:masroofy/core/utils/dates.dart';
import 'package:masroofy/data/models/enums.dart';
import 'package:masroofy/domain/analytics.dart';
import 'package:masroofy/domain/money.dart';
import 'package:masroofy/domain/text_utils.dart';

class SmartEntry extends Equatable {
  const SmartEntry({
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.date,
    required this.note,
  });

  final double? amount;
  final TxType type;
  final String? categoryId;
  final DateTime date;
  final String note;

  bool get isComplete => amount != null && amount! > 0;

  @override
  List<Object?> get props => [amount, type, categoryId, date, note];
}

/// Turns free text (typed or spoken), in Egyptian Arabic or English, into a
/// transaction draft. Examples:
///   "صرفت 150 جنيه أكل في كشري التحرير"
///   "قبضت المرتب ١٢ ألف"
///   "uber 85 yesterday"
abstract final class SmartParser {
  // All keywords are written in TextUtils.normalize() form.
  static const List<String> _incomeWords = [
    'قبضت', 'قبض', 'استلمت', 'جالي', 'جاتلي', 'دخلي', 'كسبت', 'بعت',
    'حولولي', 'اتحولي', 'received', 'earned', 'income', 'got paid', 'sold',
    'salary', 'مرتب', 'راتب',
  ];

  static const List<String> _expenseWords = [
    'صرفت', 'دفعت', 'اشتريت', 'جبت', 'حاسبت', 'دفع', 'شريت', 'spent', 'paid',
    'bought', 'pay', 'spend',
  ];

  /// Category id → keywords. Income categories are listed last.
  static const Map<String, List<String>> categoryKeywords = {
    'subscriptions': ['اشتراك', 'نتفليكس', 'شاهد', 'سبوتيفاي', 'يوتيوب بريميوم', 'netflix', 'spotify', 'shahid', 'subscription', 'icloud', 'chatgpt'],
    'food': ['اكل', 'غدا', 'غداء', 'عشا', 'عشاء', 'فطار', 'فطور', 'مطعم', 'كشري', 'فول', 'طعميه', 'شاورما', 'بيتزا', 'برجر', 'كافيه', 'قهوه', 'شاي', 'سندوتش', 'سندوتشات', 'حلويات', 'حلو', 'طلبات', 'مكدونالدز', 'كنتاكي', 'food', 'lunch', 'dinner', 'breakfast', 'restaurant', 'coffee', 'pizza', 'burger', 'cafe', 'talabat', 'kfc', 'mcdonalds', 'starbucks'],
    'groceries': ['بقاله', 'سوبرماركت', 'سوبر ماركت', 'خضار', 'خضره', 'فاكهه', 'لحمه', 'فراخ', 'سمك', 'عيش', 'لبن', 'كارفور', 'هايبر', 'سبينيس', 'جمعيه استهلاكيه', 'carrefour', 'grocery', 'groceries', 'supermarket', 'spinneys', 'seoudi', 'kazyon'],
    'transport': ['مواصلات', 'اوبر', 'كريم', 'تاكسي', 'ميكروباص', 'مترو', 'اتوبيس', 'توكتوك', 'توك توك', 'سواق', 'ان درايف', 'uber', 'careem', 'taxi', 'metro', 'bus', 'indrive', 'didi', 'swvl'],
    'car': ['بنزين', 'سولار', 'جراج', 'ركنه', 'ميكانيكي', 'عربيه', 'غسيل العربيه', 'fuel', 'petrol', 'parking', 'mechanic', 'car wash'],
    'bills': ['كهربا', 'كهرباء', 'فاتوره', 'غاز', 'عداد', 'فاتوره المياه', 'electricity', 'bill', 'bills', 'utilities'],
    'phone': ['رصيد', 'كارت شحن', 'شحن', 'باقه', 'انترنت', 'نت', 'راوتر', 'internet', 'recharge', 'data plan'],
    'housing': ['ايجار', 'سكن', 'شقه', 'rent', 'apartment'],
    'shopping': ['هدوم', 'لبس', 'جزمه', 'كوتشي', 'تيشيرت', 'بنطلون', 'شنطه', 'امازون', 'نون', 'shopping', 'clothes', 'shoes', 'amazon', 'noon', 'shein', 'zara'],
    'health': ['دكتور', 'دكتوره', 'صيدليه', 'دوا', 'دواء', 'علاج', 'تحاليل', 'اشعه', 'كشف', 'مستشفي', 'doctor', 'pharmacy', 'medicine', 'hospital', 'clinic'],
    'education': ['دروس', 'درس', 'مدرسه', 'جامعه', 'كورس', 'كتب', 'كتاب', 'مصاريف المدرسه', 'سنتر', 'course', 'school', 'tuition', 'books', 'university', 'udemy'],
    'entertainment': ['سينما', 'خروجه', 'فسحه', 'نادي', 'ماتش', 'بلايستيشن', 'سهره', 'cinema', 'movie', 'games', 'playstation', 'outing', 'club'],
    'personal': ['حلاق', 'كوافير', 'صالون', 'barber', 'salon', 'haircut'],
    'family': ['اولاد', 'عيال', 'حضانه', 'البيت', 'kids', 'nursery'],
    'gifts': ['هديه', 'هدايا', 'صدقه', 'زكاه', 'تبرع', 'gift', 'charity', 'donation'],
    'travel': ['سفر', 'فندق', 'طياره', 'تذكره', 'تذاكر', 'travel', 'hotel', 'flight', 'trip'],
    // Income
    'salary': ['مرتب', 'راتب', 'salary', 'payroll'],
    'freelance': ['فريلانس', 'شغل حر', 'مشروع', 'freelance', 'upwork', 'client'],
    'bonus': ['مكافاه', 'بونص', 'عيديه', 'حافز', 'bonus'],
    'investment': ['فوايد', 'فوائد', 'ارباح', 'شهاده', 'عائد', 'dividend', 'interest', 'profit'],
    'refund': ['مرتجع', 'استرجاع', 'استرداد', 'refund', 'cashback'],
  };

  static const Set<String> incomeCategoryIds = {
    'salary',
    'freelance',
    'bonus',
    'investment',
    'refund',
    'business',
    'other_income',
  };

  static const Map<String, double> _wordNumbers = {
    'ميه': 100, 'مية': 100, 'مائه': 100, 'ميتين': 200, 'تلتميه': 300,
    'ربعميه': 400, 'خمسميه': 500, 'ستميه': 600, 'سبعميه': 700,
    'تمنميه': 800, 'تسعميه': 900, 'الف': 1000, 'الفين': 2000,
    'hundred': 100, 'thousand': 1000,
  };

  static const List<String> _thousandWords = ['الف', 'الاف', 'k', 'thousand'];
  static const List<String> _millionWords = ['مليون', 'million', 'm'];

  static const List<String> _fillers = [
    'جنيه', 'جنيهات', 'جنية', 'ج', 'ج.م', 'egp', 'le', 'l.e', 'pounds',
    'pound', 'على', 'علي', 'في', 'فى', 'ب', 'حق', 'عشان', 'من', 'on',
    'for', 'at', 'in', 'the', 'a', 'of',
  ];

  static SmartEntry parse(String input, {DateTime? now}) {
    final today = Dates.dateOnly(now ?? DateTime.now());
    final text = TextUtils.normalize(input);

    // Type: whichever keyword list appears first wins; default expense.
    final incomeIdx = _firstIndex(text, _incomeWords);
    final expenseIdx = _firstIndex(text, _expenseWords);
    var type = TxType.expense;
    if (incomeIdx >= 0 && (expenseIdx < 0 || incomeIdx < expenseIdx)) {
      type = TxType.income;
    }

    // Amount.
    double? amount;
    final match = TextUtils.number.firstMatch(text);
    if (match != null) {
      amount = TextUtils.parseNumber(match.group(0)!);
      final multiplier = _multiplierAt(text.substring(match.end).trimLeft());
      if (amount != null && multiplier != null) amount *= multiplier;
      if (amount != null && !Money.isValid(amount)) amount = null;
    } else {
      for (final e in _wordNumbers.entries) {
        if (TextUtils.containsWord(text, e.key)) {
          amount = e.value;
          break;
        }
      }
    }

    // Category.
    String? categoryId;
    var bestIndex = 1 << 30;
    for (final entry in categoryKeywords.entries) {
      final isIncomeCat = incomeCategoryIds.contains(entry.key);
      if (isIncomeCat != (type == TxType.income)) continue;
      for (final kw in entry.value) {
        final idx = TextUtils.indexOfWord(text, kw);
        if (idx >= 0 && idx < bestIndex) {
          bestIndex = idx;
          categoryId = entry.key;
        }
      }
    }

    // Date.
    var date = today;
    if (TextUtils.containsWord(text, 'اول امبارح') ||
        TextUtils.containsWord(text, 'day before yesterday')) {
      date = today.subtract(const Duration(days: 2));
    } else if (TextUtils.containsWord(text, 'امبارح') ||
        TextUtils.containsWord(text, 'امس') ||
        TextUtils.containsWord(text, 'yesterday')) {
      date = today.subtract(const Duration(days: 1));
    }

    return SmartEntry(
      amount: amount,
      type: type,
      categoryId: categoryId,
      date: date,
      note: _cleanNote(input),
    );
  }

  static int _firstIndex(String text, List<String> words) {
    var best = -1;
    for (final w in words) {
      final i = TextUtils.indexOfWord(text, w);
      if (i >= 0 && (best < 0 || i < best)) best = i;
    }
    return best;
  }

  /// Multiplier word right after a number ("12 الف", "5k").
  static double? _multiplierAt(String after) {
    for (final w in _thousandWords) {
      if (_startsWithWord(after, w)) return 1000;
    }
    for (final w in _millionWords) {
      if (_startsWithWord(after, w)) return 1000000;
    }
    return null;
  }

  static bool _startsWithWord(String s, String word) {
    if (!s.startsWith(word)) return false;
    if (s.length == word.length) return true;
    return RegExp(r'[\s.,!?]').hasMatch(s[word.length]);
  }

  static const List<String> _dateWords = [
    'اول', 'امبارح', 'امس', 'النهارده', 'انهارده', 'yesterday', 'today',
    'day', 'before',
  ];

  /// Note = the user's own words minus amount, verbs, dates and fillers.
  static String _cleanNote(String input) {
    final tokens = Analytics.normalizeDigits(input)
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final drop = <String>{
      ..._dateWords,
      ..._expenseWords,
      ..._incomeWords.where((w) => !categoryKeywords['salary']!.contains(w)),
      ..._thousandWords,
      ..._millionWords,
      ..._wordNumbers.keys,
      'got',
    };
    final kept = <String>[];
    for (final token in tokens) {
      final norm = TextUtils.normalize(token)
          .replaceAll(RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true), '');
      if (norm.isEmpty) continue;
      // Pure amounts, optionally glued to a currency: "150", "150ج", "1,200.50".
      if (RegExp(r'^\d[\d,]*(\.\d+)?(ج|جنيه|egp|le|k)?$').hasMatch(norm)) {
        continue;
      }
      if (drop.contains(norm)) continue;
      kept.add(token);
    }
    while (kept.isNotEmpty && _isFiller(kept.first)) {
      kept.removeAt(0);
    }
    while (kept.isNotEmpty && _isFiller(kept.last)) {
      kept.removeLast();
    }
    return kept.join(' ').replaceAll(RegExp(r'^[\s,.\-:،]+|[\s,.\-:،]+$'), '');
  }

  static bool _isFiller(String token) =>
      _fillers.contains(TextUtils.normalize(token));
}
