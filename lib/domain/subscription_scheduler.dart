import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/data/models/models.dart';

/// Charges a subscription owes at a given moment.
class DueCharges {
  const DueCharges(this.dates, this.nextDueDate);

  /// Charge dates to record, oldest first.
  final List<DateTime> dates;

  /// New `nextDueDate` once [dates] are recorded.
  final DateTime nextDueDate;

  bool get isEmpty => dates.isEmpty;
}

abstract final class SubscriptionScheduler {
  /// Safety cap on catch-up charges recorded in one run.
  static const int maxCatchUp = 24;

  /// Every charge of [sub] due on or before [now], including cycles missed
  /// while the app was closed.
  static DueCharges dueCharges(Subscription sub, DateTime now) {
    if (!sub.isActive || sub.amount <= 0) {
      return DueCharges(const [], sub.nextDueDate);
    }
    final today = Dates.dateOnly(now);
    final dates = <DateTime>[];
    var cursor = Dates.dateOnly(sub.nextDueDate);
    while (!cursor.isAfter(today) && dates.length < maxCatchUp) {
      dates.add(cursor);
      cursor = sub.following(cursor);
    }
    // If the cap was hit, skip forward so we never loop forever.
    while (!cursor.isAfter(today)) {
      cursor = sub.following(cursor);
    }
    return DueCharges(dates, cursor);
  }

  /// Deterministic id so the same charge is never recorded twice, even if two
  /// devices process the subscription at the same time.
  static String chargeId(String subscriptionId, DateTime date) {
    final d = Dates.dateOnly(date);
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return 'sub_${subscriptionId}_${d.year}$mm$dd';
  }

  /// Subscriptions charged within [days] days from [now], soonest first.
  static List<Subscription> upcoming(
    List<Subscription> subs,
    DateTime now, {
    int days = 7,
  }) {
    final list = subs.where((s) {
      if (!s.isActive) return false;
      final d = s.daysUntilDue(now);
      return d >= 0 && d <= days;
    }).toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    return list;
  }

  static double monthlyTotal(List<Subscription> subs) => subs
      .where((s) => s.isActive)
      .fold(0.0, (sum, s) => sum + s.monthlyCost);
}
