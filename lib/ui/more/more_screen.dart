import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/repositories/auth_repository.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';
import 'package:personal_expense_tracker/ui/planning/budgets_screen.dart';
import 'package:personal_expense_tracker/ui/planning/categories_screen.dart';
import 'package:personal_expense_tracker/ui/planning/debts_screen.dart';
import 'package:personal_expense_tracker/ui/planning/gameya_screen.dart';
import 'package:personal_expense_tracker/ui/planning/goals_screen.dart';
import 'package:personal_expense_tracker/ui/planning/subscriptions_screen.dart';
import 'package:personal_expense_tracker/ui/planning/wallets_screen.dart';
import 'package:personal_expense_tracker/ui/rates/rates_screen.dart';
import 'package:personal_expense_tracker/ui/settings/account_screen.dart';
import 'package:personal_expense_tracker/ui/settings/settings_screen.dart';
import 'package:personal_expense_tracker/ui/transactions/smart_add_sheet.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _go(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final planning = [
      (Icons.savings_rounded, s.budgets, AppColors.goldDark, const BudgetsScreen()),
      (Icons.flag_rounded, s.goals, const Color(0xFFEC4899), const GoalsScreen()),
      (Icons.groups_rounded, s.gameyas, const Color(0xFF0EA5E9), const GameyaScreen()),
      (Icons.handshake_rounded, s.debts, const Color(0xFFF97316), const DebtsScreen()),
      (Icons.autorenew_rounded, s.subscriptions, const Color(0xFF14B8A6), const SubscriptionsScreen()),
      (Icons.account_balance_wallet_rounded, s.wallets, AppColors.income, const WalletsScreen()),
    ];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
            child: Text(s.more, style: context.text.headlineSmall),
          ),
          _ProfileCard(onTap: () => _go(context, const AccountScreen())),
          SectionHeader(s.planning),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.95,
            children: [
              for (var i = 0; i < planning.length; i++)
                FadeSlideIn(
                  index: i,
                  child: Pressable(
                    onTap: () => _go(context, planning[i].$4),
                    child: AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconBadge(icon: planning[i].$1, color: planning[i].$3, size: 48),
                          const SizedBox(height: 10),
                          Text(
                            planning[i].$2,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.labelLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SectionHeader(s.tools),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                _Row(
                  icon: Icons.auto_awesome_rounded,
                  color: AppColors.primary,
                  title: s.smartAdd,
                  subtitle: s.smartAddHint,
                  onTap: () => SmartAddSheet.open(context),
                ),
                _Row(
                  icon: Icons.sms_rounded,
                  color: const Color(0xFF6366F1),
                  title: s.pasteSms,
                  subtitle: s.pasteSmsTitle,
                  onTap: () => SmartAddSheet.open(context, sms: true),
                ),
                _Row(
                  icon: Icons.currency_exchange_rounded,
                  color: AppColors.goldDark,
                  title: s.rates,
                  subtitle: '${s.exchangeRates} · ${s.goldPrices}',
                  onTap: () => _go(context, const RatesScreen()),
                ),
                _Row(
                  icon: Icons.category_rounded,
                  color: const Color(0xFF8B5CF6),
                  title: s.categories,
                  onTap: () => _go(context, const CategoriesScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: _Row(
              icon: Icons.settings_rounded,
              color: context.colors.onSurfaceVariant,
              title: s.settings,
              onTap: () => _go(context, const SettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: IconBadge(icon: icon, color: color, size: 40),
      title: Text(title, style: context.text.titleSmall),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodySmall
                  ?.copyWith(color: context.colors.onSurfaceVariant)),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthRepository>();
    return StreamBuilder<User?>(
      stream: auth.userChanges(),
      initialData: auth.currentUser,
      builder: (context, snap) {
        final user = snap.data;
        if (user == null) return const SizedBox.shrink();
        final name = user.displayName?.trim() ?? '';
        return Pressable(
          onTap: onTap,
          child: AppCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.primaryDark,
                  child: Text(
                    initialsFor(name, user.email),
                    style: context.text.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? (user.email ?? '') : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        context.s.accountSettings,
                        style: context.text.bodySmall?.copyWith(
                            color: context.colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (!user.emailVerified)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: Icon(Icons.error_outline_rounded,
                        color: context.colors.warning, size: 20),
                  ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        );
      },
    );
  }
}
