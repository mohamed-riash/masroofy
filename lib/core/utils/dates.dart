/// Calendar helpers. All functions work on local, date-only values.
abstract final class Dates {
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month);

  /// First instant of the following month (exclusive end of [d]'s month).
  static DateTime endOfMonth(DateTime d) => DateTime(d.year, d.month + 1);

  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  /// Same calendar month shifted by [months], day clamped to month length.
  static DateTime addMonths(DateTime d, int months, {int? anchorDay}) {
    final totalMonths = d.year * 12 + (d.month - 1) + months;
    final year = totalMonths ~/ 12;
    final month = totalMonths % 12 + 1;
    final day = (anchorDay ?? d.day).clamp(1, daysInMonth(year, month));
    return DateTime(year, month, day, d.hour, d.minute);
  }

  /// Whole months between the month of [from] and the month of [to].
  static int monthsBetween(DateTime from, DateTime to) =>
      (to.year - from.year) * 12 + (to.month - from.month);

  /// Whole days from [from] to [to], ignoring time of day.
  static int daysBetween(DateTime from, DateTime to) =>
      dateOnly(to).difference(dateOnly(from)).inHours ~/ 24;
}
