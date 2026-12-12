import 'package:equatable/equatable.dart';
import 'package:personal_expense_tracker/core/utils/parse.dart';
import 'package:personal_expense_tracker/data/models/enums.dart';

class TxCategory extends Equatable {
  const TxCategory({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.iconKey,
    required this.colorValue,
    required this.type,
    this.isDefault = false,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String iconKey;
  final int colorValue;

  /// [TxType.expense] or [TxType.income].
  final TxType type;
  final bool isDefault;

  String name(bool arabic) => arabic ? nameAr : nameEn;

  factory TxCategory.fromMap(Map<String, dynamic> map, String id) {
    final name = readString(map['name']);
    return TxCategory(
      id: id,
      nameAr: readString(map['nameAr'], name),
      nameEn: readString(map['nameEn'], name),
      iconKey: readString(map['icon'], 'other'),
      colorValue: readInt(map['color'], 0xFF64748B),
      type: TxType.parse(map['type']),
    );
  }

  Map<String, dynamic> toMap() => {
        'nameAr': nameAr,
        'nameEn': nameEn,
        'icon': iconKey,
        'color': colorValue,
        'type': type.name,
      };

  TxCategory copyWith({
    String? nameAr,
    String? nameEn,
    String? iconKey,
    int? colorValue,
    TxType? type,
  }) =>
      TxCategory(
        id: id,
        nameAr: nameAr ?? this.nameAr,
        nameEn: nameEn ?? this.nameEn,
        iconKey: iconKey ?? this.iconKey,
        colorValue: colorValue ?? this.colorValue,
        type: type ?? this.type,
        isDefault: isDefault,
      );

  @override
  List<Object?> get props =>
      [id, nameAr, nameEn, iconKey, colorValue, type, isDefault];
}
