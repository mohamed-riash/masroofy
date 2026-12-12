import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/data/repositories/finance_repository.dart';
import 'package:personal_expense_tracker/domain/analytics.dart';
import 'package:personal_expense_tracker/logic/finance/finance_state.dart';

/// A budget that crossed a warning threshold because of a new expense.
class BudgetAlert {
  const BudgetAlert(this.budget, this.percent);
  final Budget budget;
  final int percent;
}

/// Live view of the signed-in user's data plus every write action.
class FinanceCubit extends Cubit<FinanceState> {
  FinanceCubit(this.repo, {DateTime Function()? clock})
      : _now = clock ?? DateTime.now,
        super(FinanceState()) {
    _listen();
  }

  final FinanceRepository repo;
  final DateTime Function() _now;
  final List<StreamSubscription<dynamic>> _subs = [];
  bool _subscriptionsSeen = false;

  Stream<Object> get writeErrors => repo.errors;

  void _listen() {
    void on<T>(Stream<T> stream, FinanceState Function(T) apply) {
      _subs.add(stream.listen(
        (value) {
          if (!isClosed) emit(apply(value));
        },
        onError: (Object e) {
          if (!isClosed) emit(state.copyWith(error: e, loaded: true));
        },
      ));
    }

    on(repo.watchTransactions(),
        (v) => state.copyWith(transactions: v, loaded: true, clearError: true));
    on(repo.watchCategories(), (v) => state.copyWith(customCategories: v));
    on(repo.watchWallets(), (v) => state.copyWith(storedWallets: v));
    on(repo.watchBudgets(), (v) => state.copyWith(budgets: v));
    on(repo.watchGoals(), (v) => state.copyWith(goals: v));
    on(repo.watchDebts(), (v) => state.copyWith(debts: v));
    on(repo.watchGameyas(), (v) => state.copyWith(gameyas: v));
    _subs.add(repo.watchSubscriptions().listen((subs) {
      if (isClosed) return;
      emit(state.copyWith(subscriptions: subs));
      if (!_subscriptionsSeen) {
        _subscriptionsSeen = true;
        processSubscriptions();
      }
    }, onError: (Object e) {
      if (!isClosed) emit(state.copyWith(error: e));
    }));
  }

  /// Records due subscription charges. Safe to call often (idempotent).
  int processSubscriptions() {
    final now = _now();
    final due = state.subscriptions
        .where((s) =>
            s.isActive && !Dates.dateOnly(s.nextDueDate).isAfter(Dates.dateOnly(now)))
        .toList();
    if (due.isEmpty) return 0;
    return repo.processDueSubscriptions(due, now, (s) => s.name);
  }

  // ------------------------------------------------------------- Transactions
  String newTransactionId() => repo.newId(FinanceRepository.transactionsCol);

  /// Saves and returns a budget alert if this expense pushed a budget past
  /// 80% or 100%.
  BudgetAlert? saveTransaction(Txn txn) {
    final before = state.transactions;
    final after = [
      for (final t in before)
        if (t.id != txn.id) t,
      txn,
    ];
    repo.saveTransaction(txn);
    if (!txn.isExpense) return null;
    final now = _now();
    BudgetAlert? alert;
    for (final b in state.budgets) {
      if (!b.isActiveAt(now)) continue;
      if (!b.coversAllCategories && !b.categoryIds.contains(txn.categoryId)) {
        continue;
      }
      final oldRatio = Analytics.budgetProgress(b, before, now).ratio;
      final newRatio = Analytics.budgetProgress(b, after, now).ratio;
      for (final threshold in const [1.0, 0.8]) {
        if (oldRatio < threshold && newRatio >= threshold) {
          final candidate = BudgetAlert(b, (newRatio * 100).round());
          if (alert == null || candidate.percent > alert.percent) {
            alert = candidate;
          }
          break;
        }
      }
    }
    return alert;
  }

  void deleteTransaction(String id) => repo.deleteTransaction(id);

  // ------------------------------------------------------------- Wallets
  String newWalletId() => repo.newId(FinanceRepository.walletsCol);
  void saveWallet(Wallet w) => repo.saveWallet(w);
  void deleteWallet(String id) {
    if (id == kDefaultWalletId) return;
    repo.deleteWallet(id);
  }

  // ------------------------------------------------------------- Categories
  String newCategoryId() => repo.newId(FinanceRepository.categoriesCol);
  void saveCategory(TxCategory c) => repo.saveCategory(c);
  void deleteCategory(String id) => repo.deleteCategory(id);

  // ------------------------------------------------------------- Budgets
  String newBudgetId() => repo.newId(FinanceRepository.budgetsCol);
  void saveBudget(Budget b) => repo.saveBudget(b);
  void deleteBudget(String id) => repo.deleteBudget(id);

  // ------------------------------------------------------------- Goals
  String newGoalId() => repo.newId(FinanceRepository.goalsCol);
  void saveGoal(Goal g) => repo.saveGoal(g);
  void deleteGoal(String id) => repo.deleteGoal(id);
  void addToGoal(String id, double delta) => repo.addToGoal(id, delta);

  // ------------------------------------------------------------- Debts
  String newDebtId() => repo.newId(FinanceRepository.debtsCol);
  void saveDebt(Debt d) => repo.saveDebt(d);
  void deleteDebt(String id) => repo.deleteDebt(id);
  void addDebtPayment(String id, double amount) =>
      repo.addDebtPayment(id, amount);

  // ------------------------------------------------------------- Gameyas
  String newGameyaId() => repo.newId(FinanceRepository.gameyasCol);
  void saveGameya(Gameya g) => repo.saveGameya(g);
  void deleteGameya(String id) => repo.deleteGameya(id);
  void setGameyaRoundPaid(String id, int round, bool paid) =>
      repo.setGameyaRoundPaid(id, round, paid);
  void setGameyaReceived(String id, bool received) =>
      repo.setGameyaReceived(id, received);

  // ------------------------------------------------------------- Subscriptions
  String newSubscriptionId() => repo.newId(FinanceRepository.subscriptionsCol);
  void saveSubscription(Subscription s) {
    repo.saveSubscription(s);
    // A subscription due today (or earlier) is charged right away.
    if (s.isActive &&
        !Dates.dateOnly(s.nextDueDate).isAfter(Dates.dateOnly(_now()))) {
      repo.processDueSubscriptions([s], _now(), (x) => x.name);
    }
  }

  void toggleSubscription(Subscription s) {
    if (s.isActive) {
      repo.saveSubscription(s.copyWith(isActive: false));
      return;
    }
    // Resuming: skip the cycles that passed while paused instead of
    // back-charging them.
    final today = Dates.dateOnly(_now());
    var next = Dates.dateOnly(s.nextDueDate);
    while (next.isBefore(today)) {
      next = s.following(next);
    }
    saveSubscription(s.copyWith(isActive: true, nextDueDate: next));
  }
  void deleteSubscription(String id) => repo.deleteSubscription(id);

  @override
  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    repo.dispose();
    return super.close();
  }
}
