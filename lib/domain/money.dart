/// Limits for amounts the user can enter.
///
/// Doubles lose cents above ~10^13 and turn into Infinity when multiplied
/// far enough, which then crashes formatting and charts. A personal finance
/// app never needs more than this, so every entry point rejects larger
/// values.
abstract final class Money {
  /// 999,999,999: the largest amount for one transaction, budget, goal...
  /// A whole number, so it displays exactly (large amounts are shown
  /// without decimals, and .99 would round up to 1,000,000,000).
  static const double max = 999999999;

  /// Digits allowed before the decimal point when typing an amount.
  static const int maxIntegerDigits = 9;

  /// Whether [value] is a usable amount (finite and within ±[max]).
  static bool isValid(double value) => value.isFinite && value.abs() <= max;
}
