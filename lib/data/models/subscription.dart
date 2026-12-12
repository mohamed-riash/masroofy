import 'package:equatable/equatable.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/core/utils/parse.dart';
import 'package:personal_expense_tracker/data/defaults/default_categories.dart';
import 'package:personal_expense_tracker/data/models/enums.dart';
import 'package:personal_expense_tracker/data/models/transaction.dart';

/// A recurring payment that is recorded automatically when it falls due.
class Subscription extends Equatable {
  const Subscription({
    required this.id,
    required this.name,
    required this.amount,
    required this.frequency,
    required this.nextDueDate,
    required this.anchorDay,
    this.categoryId = 'subscriptions',
    this.walletId = kDefaultWalletId,
    this.isActive = true,
    this.note = '',
    this.remindDaysBefore = 1,
  });

  final String id;
  final String name;
  final double amount;
  final Frequency frequency;

  /// Date of the next charge that has not been recorded yet.
  final DateTime nextDueDate;

  /// Day of month the charge sticks to (31 → last day of short months).
  final int anchorDay;
  final String categoryId;
  final String walletId;
  final bool isActive;
  final String note;
  final int remindDaysBefore;

  double get monthlyCost => amount * frequency.monthlyFactor();

  /// Date after [date] in this subscription's cycle.
  DateTime following(DateTime date) => switch (frequency) {
        Frequency.weekly => Dates.dateOnly(date).add(const Duration(days: 7)),
        Frequency.monthly => Dates.addMonths(Dates.dateOnly(date), 1,
            anchorDay: anchorDay),
        Frequency.yearly => Dates.addMonths(Dates.dateOnly(date), 12,
            anchorDay: anchorDay),
      };

  int daysUntilDue(DateTime now) => Dates.daysBetween(now, nextDueDate);

  factory Subscription.fromMap(
    Map<String, dynamic> map,
    String id, {
    DateTime? now,
  }) {
    final frequency = Frequency.parse(map['frequency']);
    final today = Dates.dateOnly(now ?? DateTime.now());
    final legacyNext = readDate(map['nextBillingDate']);
    final anchor = readInt(
      map['dayOfMonth'],
      legacyNext?.day ?? today.day,
    ).clamp(1, 31);

    var categoryId = readStringOrNull(map['categoryId']);
    categoryId ??=
        DefaultCategories.matchLegacy(readString(map['category'])) ??
            'subscriptions';

    final storedNext = readDate(map['nextDueDate']);
    final nextDue = storedNext != null
        ? Dates.dateOnly(storedNext)
        : _migrateNextDue(
            frequency: frequency,
            anchorDay: anchor,
            legacyNext: legacyNext,
            lastProcessed: readDate(map['lastProcessedDate']),
            today: today,
          );

    return Subscription(
      id: id,
      name: readString(map['name']),
      amount: readDouble(map['amount']),
      frequency: frequency,
      nextDueDate: nextDue,
      anchorDay: anchor,
      categoryId: categoryId,
      walletId: readStringOrNull(map['walletId']) ?? kDefaultWalletId,
      isActive: readBool(map['isActive'], true),
      note: readString(map['note']),
      remindDaysBefore: readInt(map['remindDaysBefore'], 1),
    );
  }

  /// Documents written by v1 had no `nextDueDate`. Pick the first charge
  /// on or after today so migrating never back-charges old cycles.
  static DateTime _migrateNextDue({
    required Frequency frequency,
    required int anchorDay,
    required DateTime? legacyNext,
    required DateTime? lastProcessed,
    required DateTime today,
  }) {
    switch (frequency) {
      case Frequency.weekly:
        var d = Dates.dateOnly(legacyNext ?? today);
        while (d.isBefore(today)) {
          d = d.add(const Duration(days: 7));
        }
        if (lastProcessed != null && Dates.isSameDay(lastProcessed, d)) {
          d = d.add(const Duration(days: 7));
        }
        return d;
      case Frequency.monthly:
        var d = Dates.addMonths(Dates.startOfMonth(today), 0,
            anchorDay: anchorDay);
        if (d.isBefore(today) ||
            (lastProcessed != null && Dates.isSameMonth(lastProcessed, d))) {
          d = Dates.addMonths(d, 1, anchorDay: anchorDay);
        }
        return d;
      case Frequency.yearly:
        final month = legacyNext?.month ?? today.month;
        var d = Dates.addMonths(DateTime(today.year, month), 0,
            anchorDay: anchorDay);
        if (d.isBefore(today) ||
            (lastProcessed != null && lastProcessed.year == d.year)) {
          d = Dates.addMonths(d, 12, anchorDay: anchorDay);
        }
        return d;
    }
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'amount': amount,
        'frequency': frequency.name,
        'nextDueDate': writeDate(nextDueDate),
        'dayOfMonth': anchorDay,
        'categoryId': categoryId,
        'walletId': walletId,
        'isActive': isActive,
        'note': note,
        'remindDaysBefore': remindDaysBefore,
      };

  Subscription copyWith({DateTime? nextDueDate, bool? isActive}) =>
      Subscription(
        id: id,
        name: name,
        amount: amount,
        frequency: frequency,
        nextDueDate: nextDueDate ?? this.nextDueDate,
        anchorDay: anchorDay,
        categoryId: categoryId,
        walletId: walletId,
        isActive: isActive ?? this.isActive,
        note: note,
        remindDaysBefore: remindDaysBefore,
      );

  @override
  List<Object?> get props => [
        id,
        name,
        amount,
        frequency,
        nextDueDate,
        anchorDay,
        categoryId,
        walletId,
        isActive,
        note,
        remindDaysBefore,
      ];
}
