import 'package:equatable/equatable.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/core/utils/parse.dart';

/// A spending limit.
///
/// Monthly budgets repeat every calendar month. Budgets with [start] and
/// [end] are one-off "occasion" budgets (Ramadan, Eid, back to school...).
/// An empty [categoryIds] list means "all expenses".
class Budget extends Equatable {
  const Budget({
    required this.id,
    required this.name,
    required this.amount,
    this.categoryIds = const [],
    this.start,
    this.end,
    this.iconKey = 'target',
  });

  final String id;
  final String name;
  final double amount;
  final List<String> categoryIds;
  final DateTime? start;

  /// Inclusive last day of an occasion budget.
  final DateTime? end;
  final String iconKey;

  bool get isMonthly => start == null || end == null;
  bool get coversAllCategories => categoryIds.isEmpty;

  /// The [from, to) window this budget measures for the month of [now].
  (DateTime, DateTime) window(DateTime now) {
    if (isMonthly) return (Dates.startOfMonth(now), Dates.endOfMonth(now));
    final from = Dates.dateOnly(start!);
    final to = Dates.dateOnly(end!).add(const Duration(days: 1));
    return (from, to);
  }

  /// Whether this budget is relevant at [now] (monthly ones always are).
  bool isActiveAt(DateTime now) {
    if (isMonthly) return true;
    final (from, to) = window(now);
    return !now.isBefore(from) && now.isBefore(to);
  }

  bool isFinishedAt(DateTime now) {
    if (isMonthly) return false;
    return !now.isBefore(window(now).$2);
  }

  factory Budget.fromMap(Map<String, dynamic> map, String id) => Budget(
        id: id,
        name: readString(map['name']),
        amount: readDouble(map['amount']),
        categoryIds: (map['categoryIds'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        start: readDate(map['start']),
        end: readDate(map['end']),
        iconKey: readString(map['icon'], 'target'),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'amount': amount,
        'categoryIds': categoryIds,
        'start': start == null ? null : writeDate(start!),
        'end': end == null ? null : writeDate(end!),
        'icon': iconKey,
      };

  @override
  List<Object?> get props => [id, name, amount, categoryIds, start, end, iconKey];
}
