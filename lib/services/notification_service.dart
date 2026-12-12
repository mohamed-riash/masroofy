import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:personal_expense_tracker/core/l10n/strings.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/core/utils/formatters.dart';
import 'package:personal_expense_tracker/logic/finance/finance_state.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:personal_expense_tracker/core/utils/error_reporter.dart';

/// Local reminders for bills, debts, gameyas and a daily logging nudge.
///
/// Everything is rescheduled from scratch whenever data or settings change,
/// so reminders never point at deleted or edited items.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;
  String _lastSignature = '';

  static const int _maxScheduled = 48;
  static const int _dailyId = 1;

  Future<void> init() async {
    if (_ready || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_notify'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e, st) {
      ErrorReporter.report(e, st, reason: 'Notifications unavailable');
    }
  }

  /// Asks the OS for permission. Returns false when denied.
  Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  NotificationDetails _details(S s) => NotificationDetails(
        android: AndroidNotificationDetails(
          'reminders',
          s.reminderChannel,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_notify',
          color: const Color(0xFF0F766E),
        ),
        iOS: const DarwinNotificationDetails(),
      );

  Future<void> reschedule({
    required FinanceState data,
    required bool billReminders,
    required bool dailyReminder,
    required Formatter fmt,
  }) async {
    await init();
    if (!_ready) return;
    final s = fmt.s;
    final now = DateTime.now();
    final plans = <({DateTime at, String title, String body})>[];

    DateTime at10(DateTime d) => DateTime(d.year, d.month, d.day, 10);

    if (billReminders) {
      for (final sub in data.subscriptions) {
        if (!sub.isActive) continue;
        final remindDay = sub.nextDueDate
            .subtract(Duration(days: sub.remindDaysBefore.clamp(0, 30)));
        final when = sub.remindDaysBefore == 0
            ? s.today
            : fmt.relativeDay(sub.nextDueDate, now: remindDay);
        plans.add((
          at: at10(remindDay),
          title: s.subscriptionReminderTitle(sub.name),
          body: s.subscriptionReminderBody(
              fmt.money(sub.amount, ignoreHidden: true), when),
        ));
      }
      for (final debt in data.debts) {
        if (debt.isSettled || debt.dueDate == null) continue;
        plans.add((
          at: at10(debt.dueDate!),
          title: s.debtReminderTitle(debt.person),
          body: s.debtReminderBody(fmt.money(debt.remaining, ignoreHidden: true)),
        ));
      }
      for (final g in data.gameyas) {
        final round = g.nextRoundToPay();
        if (round == null) continue;
        plans.add((
          at: at10(g.roundDate(round)),
          title: s.gameyaReminderTitle(g.name),
          body: s.gameyaReminderBody(
              fmt.money(g.monthlyAmount, ignoreHidden: true)),
        ));
      }
    }

    final upcoming = plans.where((p) => p.at.isAfter(now)).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    final limited = upcoming.take(_maxScheduled).toList();

    // Skip the expensive cancel/schedule cycle when nothing changed.
    final signature = [
      dailyReminder,
      s.isArabic,
      for (final p in limited) '${p.at}|${p.title}|${p.body}',
    ].join(';');
    if (signature == _lastSignature) return;
    _lastSignature = signature;

    try {
      await _plugin.cancelAll();
      final details = _details(s);
      var id = 100;
      for (final p in limited) {
        await _plugin.zonedSchedule(
          id: id++,
          scheduledDate: tz.TZDateTime.from(p.at, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: p.title,
          body: p.body,
        );
      }
      if (dailyReminder) {
        final today9 = DateTime(now.year, now.month, now.day, 21);
        final first = today9.isAfter(now)
            ? today9
            : Dates.dateOnly(now).add(const Duration(days: 1, hours: 21));
        await _plugin.zonedSchedule(
          id: _dailyId,
          scheduledDate: tz.TZDateTime.from(first, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: s.dailyReminderTitle,
          body: s.dailyReminderBody,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    } catch (e, st) {
      ErrorReporter.report(e, st, reason: 'Scheduling reminders failed');
      _lastSignature = '';
    }
  }

  Future<void> cancelAll() async {
    _lastSignature = '';
    if (_ready) await _plugin.cancelAll();
  }
}
