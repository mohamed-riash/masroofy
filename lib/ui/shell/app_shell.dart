import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/logic/finance/finance_state.dart';
import 'package:personal_expense_tracker/logic/rates/rates_cubit.dart';
import 'package:personal_expense_tracker/services/notification_service.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/home/home_screen.dart';
import 'package:personal_expense_tracker/ui/more/more_screen.dart';
import 'package:personal_expense_tracker/ui/stats/stats_screen.dart';
import 'package:personal_expense_tracker/ui/transactions/transaction_editor.dart';
import 'package:personal_expense_tracker/ui/transactions/transactions_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _index = 0;
  Timer? _rescheduleDebounce;
  StreamSubscription<Object>? _errorSub;
  DateTime _lastErrorToast = DateTime(2000);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final finance = context.read<FinanceCubit>();
    _errorSub = finance.writeErrors.listen((_) {
      // Throttle: one failing batch can report several errors.
      final now = DateTime.now();
      if (!mounted || now.difference(_lastErrorToast).inSeconds < 4) return;
      _lastErrorToast = now;
      context.toast(context.s.somethingWrong, error: true);
    });
    context.read<RatesCubit>().refreshIfStale();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final settings = context.settings;
      if (settings.billReminders || settings.dailyReminder) {
        await NotificationService.instance.requestPermission();
      }
      _scheduleReminders();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _rescheduleDebounce?.cancel();
    _errorSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<FinanceCubit>().processSubscriptions();
      context.read<RatesCubit>().refreshIfStale();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Settings (language, reminder toggles) changed.
    _scheduleReminders();
  }

  void _scheduleReminders() {
    _rescheduleDebounce?.cancel();
    _rescheduleDebounce = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      final data = context.read<FinanceCubit>().state;
      if (!data.loaded) return;
      final settings = context.settings;
      NotificationService.instance.reschedule(
        data: data,
        billReminders: settings.billReminders,
        dailyReminder: settings.dailyReminder,
        fmt: context.fmt,
      );
    });
  }

  void _select(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final c = context.colors;
    final items = [
      (Icons.home_outlined, Icons.home_rounded, s.home),
      (Icons.receipt_long_outlined, Icons.receipt_long_rounded, s.transactions),
      (Icons.pie_chart_outline_rounded, Icons.pie_chart_rounded, s.stats),
      (Icons.grid_view_outlined, Icons.grid_view_rounded, s.more),
    ];

    Widget navItem(int i) {
      final selected = i == _index;
      final (icon, activeIcon, label) = items[i];
      return Expanded(
        child: InkResponse(
          onTap: () => _select(i),
          radius: 36,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: selected
                      ? c.primary.withValues(alpha: 0.14)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  selected ? activeIcon : icon,
                  color: selected ? c.primary : c.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? c.primary : c.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return BlocListener<FinanceCubit, FinanceState>(
      listenWhen: (a, b) =>
          a.subscriptions != b.subscriptions ||
          a.debts != b.debts ||
          a.gameyas != b.gameyas ||
          a.loaded != b.loaded,
      listener: (context, _) => _scheduleReminders(),
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _index,
          children: [
            HomeScreen(onNavigate: _select),
            const TransactionsScreen(),
            const StatsScreen(),
            const MoreScreen(),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: FloatingActionButton(
          heroTag: 'add',
          tooltip: s.newTransaction,
          shape: const CircleBorder(),
          elevation: 4,
          onPressed: () {
            HapticFeedback.lightImpact();
            TransactionEditor.open(context, type: TxType.expense);
          },
          child: const Icon(Icons.add_rounded, size: 32),
        ),
        bottomNavigationBar: BottomAppBar(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          shape: const CircularNotchedRectangle(),
          notchMargin: 8,
          color: c.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          child: Row(
            children: [
              navItem(0),
              navItem(1),
              const SizedBox(width: 72),
              navItem(2),
              navItem(3),
            ],
          ),
        ),
      ),
    );
  }
}
