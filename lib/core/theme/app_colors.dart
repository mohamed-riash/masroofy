import 'package:personal_expense_tracker/core/ui.dart';

/// Brand palette for Masroofy.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF0F766E); // deep teal
  static const Color primaryDark = Color(0xFF0B4F4A);
  static const Color primaryBright = Color(0xFF2DD4BF);
  static const Color gold = Color(0xFFF2B33D);
  static const Color goldDark = Color(0xFFB7791F);

  // Semantic
  static const Color income = Color(0xFF16A34A);
  static const Color incomeDark = Color(0xFF4ADE80);
  static const Color expense = Color(0xFFE11D48);
  static const Color expenseDark = Color(0xFFFB7185);
  static const Color warning = Color(0xFFF59E0B);
  static const Color transfer = Color(0xFF6366F1);

  // Surfaces
  static const Color lightBackground = Color(0xFFF4F7F6);
  static const Color lightSurface = Colors.white;
  static const Color darkBackground = Color(0xFF0B1211);
  static const Color darkSurface = Color(0xFF141E1C);
  static const Color darkSurfaceHigh = Color(0xFF1C2926);

  /// Gradient used by the hero balance card and the app icon.
  static const List<Color> heroGradient = [
    Color(0xFF0B4F4A),
    Color(0xFF0F766E),
    Color(0xFF14B8A6),
  ];

  /// Palette users pick from for categories, wallets and goals.
  static const List<Color> picker = [
    Color(0xFF0F766E),
    Color(0xFF14B8A6),
    Color(0xFF0EA5E9),
    Color(0xFF3B82F6),
    Color(0xFF6366F1),
    Color(0xFF8B5CF6),
    Color(0xFFD946EF),
    Color(0xFFEC4899),
    Color(0xFFE11D48),
    Color(0xFFF97316),
    Color(0xFFF2B33D),
    Color(0xFF84CC16),
    Color(0xFF16A34A),
    Color(0xFF64748B),
    Color(0xFF78350F),
    Color(0xFF0F172A),
  ];
}

extension AppColorScheme on ColorScheme {
  bool get isDark => brightness == Brightness.dark;
  Color get income => isDark ? AppColors.incomeDark : AppColors.income;
  Color get expense => isDark ? AppColors.expenseDark : AppColors.expense;
  Color get gold => AppColors.gold;
  Color get transfer => AppColors.transfer;
  Color get warning => AppColors.warning;
}
