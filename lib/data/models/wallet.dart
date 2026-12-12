import 'package:equatable/equatable.dart';
import 'package:personal_expense_tracker/core/utils/parse.dart';
import 'package:personal_expense_tracker/data/models/enums.dart';

class Wallet extends Equatable {
  const Wallet({
    required this.id,
    required this.name,
    required this.type,
    required this.colorValue,
    this.initialBalance = 0,
    this.order = 0,
  });

  final String id;
  final String name;
  final WalletType type;
  final int colorValue;
  final double initialBalance;
  final int order;

  factory Wallet.fromMap(Map<String, dynamic> map, String id) => Wallet(
        id: id,
        name: readString(map['name']),
        type: WalletType.parse(map['type']),
        colorValue: readInt(map['color'], 0xFF0F766E),
        initialBalance: readDouble(map['initialBalance']),
        order: readInt(map['order']),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'type': type.name,
        'color': colorValue,
        'initialBalance': initialBalance,
        'order': order,
      };

  Wallet copyWith({
    String? name,
    WalletType? type,
    int? colorValue,
    double? initialBalance,
  }) =>
      Wallet(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        colorValue: colorValue ?? this.colorValue,
        initialBalance: initialBalance ?? this.initialBalance,
        order: order,
      );

  @override
  List<Object?> get props => [id, name, type, colorValue, initialBalance, order];
}
