import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/core/utils/parse.dart';
import 'package:personal_expense_tracker/data/models/enums.dart';

/// Money lent to or borrowed from a person ("سلف").
class Debt extends Equatable {
  const Debt({
    required this.id,
    required this.person,
    required this.amount,
    required this.direction,
    required this.createdAt,
    this.paid = 0,
    this.dueDate,
    this.note = '',
  });

  final String id;
  final String person;
  final double amount;
  final double paid;
  final DebtDirection direction;
  final DateTime createdAt;
  final DateTime? dueDate;
  final String note;

  double get remaining => math.max(0, amount - paid);
  bool get isSettled => amount > 0 && paid >= amount;
  double get progress => amount <= 0 ? 0 : (paid / amount).clamp(0, 1);

  bool isOverdue(DateTime now) =>
      !isSettled &&
      dueDate != null &&
      Dates.dateOnly(now).isAfter(Dates.dateOnly(dueDate!));

  factory Debt.fromMap(Map<String, dynamic> map, String id) => Debt(
        id: id,
        person: readString(map['person']),
        amount: readDouble(map['amount']),
        paid: readDouble(map['paid']),
        direction: DebtDirection.parse(map['direction']),
        createdAt: readDate(map['createdAt']) ?? DateTime.now(),
        dueDate: readDate(map['dueDate']),
        note: readString(map['note']),
      );

  Map<String, dynamic> toMap() => {
        'person': person,
        'amount': amount,
        'paid': paid,
        'direction': direction.name,
        'createdAt': writeDate(createdAt),
        'dueDate': dueDate == null ? null : writeDate(dueDate!),
        'note': note,
      };

  Debt copyWith({double? paid}) => Debt(
        id: id,
        person: person,
        amount: amount,
        paid: paid ?? this.paid,
        direction: direction,
        createdAt: createdAt,
        dueDate: dueDate,
        note: note,
      );

  @override
  List<Object?> get props =>
      [id, person, amount, paid, direction, createdAt, dueDate, note];
}
