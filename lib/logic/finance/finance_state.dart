import 'package:equatable/equatable.dart';
import 'package:personal_expense_tracker/data/defaults/default_categories.dart';
import 'package:personal_expense_tracker/data/models/models.dart';

class FinanceState extends Equatable {
  FinanceState({
    this.loaded = false,
    this.transactions = const [],
    this.customCategories = const [],
    this.storedWallets = const [],
    this.budgets = const [],
    this.goals = const [],
    this.debts = const [],
    this.gameyas = const [],
    this.subscriptions = const [],
    this.error,
  });

  final bool loaded;

  /// Newest first.
  final List<Txn> transactions;
  final List<TxCategory> customCategories;
  final List<Wallet> storedWallets;
  final List<Budget> budgets;
  final List<Goal> goals;
  final List<Debt> debts;
  final List<Gameya> gameyas;
  final List<Subscription> subscriptions;
  final Object? error;

  /// Built-in + custom categories.
  late final List<TxCategory> categories = [
    ...DefaultCategories.all,
    ...customCategories,
  ];

  late final Map<String, TxCategory> _categoryById = {
    for (final c in categories) c.id: c,
  };

  /// Wallets, always including the default cash wallet.
  late final List<Wallet> wallets = () {
    final list = [...storedWallets];
    if (!list.any((w) => w.id == kDefaultWalletId)) {
      list.insert(
        0,
        const Wallet(
          id: kDefaultWalletId,
          name: '',
          type: WalletType.cash,
          colorValue: 0xFF0F766E,
        ),
      );
    }
    list.sort((a, b) {
      if (a.id == kDefaultWalletId) return -1;
      if (b.id == kDefaultWalletId) return 1;
      return a.order != b.order
          ? a.order.compareTo(b.order)
          : a.name.compareTo(b.name);
    });
    return list;
  }();

  late final Map<String, Wallet> _walletById = {
    for (final w in wallets) w.id: w,
  };

  TxCategory category(String id, {TxType type = TxType.expense}) =>
      _categoryById[id] ??
      DefaultCategories.byId[DefaultCategories.fallbackFor(type)]!;

  Wallet? wallet(String? id) => id == null ? null : _walletById[id];

  List<TxCategory> categoriesFor(TxType type) =>
      categories.where((c) => c.type == type).toList();

  FinanceState copyWith({
    bool? loaded,
    List<Txn>? transactions,
    List<TxCategory>? customCategories,
    List<Wallet>? storedWallets,
    List<Budget>? budgets,
    List<Goal>? goals,
    List<Debt>? debts,
    List<Gameya>? gameyas,
    List<Subscription>? subscriptions,
    Object? error,
    bool clearError = false,
  }) =>
      FinanceState(
        loaded: loaded ?? this.loaded,
        transactions: transactions ?? this.transactions,
        customCategories: customCategories ?? this.customCategories,
        storedWallets: storedWallets ?? this.storedWallets,
        budgets: budgets ?? this.budgets,
        goals: goals ?? this.goals,
        debts: debts ?? this.debts,
        gameyas: gameyas ?? this.gameyas,
        subscriptions: subscriptions ?? this.subscriptions,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [
        loaded,
        transactions,
        customCategories,
        storedWallets,
        budgets,
        goals,
        debts,
        gameyas,
        subscriptions,
        error,
      ];
}
