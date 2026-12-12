import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/theme/app_icons.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/data/repositories/auth_repository.dart';
import 'package:personal_expense_tracker/domain/analytics.dart';
import 'package:personal_expense_tracker/domain/insights.dart';
import 'package:personal_expense_tracker/domain/subscription_scheduler.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/logic/finance/finance_state.dart';
import 'package:personal_expense_tracker/logic/rates/rates_cubit.dart';
import 'package:personal_expense_tracker/logic/settings/settings_cubit.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';
import 'package:personal_expense_tracker/ui/home/insight_card.dart';
import 'package:personal_expense_tracker/ui/planning/budgets_screen.dart';
import 'package:personal_expense_tracker/ui/planning/debts_screen.dart';
import 'package:personal_expense_tracker/ui/planning/gameya_screen.dart';
import 'package:personal_expense_tracker/ui/planning/goals_screen.dart';
import 'package:personal_expense_tracker/ui/planning/subscriptions_screen.dart';
import 'package:personal_expense_tracker/ui/planning/wallets_screen.dart';
import 'package:personal_expense_tracker/ui/rates/rates_screen.dart';
import 'package:personal_expense_tracker/ui/transactions/smart_add_sheet.dart';
import 'package:personal_expense_tracker/ui/transactions/transaction_tile.dart';

void push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<FinanceCubit>().state;
    final s = context.s;
    final now = DateTime.now();

    if (!data.loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    final insights = InsightsEngine.build(
      txns: data.transactions,
      budgets: data.budgets,
      subscriptions: data.subscriptions,
      debts: data.debts,
      gameyas: data.gameyas,
      now: now,
    );
    final recent = data.transactions.take(6).toList();

    return RefreshIndicator(
      onRefresh: () async {
        context.read<FinanceCubit>().processSubscriptions();
        await context.read<RatesCubit>().refresh();
      },
      child: CustomScrollView(
        slivers: [
          SliverSafeArea(
            bottom: false,
            sliver: SliverToBoxAdapter(child: _Header()),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.list(
              children: [
                FadeSlideIn(child: _BalanceCard(data: data, now: now)),
                const SizedBox(height: 14),
                const FadeSlideIn(index: 1, child: _QuickActions()),
                if (insights.isNotEmpty) ...[
                  SectionHeader(s.smartInsights),
                  FadeSlideIn(index: 2, child: _InsightsCarousel(insights)),
                ],
                _BudgetsPreview(data: data, now: now),
                _UpcomingPayments(data: data, now: now),
                const _RatesStrip(),
                SectionHeader(
                  s.recentTransactions,
                  action: recent.isEmpty ? null : s.seeAll,
                  onAction: () => onNavigate(1),
                ),
              ],
            ),
          ),
          if (recent.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.receipt_long_rounded,
                title: s.noTransactionsYet,
                subtitle: s.noTransactionsHint,
                compact: true,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      for (final t in recent) TransactionTile(t, showDate: true),
                    ],
                  ),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? s.goodMorning : s.goodEvening;
    final hidden = context.settings.hideAmounts;
    return StreamBuilder<User?>(
      stream: context.read<AuthRepository>().userChanges(),
      initialData: context.read<AuthRepository>().currentUser,
      builder: (context, snap) {
        final user = snap.data;
        final name = (user?.displayName?.trim().isNotEmpty ?? false)
            ? user!.displayName!.trim()
            : (user?.email?.split('@').first ?? '');
        final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.gold,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Color(0xFF2B1D00),
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(greeting,
                        style: context.text.bodySmall
                            ?.copyWith(color: context.colors.onSurfaceVariant)),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleLarge,
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: hidden ? s.showBalances : s.hideBalances,
                onPressed: () =>
                    context.read<SettingsCubit>().toggleHideAmounts(),
                icon: Icon(hidden
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.data, required this.now});

  final FinanceState data;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final total = Analytics.totalBalance(data.wallets, data.transactions);
    final month = Analytics.month(data.transactions, now);
    final today = Analytics.summarize(
      data.transactions,
      Dates.dateOnly(now),
      Dates.dateOnly(now).add(const Duration(days: 1)),
    );
    final balances = Analytics.walletBalances(data.wallets, data.transactions);
    const white = Colors.white;
    final white70 = Colors.white.withValues(alpha: 0.75);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: AppColors.heroGradient,
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative rings.
          PositionedDirectional(
            top: -40,
            end: -30,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08), width: 24),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: -50,
            start: -20,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.gold.withValues(alpha: 0.12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.totalBalance,
                    style: context.text.bodyMedium?.copyWith(color: white70)),
                const SizedBox(height: 4),
                AnimatedMoney(
                  total,
                  style: context.text.headlineLarge?.copyWith(
                    color: white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${s.todaySpent}: ${fmt.money(today.expense)}',
                  style: context.text.bodySmall?.copyWith(color: white70),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _FlowPill(
                        icon: Icons.south_west_rounded,
                        label: s.income,
                        value: fmt.money(month.income),
                        color: AppColors.incomeDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FlowPill(
                        icon: Icons.north_east_rounded,
                        label: s.expense,
                        value: fmt.money(month.expense),
                        color: AppColors.expenseDark,
                      ),
                    ),
                  ],
                ),
                if (data.wallets.length > 1) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: data.wallets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final w = data.wallets[i];
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(AppIcons.of(w.type.iconKey),
                                  size: 16, color: white),
                              const SizedBox(width: 6),
                              Text(
                                '${walletName(context, w)}  ${fmt.money(balances[w.id] ?? 0)}',
                                style: context.text.labelMedium
                                    ?.copyWith(color: white),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowPill extends StatelessWidget {
  const _FlowPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$label · ${context.s.thisMonth}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelSmall
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.75)),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    style: context.text.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final items = [
      (Icons.mic_rounded, s.smartAdd, AppColors.primary,
          () => SmartAddSheet.open(context, listen: true)),
      (Icons.sms_rounded, s.pasteSms, const Color(0xFF6366F1),
          () => SmartAddSheet.open(context, sms: true)),
      (Icons.savings_rounded, s.budgets, AppColors.goldDark,
          () => push(context, const BudgetsScreen())),
      (Icons.flag_rounded, s.goals, const Color(0xFFEC4899),
          () => push(context, const GoalsScreen())),
      (Icons.groups_rounded, s.gameyas, const Color(0xFF0EA5E9),
          () => push(context, const GameyaScreen())),
      (Icons.handshake_rounded, s.debts, const Color(0xFFF97316),
          () => push(context, const DebtsScreen())),
      (Icons.account_balance_wallet_rounded, s.wallets, AppColors.income,
          () => push(context, const WalletsScreen())),
    ];
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final (icon, label, color, onTap) = items[i];
          return Pressable(
            onTap: onTap,
            child: SizedBox(
              width: 74,
              child: Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: color.withValues(alpha: 0.25)),
                    ),
                    child: Icon(icon, color: color, size: 26),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _InsightsCarousel extends StatefulWidget {
  const _InsightsCarousel(this.insights);

  final List<Insight> insights;

  @override
  State<_InsightsCarousel> createState() => _InsightsCarouselState();
}

class _InsightsCarouselState extends State<_InsightsCarousel> {
  final _controller = PageController(viewportFraction: 0.92);
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.insights.take(6).toList();
    final page = _page.clamp(0, items.length - 1);
    return Column(
      children: [
        SizedBox(
          height: 112,
          child: PageView.builder(
            controller: _controller,
            padEnds: false,
            itemCount: items.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: InsightCard(items[i]),
            ),
          ),
        ),
        if (items.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < items.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == page
                        ? context.colors.primary
                        : context.colors.outlineVariant,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BudgetsPreview extends StatelessWidget {
  const _BudgetsPreview({required this.data, required this.now});

  final FinanceState data;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final active = data.budgets.where((b) => b.isActiveAt(now)).toList();
    if (active.isEmpty) return const SizedBox.shrink();
    final s = context.s;
    final fmt = context.fmt;
    final progress = active
        .map((b) => Analytics.budgetProgress(b, data.transactions, now))
        .toList()
      ..sort((a, b) => b.ratio.compareTo(a.ratio));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          s.budgetsOverview,
          action: s.seeAll,
          onAction: () => push(context, const BudgetsScreen()),
        ),
        AppCard(
          onTap: () => push(context, const BudgetsScreen()),
          child: Column(
            children: [
              for (final p in progress.take(3))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(AppIcons.of(p.budget.iconKey),
                              size: 18, color: context.colors.onSurfaceVariant),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(p.budget.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.titleSmall),
                          ),
                          Text(
                            s.spentOf(fmt.money(p.spent), fmt.money(p.budget.amount)),
                            style: context.text.labelMedium?.copyWith(
                                color: context.colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ProgressBar(value: p.ratio),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UpcomingPayments extends StatelessWidget {
  const _UpcomingPayments({required this.data, required this.now});

  final FinanceState data;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final c = context.colors;
    final items = <({DateTime date, String title, double amount, IconData icon, Color color, VoidCallback onTap})>[];

    for (final sub in SubscriptionScheduler.upcoming(data.subscriptions, now)) {
      final cat = data.category(sub.categoryId);
      items.add((
        date: sub.nextDueDate,
        title: sub.name,
        amount: sub.amount,
        icon: AppIcons.of(cat.iconKey),
        color: Color(cat.colorValue),
        onTap: () => push(context, const SubscriptionsScreen()),
      ));
    }
    for (final g in data.gameyas) {
      final round = g.nextRoundToPay();
      if (round == null) continue;
      final date = g.roundDate(round);
      if (Dates.daysBetween(now, date) > 7) continue;
      items.add((
        date: date,
        title: g.name,
        amount: g.monthlyAmount,
        icon: Icons.groups_rounded,
        color: const Color(0xFF0EA5E9),
        onTap: () => push(context, const GameyaScreen()),
      ));
    }
    for (final d in data.debts) {
      if (d.isSettled || d.dueDate == null) continue;
      if (Dates.daysBetween(now, d.dueDate!) > 7) continue;
      items.add((
        date: d.dueDate!,
        title: d.person,
        amount: d.remaining,
        icon: Icons.handshake_rounded,
        color: d.direction == DebtDirection.lent ? c.income : c.expense,
        onTap: () => push(context, const DebtsScreen()),
      ));
    }
    if (items.isEmpty) return const SizedBox.shrink();
    items.sort((a, b) => a.date.compareTo(b.date));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(s.upcomingPayments),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (final item in items.take(5))
                ListTile(
                  onTap: item.onTap,
                  leading: IconBadge(icon: item.icon, color: item.color, size: 40),
                  title: Text(item.title, style: context.text.titleSmall),
                  subtitle: Text(
                    fmt.relativeDay(item.date, now: now),
                    style: TextStyle(
                      color: Dates.daysBetween(now, item.date) <= 0
                          ? c.warning
                          : c.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Text(
                    fmt.money(item.amount),
                    style: context.text.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RatesStrip extends StatelessWidget {
  const _RatesStrip();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RatesCubit>().state;
    final snap = state.snapshot;
    if (snap == null) return const SizedBox.shrink();
    final s = context.s;
    final fmt = context.fmt;
    final local = context.settings.currencyCode;
    final usd = local == 'USD' ? null : snap.convert(1, 'USD', local);
    final gold21 = snap.goldGram(21, local);
    if (usd == null && gold21 == null) return const SizedBox.shrink();

    Widget cell(IconData icon, Color color, String label, double value) =>
        Expanded(
          child: Row(
            children: [
              IconBadge(icon: icon, color: color, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.labelSmall?.copyWith(
                            color: context.colors.onSurfaceVariant)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(fmt.money(value, ignoreHidden: true),
                          style: context.text.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(s.marketRates,
            action: s.seeAll, onAction: () => push(context, const RatesScreen())),
        AppCard(
          onTap: () => push(context, const RatesScreen()),
          child: Row(
            children: [
              if (usd != null)
                cell(Icons.attach_money_rounded, AppColors.income,
                    s.currencyName('USD'), usd),
              if (usd != null && gold21 != null) const SizedBox(width: 12),
              if (gold21 != null)
                cell(Icons.diamond_rounded, AppColors.goldDark,
                    '${s.gold21} · ${s.perGram}', gold21),
            ],
          ),
        ),
      ],
    );
  }
}
