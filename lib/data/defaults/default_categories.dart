import 'package:personal_expense_tracker/data/models/category.dart';
import 'package:personal_expense_tracker/data/models/enums.dart';

/// Built-in categories. Their ids are stable: transactions reference them.
abstract final class DefaultCategories {
  static const String otherExpense = 'other_expense';
  static const String otherIncome = 'other_income';

  static const List<TxCategory> all = [
    // Expenses
    TxCategory(id: 'food', nameAr: 'أكل ومطاعم', nameEn: 'Food & Dining', iconKey: 'food', colorValue: 0xFFF97316, type: TxType.expense, isDefault: true),
    TxCategory(id: 'groceries', nameAr: 'بقالة وسوبرماركت', nameEn: 'Groceries', iconKey: 'groceries', colorValue: 0xFF84CC16, type: TxType.expense, isDefault: true),
    TxCategory(id: 'transport', nameAr: 'مواصلات', nameEn: 'Transport', iconKey: 'transport', colorValue: 0xFF0EA5E9, type: TxType.expense, isDefault: true),
    TxCategory(id: 'car', nameAr: 'عربية وبنزين', nameEn: 'Car & Fuel', iconKey: 'fuel', colorValue: 0xFF3B82F6, type: TxType.expense, isDefault: true),
    TxCategory(id: 'bills', nameAr: 'فواتير', nameEn: 'Bills & Utilities', iconKey: 'bills', colorValue: 0xFFF2B33D, type: TxType.expense, isDefault: true),
    TxCategory(id: 'phone', nameAr: 'موبايل وإنترنت', nameEn: 'Phone & Internet', iconKey: 'internet', colorValue: 0xFF6366F1, type: TxType.expense, isDefault: true),
    TxCategory(id: 'housing', nameAr: 'سكن وإيجار', nameEn: 'Housing & Rent', iconKey: 'home', colorValue: 0xFF78350F, type: TxType.expense, isDefault: true),
    TxCategory(id: 'shopping', nameAr: 'تسوق ولبس', nameEn: 'Shopping', iconKey: 'shopping', colorValue: 0xFFEC4899, type: TxType.expense, isDefault: true),
    TxCategory(id: 'health', nameAr: 'صحة وعلاج', nameEn: 'Health', iconKey: 'health', colorValue: 0xFFE11D48, type: TxType.expense, isDefault: true),
    TxCategory(id: 'education', nameAr: 'تعليم ودروس', nameEn: 'Education', iconKey: 'education', colorValue: 0xFF8B5CF6, type: TxType.expense, isDefault: true),
    TxCategory(id: 'entertainment', nameAr: 'خروجات وترفيه', nameEn: 'Entertainment', iconKey: 'entertainment', colorValue: 0xFFD946EF, type: TxType.expense, isDefault: true),
    TxCategory(id: 'subscriptions', nameAr: 'اشتراكات', nameEn: 'Subscriptions', iconKey: 'subscriptions', colorValue: 0xFF14B8A6, type: TxType.expense, isDefault: true),
    TxCategory(id: 'family', nameAr: 'بيت وعيلة', nameEn: 'Family & Kids', iconKey: 'family', colorValue: 0xFF0F766E, type: TxType.expense, isDefault: true),
    TxCategory(id: 'personal', nameAr: 'عناية شخصية', nameEn: 'Personal Care', iconKey: 'beauty', colorValue: 0xFFF472B6, type: TxType.expense, isDefault: true),
    TxCategory(id: 'gifts', nameAr: 'هدايا وصدقات', nameEn: 'Gifts & Charity', iconKey: 'charity', colorValue: 0xFF16A34A, type: TxType.expense, isDefault: true),
    TxCategory(id: 'travel', nameAr: 'سفر', nameEn: 'Travel', iconKey: 'flight', colorValue: 0xFF0284C7, type: TxType.expense, isDefault: true),
    TxCategory(id: otherExpense, nameAr: 'مصاريف أخرى', nameEn: 'Other', iconKey: 'other', colorValue: 0xFF64748B, type: TxType.expense, isDefault: true),
    // Income
    TxCategory(id: 'salary', nameAr: 'مرتب', nameEn: 'Salary', iconKey: 'salary', colorValue: 0xFF16A34A, type: TxType.income, isDefault: true),
    TxCategory(id: 'freelance', nameAr: 'شغل حر', nameEn: 'Freelance', iconKey: 'freelance', colorValue: 0xFF0EA5E9, type: TxType.income, isDefault: true),
    TxCategory(id: 'business', nameAr: 'بيزنس', nameEn: 'Business', iconKey: 'business', colorValue: 0xFF6366F1, type: TxType.income, isDefault: true),
    TxCategory(id: 'investment', nameAr: 'استثمار وفوايد', nameEn: 'Investments', iconKey: 'investment', colorValue: 0xFFF2B33D, type: TxType.income, isDefault: true),
    TxCategory(id: 'bonus', nameAr: 'مكافأة وعيدية', nameEn: 'Bonus & Gifts', iconKey: 'bonus', colorValue: 0xFFEC4899, type: TxType.income, isDefault: true),
    TxCategory(id: 'refund', nameAr: 'مرتجعات', nameEn: 'Refunds', iconKey: 'refund', colorValue: 0xFF14B8A6, type: TxType.income, isDefault: true),
    TxCategory(id: otherIncome, nameAr: 'دخل آخر', nameEn: 'Other Income', iconKey: 'savings', colorValue: 0xFF64748B, type: TxType.income, isDefault: true),
  ];

  static final Map<String, TxCategory> byId = {for (final c in all) c.id: c};

  /// Old app versions stored a free-text category name. Map the common ones.
  static const Map<String, String> _legacyAliases = {
    'food': 'food', 'أكل': 'food', 'اكل': 'food', 'مطاعم': 'food', 'restaurant': 'food',
    'groceries': 'groceries', 'grocery': 'groceries', 'بقالة': 'groceries', 'سوبرماركت': 'groceries',
    'transport': 'transport', 'transportation': 'transport', 'مواصلات': 'transport',
    'fuel': 'car', 'car': 'car', 'بنزين': 'car', 'عربية': 'car',
    'bills': 'bills', 'bill': 'bills', 'utilities': 'bills', 'فواتير': 'bills', 'كهرباء': 'bills',
    'internet': 'phone', 'phone': 'phone', 'mobile': 'phone', 'نت': 'phone', 'موبايل': 'phone',
    'rent': 'housing', 'housing': 'housing', 'ايجار': 'housing', 'إيجار': 'housing', 'سكن': 'housing',
    'shopping': 'shopping', 'clothes': 'shopping', 'تسوق': 'shopping', 'لبس': 'shopping', 'هدوم': 'shopping',
    'health': 'health', 'medical': 'health', 'medicine': 'health', 'صحة': 'health', 'دكتور': 'health', 'علاج': 'health',
    'education': 'education', 'school': 'education', 'تعليم': 'education', 'دروس': 'education',
    'entertainment': 'entertainment', 'fun': 'entertainment', 'خروج': 'entertainment', 'خروجات': 'entertainment', 'ترفيه': 'entertainment',
    'subscription': 'subscriptions', 'subscriptions': 'subscriptions', 'اشتراك': 'subscriptions', 'اشتراكات': 'subscriptions',
    'family': 'family', 'kids': 'family', 'عيلة': 'family', 'بيت': 'family',
    'gift': 'gifts', 'gifts': 'gifts', 'charity': 'gifts', 'هدية': 'gifts', 'هدايا': 'gifts', 'صدقة': 'gifts',
    'travel': 'travel', 'سفر': 'travel',
    'salary': 'salary', 'مرتب': 'salary', 'راتب': 'salary',
    'freelance': 'freelance', 'شغل حر': 'freelance',
    'business': 'business', 'بيزنس': 'business',
    'investment': 'investment', 'investments': 'investment', 'استثمار': 'investment',
    'bonus': 'bonus', 'مكافأة': 'bonus', 'مكافاة': 'bonus', 'عيدية': 'bonus',
    'refund': 'refund', 'مرتجع': 'refund',
    'general': otherExpense, 'other': otherExpense, 'others': otherExpense, 'أخرى': otherExpense, 'اخرى': otherExpense,
  };

  /// Resolves a legacy free-text category to a built-in id, or null.
  static String? matchLegacy(String raw) {
    final key = raw.trim().toLowerCase();
    if (key.isEmpty) return null;
    if (byId.containsKey(key)) return key;
    final alias = _legacyAliases[key];
    if (alias != null) return alias;
    for (final c in all) {
      if (c.nameEn.toLowerCase() == key || c.nameAr == key) return c.id;
    }
    return null;
  }

  static String fallbackFor(TxType type) =>
      type == TxType.income ? otherIncome : otherExpense;
}
