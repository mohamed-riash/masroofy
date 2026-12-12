import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/domain/analytics.dart';
import 'package:personal_expense_tracker/domain/insights.dart';
import 'package:personal_expense_tracker/domain/subscription_scheduler.dart';

Txn tx(
  double amount,
  DateTime date, {
  TxType type = TxType.expense,
  String category = 'food',
  String wallet = kDefaultWalletId,
  String? to,
}) =>
    Txn(
      id: '${date.millisecondsSinceEpoch}_$amount',
      amount: amount,
      type: type,
      categoryId: category,
      walletId: wallet,
      toWalletId: to,
      date: date,
    );

Subscription sub({
  Frequency f = Frequency.monthly,
  required DateTime next,
  int? anchor,
  bool active = true,
}) =>
    Subscription(
      id: 's1',
      name: 'Netflix',
      amount: 100,
      frequency: f,
      nextDueDate: next,
      anchorDay: anchor ?? next.day,
      isActive: active,
    );

void main() {
  group('Dates', () {
    test('addMonths clamps to month end and keeps anchor', () {
      final jan31 = DateTime(2026, 1, 31);
      final feb = Dates.addMonths(jan31, 1);
      expect(feb, DateTime(2026, 2, 28));
      expect(Dates.addMonths(feb, 1, anchorDay: 31), DateTime(2026, 3, 31));
      expect(Dates.addMonths(DateTime(2026, 12, 15), 1), DateTime(2027, 1, 15));
      expect(Dates.addMonths(DateTime(2026, 1, 15), -1), DateTime(2025, 12, 15));
    });
  });

  group('SubscriptionScheduler', () {
    test('nothing due before the date', () {
      final r = SubscriptionScheduler.dueCharges(
          sub(next: DateTime(2026, 12, 20)), DateTime(2026, 12, 12));
      expect(r.isEmpty, isTrue);
      expect(r.nextDueDate, DateTime(2026, 12, 20));
    });

    test('due today is charged and advanced one month', () {
      final r = SubscriptionScheduler.dueCharges(
          sub(next: DateTime(2026, 12, 12)), DateTime(2026, 12, 12, 23));
      expect(r.dates, [DateTime(2026, 12, 12)]);
      expect(r.nextDueDate, DateTime(2027, 1, 12));
    });

    test('missed cycles are caught up', () {
      final r = SubscriptionScheduler.dueCharges(
          sub(next: DateTime(2026, 9, 5)), DateTime(2026, 12, 12));
      expect(r.dates, [
        DateTime(2026, 9, 5),
        DateTime(2026, 10, 5),
        DateTime(2026, 11, 5),
        DateTime(2026, 12, 5),
      ]);
      expect(r.nextDueDate, DateTime(2027, 1, 5));
    });

    test('day 31 sticks to month end without drifting', () {
      final r = SubscriptionScheduler.dueCharges(
          sub(next: DateTime(2026, 1, 31), anchor: 31), DateTime(2026, 4, 1));
      expect(r.dates, [
        DateTime(2026, 1, 31),
        DateTime(2026, 2, 28),
        DateTime(2026, 3, 31),
      ]);
      expect(r.nextDueDate, DateTime(2026, 4, 30));
    });

    test('weekly and yearly frequencies', () {
      final w = SubscriptionScheduler.dueCharges(
          sub(f: Frequency.weekly, next: DateTime(2026, 12, 1)),
          DateTime(2026, 12, 12));
      expect(w.dates.length, 2);
      expect(w.nextDueDate, DateTime(2026, 12, 15));

      final y = SubscriptionScheduler.dueCharges(
          sub(f: Frequency.yearly, next: DateTime(2026, 3, 1)),
          DateTime(2026, 12, 12));
      expect(y.dates, [DateTime(2026, 3, 1)]);
      expect(y.nextDueDate, DateTime(2027, 3, 1));
    });

    test('inactive subscriptions are never charged', () {
      final r = SubscriptionScheduler.dueCharges(
          sub(next: DateTime(2026, 1, 1), active: false), DateTime(2026, 12, 12));
      expect(r.isEmpty, isTrue);
    });

    test('catch-up is capped and still lands in the future', () {
      final r = SubscriptionScheduler.dueCharges(
          sub(f: Frequency.weekly, next: DateTime(2020, 1, 1)),
          DateTime(2026, 12, 12));
      expect(r.dates.length, SubscriptionScheduler.maxCatchUp);
      expect(r.nextDueDate.isAfter(DateTime(2026, 12, 12)), isTrue);
    });

    test('charge ids are deterministic', () {
      expect(SubscriptionScheduler.chargeId('abc', DateTime(2026, 3, 5, 14)),
          'sub_abc_20260305');
    });

    test('monthly total normalises frequencies', () {
      final total = SubscriptionScheduler.monthlyTotal([
        sub(next: DateTime(2026, 1, 1)),
        sub(f: Frequency.yearly, next: DateTime(2026, 1, 1)),
        sub(f: Frequency.weekly, next: DateTime(2026, 1, 1)),
      ]);
      expect(total, closeTo(100 + 100 / 12 + 100 * 52 / 12, 0.001));
    });
  });

  group('Subscription legacy migration', () {
    final now = DateTime(2026, 12, 12);

    test('v1 monthly document not processed this month and day passed', () {
      final s = Subscription.fromMap({
        'name': 'Gym',
        'amount': 300,
        'category': 'Health',
        'frequency': 'monthly',
        'dayOfMonth': 5,
        'nextBillingDate': '2026-12-05T00:00:00.000',
        'isActive': true,
      }, 'x', now: now);
      // Never back-charges on migration: next charge is next month.
      expect(s.nextDueDate, DateTime(2027, 1, 5));
      expect(s.categoryId, 'health');
    });

    test('v1 monthly document later this month', () {
      final s = Subscription.fromMap({
        'name': 'Net',
        'amount': 250,
        'frequency': 'monthly',
        'dayOfMonth': 20,
      }, 'x', now: now);
      expect(s.nextDueDate, DateTime(2026, 12, 20));
      expect(s.anchorDay, 20);
    });

    test('v1 already processed today moves to next month', () {
      final s = Subscription.fromMap({
        'name': 'Net',
        'amount': 250,
        'frequency': 'monthly',
        'dayOfMonth': 12,
        'lastProcessedDate': '2026-12-12T09:00:00.000',
      }, 'x', now: now);
      expect(s.nextDueDate, DateTime(2027, 1, 12));
    });

    test('v2 round trip', () {
      final s = sub(next: DateTime(2027, 1, 31), anchor: 31);
      final back = Subscription.fromMap(s.toMap(), 's1', now: now);
      expect(back, s);
    });
  });

  group('Txn legacy migration', () {
    test('maps free-text category and int amount', () {
      final t = Txn.fromMap({
        'amount': 150,
        'type': 'expense',
        'category': 'Food',
        'date': '2026-04-15T10:30:00.000',
        'note': 'lunch',
      }, 'a');
      expect(t.amount, 150.0);
      expect(t.categoryId, 'food');
      expect(t.walletId, kDefaultWalletId);
      expect(t.note, 'lunch');
    });

    test('unknown category is kept in the note', () {
      final t = Txn.fromMap({
        'amount': 20.5,
        'type': 'expense',
        'category': 'Hobbies',
        'date': '2026-04-15T10:30:00.000',
        'note': '',
      }, 'a');
      expect(t.categoryId, 'other_expense');
      expect(t.note, 'Hobbies');
    });

    test('v2 round trip', () {
      final t = tx(99.5, DateTime(2026, 5, 1, 9), category: 'transport');
      expect(Txn.fromMap(t.toMap(), t.id), t);
    });
  });

  group('Analytics', () {
    final now = DateTime(2026, 12, 12);
    final txns = [
      tx(10000, DateTime(2026, 12, 1), type: TxType.income, category: 'salary'),
      tx(300, DateTime(2026, 12, 2), category: 'food'),
      tx(200, DateTime(2026, 12, 3), category: 'transport'),
      tx(100, DateTime(2026, 12, 3), category: 'food'),
      tx(500, DateTime(2026, 11, 20), category: 'food'),
      tx(1000, DateTime(2026, 12, 4),
          type: TxType.transfer, wallet: 'cash', to: 'bank'),
    ];

    test('month summary ignores transfers', () {
      final s = Analytics.month(txns, now);
      expect(s.income, 10000);
      expect(s.expense, 600);
      expect(s.count, 4);
      expect(s.net, 9400);
      expect(s.savingsRate, closeTo(0.94, 0.0001));
    });

    test('category breakdown is sorted with shares', () {
      final b = Analytics.categoryBreakdown(
          txns, Dates.startOfMonth(now), Dates.endOfMonth(now));
      expect(b.first.categoryId, 'food');
      expect(b.first.amount, 400);
      expect(b.first.share, closeTo(400 / 600, 0.0001));
      expect(b.first.count, 2);
    });

    test('wallet balances apply transfers', () {
      final wallets = [
        const Wallet(
            id: 'cash', name: 'Cash', type: WalletType.cash, colorValue: 0,
            initialBalance: 1000),
        const Wallet(
            id: 'bank', name: 'Bank', type: WalletType.bank, colorValue: 0),
      ];
      final b = Analytics.walletBalances(wallets, txns);
      expect(b['cash'], 1000 + 10000 - 1100 - 1000);
      expect(b['bank'], 1000);
      expect(Analytics.totalBalance(wallets, txns), 1000 + 10000 - 1100);
    });

    test('monthly budget progress', () {
      const budget = Budget(id: 'b', name: 'Food', amount: 500,
          categoryIds: ['food']);
      final p = Analytics.budgetProgress(budget, txns, now);
      expect(p.spent, 400);
      expect(p.ratio, 0.8);
      expect(p.isNearLimit, isTrue);
      expect(p.isOver, isFalse);
      expect(p.daysLeft, 20); // 12..31 inclusive
      expect(p.dailyAllowance, closeTo(5, 0.0001));
    });

    test('occasion budget window', () {
      final ramadan = Budget(
        id: 'r',
        name: 'Ramadan',
        amount: 5000,
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 3),
      );
      final p = Analytics.budgetProgress(ramadan, txns, now);
      expect(p.spent, 600);
      expect(ramadan.isActiveAt(now), isFalse);
      expect(ramadan.isFinishedAt(now), isTrue);
    });

    test('filter by query, type and dates', () {
      final f = const TxnFilter(query: 'food', type: TxType.expense);
      final r = f.apply(txns, (id) => id);
      expect(r.length, 3);
      final dated = TxnFilter(from: DateTime(2026, 12, 2), to: DateTime(2026, 12, 3));
      expect(dated.apply(txns, (id) => id).length, 3);
    });

    test('normalizeDigits', () {
      expect(Analytics.normalizeDigits('١٢٣٫٥'), '123.5');
    });
  });

  group('Gameya', () {
    final g = Gameya(
      id: 'g',
      name: 'Family',
      monthlyAmount: 1000,
      members: 10,
      myTurn: 4,
      startDate: DateTime(2026, 9, 15),
      paidRounds: const [1, 2],
    );

    test('payout and dates', () {
      expect(g.payout, 10000);
      expect(g.payoutDate, DateTime(2026, 12, 15));
      expect(g.endDate, DateTime(2027, 6, 15));
    });

    test('current round respects collection day', () {
      expect(g.currentRound(DateTime(2026, 12, 12)), 3);
      expect(g.currentRound(DateTime(2026, 12, 15)), 4);
      expect(g.currentRound(DateTime(2026, 8, 1)), 0);
    });

    test('unpaid rounds', () {
      expect(g.unpaidDueRounds(DateTime(2026, 12, 12)), [3]);
      expect(g.nextRoundToPay(), 3);
      expect(g.remainingToPay, 8000);
    });
  });

  group('Debts & goals', () {
    test('debt overdue and remaining', () {
      final d = Debt(
        id: 'd',
        person: 'Ali',
        amount: 500,
        paid: 200,
        direction: DebtDirection.lent,
        createdAt: DateTime(2026, 11, 1),
        dueDate: DateTime(2026, 12, 1),
      );
      expect(d.remaining, 300);
      expect(d.isOverdue(DateTime(2026, 12, 12)), isTrue);
      expect(d.copyWith(paid: 500).isOverdue(DateTime(2026, 12, 12)), isFalse);
    });

    test('goal monthly needed', () {
      final g = Goal(
        id: 'g',
        name: 'Phone',
        target: 20000,
        saved: 5000,
        colorValue: 0,
        deadline: DateTime(2027, 6, 1),
      );
      expect(g.progress, 0.25);
      expect(g.monthlyNeeded(DateTime(2026, 12, 12)), 15000 / 6);
    });
  });

  group('Insights', () {
    test('empty data suggests starting', () {
      final r = InsightsEngine.build(
        txns: const [],
        budgets: const [],
        subscriptions: const [],
        debts: const [],
        gameyas: const [],
        now: DateTime(2026, 12, 12),
      );
      expect(r.single.kind, InsightKind.start);
    });

    test('warnings come first', () {
      final now = DateTime(2026, 12, 12);
      final txns = [
        tx(3000, DateTime(2026, 12, 1), type: TxType.income, category: 'salary'),
        tx(2500, DateTime(2026, 12, 2)),
        tx(100, DateTime(2026, 11, 2)),
      ];
      final r = InsightsEngine.build(
        txns: txns,
        budgets: const [Budget(id: 'b', name: 'All', amount: 1000)],
        subscriptions: const [],
        debts: const [],
        gameyas: const [],
        now: now,
      );
      expect(r.first.tone, InsightTone.warning);
      final kinds = r.map((e) => e.kind).toSet();
      expect(kinds, contains(InsightKind.budgetOver));
      expect(kinds, contains(InsightKind.overspendingPace));
      expect(kinds, contains(InsightKind.spendingUp));
      expect(kinds, contains(InsightKind.topCategory));
      expect(kinds, contains(InsightKind.noSpendDays));
    });
  });
}
