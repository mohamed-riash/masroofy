import 'package:equatable/equatable.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/domain/analytics.dart';
import 'package:personal_expense_tracker/domain/subscription_scheduler.dart';

enum InsightKind {
  budgetOver,
  budgetNear,
  overspendingPace,
  spendingUp,
  spendingDown,
  projectedMonthEnd,
  topCategory,
  savingsRate,
  subscriptionsShare,
  noSpendDays,
  biggestExpense,
  debtsOverdue,
  gameyaDue,
  start,
}

enum InsightTone { warning, neutral, positive }

/// A localisable observation about the user's money. The UI turns
/// [kind] + [values] / [text] into a sentence.
class Insight extends Equatable {
  const Insight(
    this.kind,
    this.tone, {
    this.values = const [],
    this.text = '',
    this.categoryId,
  });

  final InsightKind kind;
  final InsightTone tone;
  final List<double> values;
  final String text;
  final String? categoryId;

  @override
  List<Object?> get props => [kind, tone, values, text, categoryId];
}

abstract final class InsightsEngine {
  static List<Insight> build({
    required List<Txn> txns,
    required List<Budget> budgets,
    required List<Subscription> subscriptions,
    required List<Debt> debts,
    required List<Gameya> gameyas,
    required DateTime now,
  }) {
    final out = <Insight>[];
    final monthStart = Dates.startOfMonth(now);
    final tomorrow = Dates.dateOnly(now).add(const Duration(days: 1));
    final thisMonth = Analytics.summarize(txns, monthStart, tomorrow);

    // Budgets.
    for (final b in budgets) {
      if (!b.isActiveAt(now)) continue;
      final p = Analytics.budgetProgress(b, txns, now);
      if (p.isOver) {
        out.add(Insight(InsightKind.budgetOver, InsightTone.warning,
            values: [p.spent - b.amount], text: b.name));
      } else if (p.isNearLimit) {
        out.add(Insight(InsightKind.budgetNear, InsightTone.warning,
            values: [p.ratio * 100, p.dailyAllowance], text: b.name));
      }
    }

    // Debts past their due date.
    final overdue = debts.where((d) => d.isOverdue(now)).toList();
    if (overdue.isNotEmpty) {
      out.add(Insight(InsightKind.debtsOverdue, InsightTone.warning,
          values: [overdue.length.toDouble()]));
    }

    // Gameya installments not yet paid.
    for (final g in gameyas) {
      final unpaid = g.unpaidDueRounds(now);
      if (unpaid.isNotEmpty) {
        out.add(Insight(InsightKind.gameyaDue, InsightTone.warning,
            values: [unpaid.length * g.monthlyAmount], text: g.name));
      }
    }

    if (txns.isEmpty) {
      out.add(const Insight(InsightKind.start, InsightTone.neutral));
      return out;
    }

    final day = now.day;
    final daysInMonth = Dates.daysInMonth(now.year, now.month);

    // Pace: projected spend for the month.
    if (day >= 5 && thisMonth.expense > 0) {
      final projected = thisMonth.expense / day * daysInMonth;
      if (thisMonth.income > 0 && projected > thisMonth.income) {
        out.add(Insight(InsightKind.overspendingPace, InsightTone.warning,
            values: [projected, thisMonth.income]));
      } else {
        out.add(Insight(InsightKind.projectedMonthEnd, InsightTone.neutral,
            values: [projected]));
      }
    }

    // Compare with the same days of last month.
    final lastMonthStart = Dates.addMonths(monthStart, -1, anchorDay: 1);
    final lastMonthDays =
        Dates.daysInMonth(lastMonthStart.year, lastMonthStart.month);
    final lastMonthSameDay = DateTime(lastMonthStart.year,
            lastMonthStart.month, day.clamp(1, lastMonthDays))
        .add(const Duration(days: 1));
    final lastPeriod =
        Analytics.summarize(txns, lastMonthStart, lastMonthSameDay);
    if (lastPeriod.expense > 0 && thisMonth.expense > 0) {
      final change =
          (thisMonth.expense - lastPeriod.expense) / lastPeriod.expense * 100;
      if (change >= 10) {
        out.add(Insight(InsightKind.spendingUp, InsightTone.warning,
            values: [change]));
      } else if (change <= -10) {
        out.add(Insight(InsightKind.spendingDown, InsightTone.positive,
            values: [-change]));
      }
    }

    // Top category.
    final breakdown = Analytics.categoryBreakdown(txns, monthStart, tomorrow);
    if (breakdown.isNotEmpty && breakdown.first.share >= 0.25) {
      final top = breakdown.first;
      out.add(Insight(InsightKind.topCategory, InsightTone.neutral,
          values: [top.share * 100, top.amount], categoryId: top.categoryId));
    }

    // Savings rate.
    final rate = thisMonth.savingsRate;
    if (rate != null && day >= 10) {
      out.add(Insight(
        InsightKind.savingsRate,
        rate >= 0.2
            ? InsightTone.positive
            : (rate < 0 ? InsightTone.warning : InsightTone.neutral),
        values: [rate * 100],
      ));
    }

    // Subscriptions.
    final subsMonthly = SubscriptionScheduler.monthlyTotal(subscriptions);
    if (subsMonthly > 0) {
      final base = thisMonth.income > 0 ? thisMonth.income : 0.0;
      out.add(Insight(InsightKind.subscriptionsShare, InsightTone.neutral,
          values: [subsMonthly, base == 0 ? 0 : subsMonthly / base * 100]));
    }

    // No-spend days.
    final spendDays = <int>{
      for (final t in txns)
        if (t.isExpense && Dates.isSameMonth(t.date, now) && t.date.day <= day)
          t.date.day,
    };
    final noSpend = day - spendDays.length;
    if (day >= 7 && noSpend >= 3) {
      out.add(Insight(InsightKind.noSpendDays, InsightTone.positive,
          values: [noSpend.toDouble()]));
    }

    // Biggest single expense this month.
    Txn? biggest;
    for (final t in txns) {
      if (!t.isExpense || !Dates.isSameMonth(t.date, now)) continue;
      if (biggest == null || t.amount > biggest.amount) biggest = t;
    }
    if (biggest != null && thisMonth.expense > 0) {
      out.add(Insight(InsightKind.biggestExpense, InsightTone.neutral,
          values: [biggest.amount],
          text: biggest.note,
          categoryId: biggest.categoryId));
    }

    out.sort((a, b) => a.tone.index.compareTo(b.tone.index));
    return out;
  }
}
