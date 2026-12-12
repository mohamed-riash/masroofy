import 'package:equatable/equatable.dart';
import 'package:personal_expense_tracker/core/utils/parse.dart';
import 'package:personal_expense_tracker/data/defaults/default_categories.dart';
import 'package:personal_expense_tracker/data/models/enums.dart';

/// Id of the wallet every user has, even before creating one.
const String kDefaultWalletId = 'cash';

class Txn extends Equatable {
  const Txn({
    required this.id,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.walletId,
    required this.date,
    this.note = '',
    this.toWalletId,
    this.source = TxSource.manual,
    this.subscriptionId,
  });

  final String id;

  /// Always positive. [type] decides the sign.
  final double amount;
  final TxType type;
  final String categoryId;
  final String walletId;

  /// Destination wallet for [TxType.transfer].
  final String? toWalletId;
  final DateTime date;
  final String note;
  final TxSource source;
  final String? subscriptionId;

  bool get isExpense => type == TxType.expense;
  bool get isIncome => type == TxType.income;
  bool get isTransfer => type == TxType.transfer;

  /// Signed effect on total net worth (transfers are neutral).
  double get signedAmount => switch (type) {
        TxType.income => amount,
        TxType.expense => -amount,
        TxType.transfer => 0,
      };

  factory Txn.fromMap(Map<String, dynamic> map, String id) {
    final type = TxType.parse(map['type']);
    var note = readString(map['note']);
    var categoryId = readStringOrNull(map['categoryId']);
    if (categoryId == null) {
      // Legacy document: free-text `category`.
      final legacy = readString(map['category']);
      categoryId = DefaultCategories.matchLegacy(legacy);
      if (categoryId == null) {
        categoryId = DefaultCategories.fallbackFor(type);
        if (legacy.trim().isNotEmpty &&
            legacy.trim().toLowerCase() != 'general') {
          note = note.isEmpty ? legacy.trim() : '${legacy.trim()} · $note';
        }
      }
    }
    return Txn(
      id: id,
      amount: readDouble(map['amount']).abs(),
      type: type,
      categoryId: categoryId,
      walletId: readStringOrNull(map['walletId']) ?? kDefaultWalletId,
      toWalletId: readStringOrNull(map['toWalletId']),
      date: readDate(map['date']) ?? readDate(map['createdAt']) ?? DateTime.now(),
      note: note,
      source: TxSource.parse(map['source']),
      subscriptionId: readStringOrNull(map['subscriptionId']),
    );
  }

  Map<String, dynamic> toMap() => {
        'amount': amount,
        'type': type.name,
        'categoryId': categoryId,
        'walletId': walletId,
        if (toWalletId != null) 'toWalletId': toWalletId,
        'date': writeDate(date),
        'note': note,
        'source': source.name,
        if (subscriptionId != null) 'subscriptionId': subscriptionId,
      };

  Txn copyWith({
    String? id,
    double? amount,
    TxType? type,
    String? categoryId,
    String? walletId,
    String? toWalletId,
    bool clearToWallet = false,
    DateTime? date,
    String? note,
    TxSource? source,
  }) =>
      Txn(
        id: id ?? this.id,
        amount: amount ?? this.amount,
        type: type ?? this.type,
        categoryId: categoryId ?? this.categoryId,
        walletId: walletId ?? this.walletId,
        toWalletId: clearToWallet ? null : (toWalletId ?? this.toWalletId),
        date: date ?? this.date,
        note: note ?? this.note,
        source: source ?? this.source,
        subscriptionId: subscriptionId,
      );

  @override
  List<Object?> get props => [
        id,
        amount,
        type,
        categoryId,
        walletId,
        toWalletId,
        date,
        note,
        source,
        subscriptionId,
      ];
}
