enum TxType {
  expense,
  income,
  transfer;

  static TxType parse(Object? value) => switch (value) {
        'income' => TxType.income,
        'transfer' => TxType.transfer,
        _ => TxType.expense,
      };
}

/// Where a transaction came from. Used for badges and analytics.
enum TxSource {
  manual,
  subscription,
  sms,
  voice,
  smart;

  static TxSource parse(Object? value) => TxSource.values.firstWhere(
        (e) => e.name == value,
        orElse: () => TxSource.manual,
      );
}

enum Frequency {
  weekly,
  monthly,
  yearly;

  static Frequency parse(Object? value) => switch (value) {
        'weekly' => Frequency.weekly,
        'yearly' => Frequency.yearly,
        _ => Frequency.monthly,
      };

  /// Average cost per month of something billed at this frequency.
  double monthlyFactor() => switch (this) {
        Frequency.weekly => 52 / 12,
        Frequency.monthly => 1,
        Frequency.yearly => 1 / 12,
      };
}

enum WalletType {
  cash,
  bank,
  card,
  mobileWallet,
  other;

  static WalletType parse(Object? value) => WalletType.values.firstWhere(
        (e) => e.name == value,
        orElse: () => WalletType.other,
      );

  String get iconKey => switch (this) {
        WalletType.cash => 'cash',
        WalletType.bank => 'bank',
        WalletType.card => 'card',
        WalletType.mobileWallet => 'mobile_wallet',
        WalletType.other => 'savings',
      };
}

enum DebtDirection {
  /// I lent money: someone owes me.
  lent,

  /// I borrowed money: I owe someone.
  borrowed;

  static DebtDirection parse(Object? value) =>
      value == 'borrowed' ? DebtDirection.borrowed : DebtDirection.lent;
}
