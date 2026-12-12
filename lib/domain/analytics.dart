import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/data/models/models.dart';

class PeriodSummary extends Equatable {
  const PeriodSummary({
    this.income = 0,
    this.expense = 0,
    this.count = 0,
  });

  final double income;
  final double expense;
  final int count;

  double get net => income - expense;

  /// Share of income kept, or null when there was no income.
  double? get savingsRate => income <= 0 ? null : net / income;

  @override
  List<Object?> get props => [income, expense, count];
}

class CategoryShare extends Equatable {
  const CategoryShare(this.categoryId, this.amount, this.share, this.count);

  final String categoryId;
  final double amount;

  /// 0..1 of the period total.
  final double share;
  final int count;

  @override
  List<Object?> get props => [categoryId, amount, share, count];
}

class MonthPoint extends Equatable {
  const MonthPoint(this.month, this.income, this.expense);

  final DateTime month;
  final double income;
  final double expense;

  @override
  List<Object?> get props => [month, income, expense];
}

class BudgetProgress extends Equatable {
  const BudgetProgress({
    required this.budget,
    required this.spent,
    required this.daysLeft,
  });

  final Budget budget;
  final double spent;

  /// Days left in the budget window, including today.
  final int daysLeft;

  double get ratio => budget.amount <= 0 ? 0 : spent / budget.amount;
  double get remaining => budget.amount - spent;
  bool get isOver => spent > budget.amount;
  bool get isNearLimit => !isOver && ratio >= 0.8;

  /// What can still be spent per day without breaking the budget.
  double get dailyAllowance =>
      daysLeft <= 0 ? 0 : math.max(0, remaining) / daysLeft;

  @override
  List<Object?> get props => [budget, spent, daysLeft];
}

/// Search and filter options for the transactions list.
class TxnFilter extends Equatable {
  const TxnFilter({
    this.query = '',
    this.type,
    this.categoryIds = const {},
    this.walletIds = const {},
    this.from,
    this.to,
  });

  final String query;
  final TxType? type;
  final Set<String> categoryIds;
  final Set<String> walletIds;
  final DateTime? from;

  /// Inclusive last day.
  final DateTime? to;

  bool get isEmpty =>
      query.trim().isEmpty &&
      type == null &&
      categoryIds.isEmpty &&
      walletIds.isEmpty &&
      from == null &&
      to == null;

  int get activeCount =>
      (type == null ? 0 : 1) +
      (categoryIds.isEmpty ? 0 : 1) +
      (walletIds.isEmpty ? 0 : 1) +
      (from == null && to == null ? 0 : 1);

  TxnFilter copyWith({
    String? query,
    TxType? type,
    bool clearType = false,
    Set<String>? categoryIds,
    Set<String>? walletIds,
    DateTime? from,
    DateTime? to,
    bool clearDates = false,
  }) =>
      TxnFilter(
        query: query ?? this.query,
        type: clearType ? null : (type ?? this.type),
        categoryIds: categoryIds ?? this.categoryIds,
        walletIds: walletIds ?? this.walletIds,
        from: clearDates ? null : (from ?? this.from),
        to: clearDates ? null : (to ?? this.to),
      );

  /// [labelOf] returns searchable text for a category id (both languages).
  List<Txn> apply(List<Txn> txns, String Function(String categoryId) labelOf) {
    final q = Analytics.normalizeDigits(query.trim().toLowerCase());
    final fromDay = from == null ? null : Dates.dateOnly(from!);
    final toExclusive =
        to == null ? null : Dates.dateOnly(to!).add(const Duration(days: 1));
    return txns.where((t) {
      if (type != null && t.type != type) return false;
      if (categoryIds.isNotEmpty && !categoryIds.contains(t.categoryId)) {
        return false;
      }
      if (walletIds.isNotEmpty &&
          !walletIds.contains(t.walletId) &&
          !(t.toWalletId != null && walletIds.contains(t.toWalletId))) {
        return false;
      }
      if (fromDay != null && t.date.isBefore(fromDay)) return false;
      if (toExclusive != null && !t.date.isBefore(toExclusive)) return false;
      if (q.isNotEmpty) {
        final haystack = '${t.note} ${labelOf(t.categoryId)} '
                '${t.amount.toStringAsFixed(0)} ${t.amount}'
            .toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  @override
  List<Object?> get props => [query, type, categoryIds, walletIds, from, to];
}

abstract final class Analytics {
  static bool inRange(DateTime d, DateTime from, DateTime toExclusive) =>
      !d.isBefore(from) && d.isBefore(toExclusive);

  static PeriodSummary summarize(
    Iterable<Txn> txns,
    DateTime from,
    DateTime toExclusive,
  ) {
    var income = 0.0, expense = 0.0;
    var count = 0;
    for (final t in txns) {
      if (!inRange(t.date, from, toExclusive)) continue;
      if (t.isIncome) {
        income += t.amount;
      } else if (t.isExpense) {
        expense += t.amount;
      } else {
        continue;
      }
      count++;
    }
    return PeriodSummary(income: income, expense: expense, count: count);
  }

  static PeriodSummary month(Iterable<Txn> txns, DateTime month) =>
      summarize(txns, Dates.startOfMonth(month), Dates.endOfMonth(month));

  static List<CategoryShare> categoryBreakdown(
    Iterable<Txn> txns,
    DateTime from,
    DateTime toExclusive, {
    TxType type = TxType.expense,
  }) {
    final totals = <String, double>{};
    final counts = <String, int>{};
    for (final t in txns) {
      if (t.type != type || !inRange(t.date, from, toExclusive)) continue;
      totals[t.categoryId] = (totals[t.categoryId] ?? 0) + t.amount;
      counts[t.categoryId] = (counts[t.categoryId] ?? 0) + 1;
    }
    final sum = totals.values.fold(0.0, (a, b) => a + b);
    final list = [
      for (final e in totals.entries)
        CategoryShare(e.key, e.value, sum == 0 ? 0 : e.value / sum,
            counts[e.key] ?? 0),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
    return list;
  }

  /// Income / expense per month for the [months] months ending at [now].
  static List<MonthPoint> monthlyTrend(
    Iterable<Txn> txns,
    DateTime now, {
    int months = 6,
  }) {
    final start = Dates.addMonths(Dates.startOfMonth(now), -(months - 1));
    final points = <MonthPoint>[];
    for (var i = 0; i < months; i++) {
      final m = Dates.addMonths(start, i, anchorDay: 1);
      final s = month(txns, m);
      points.add(MonthPoint(m, s.income, s.expense));
    }
    return points;
  }

  /// Expense per day of [month]; index 0 is day 1.
  static List<double> dailyExpense(Iterable<Txn> txns, DateTime month) {
    final days = Dates.daysInMonth(month.year, month.month);
    final values = List<double>.filled(days, 0);
    for (final t in txns) {
      if (!t.isExpense || !Dates.isSameMonth(t.date, month)) continue;
      values[t.date.day - 1] += t.amount;
    }
    return values;
  }

  /// Current balance of each wallet (initial balance + movements).
  static Map<String, double> walletBalances(
    List<Wallet> wallets,
    Iterable<Txn> txns,
  ) {
    final balances = <String, double>{
      for (final w in wallets) w.id: w.initialBalance,
    };
    void add(String id, double v) => balances[id] = (balances[id] ?? 0) + v;
    for (final t in txns) {
      switch (t.type) {
        case TxType.income:
          add(t.walletId, t.amount);
        case TxType.expense:
          add(t.walletId, -t.amount);
        case TxType.transfer:
          add(t.walletId, -t.amount);
          if (t.toWalletId != null) add(t.toWalletId!, t.amount);
      }
    }
    return balances;
  }

  static double totalBalance(List<Wallet> wallets, Iterable<Txn> txns) =>
      walletBalances(wallets, txns).values.fold(0.0, (a, b) => a + b);

  static BudgetProgress budgetProgress(
    Budget budget,
    Iterable<Txn> txns,
    DateTime now,
  ) {
    final (from, to) = budget.window(now);
    var spent = 0.0;
    for (final t in txns) {
      if (!t.isExpense || !inRange(t.date, from, to)) continue;
      if (budget.coversAllCategories ||
          budget.categoryIds.contains(t.categoryId)) {
        spent += t.amount;
      }
    }
    final today = Dates.dateOnly(now);
    final int daysLeft;
    if (today.isBefore(from)) {
      daysLeft = Dates.daysBetween(from, to);
    } else {
      daysLeft = math.max(0, Dates.daysBetween(today, to));
    }
    return BudgetProgress(budget: budget, spent: spent, daysLeft: daysLeft);
  }

  /// Converts Arabic-Indic and Persian digits to ASCII digits.
  static String normalizeDigits(String input) {
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      final a = arabic.indexOf(ch);
      final p = persian.indexOf(ch);
      if (a >= 0) {
        buffer.write(a);
      } else if (p >= 0) {
        buffer.write(p);
      } else if (ch == '٫') {
        buffer.write('.');
      } else if (ch == '٬') {
        buffer.write(',');
      } else {
        buffer.write(ch);
      }
    }
    return buffer.toString();
  }
}
