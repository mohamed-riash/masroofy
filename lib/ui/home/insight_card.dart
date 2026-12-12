import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/domain/insights.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';

String insightText(BuildContext context, Insight i) {
  final s = context.s;
  final fmt = context.fmt;
  final v = i.values;
  String money(int index) => fmt.money(v[index]);
  int pct(int index) => v[index].round();
  String categoryName() {
    final id = i.categoryId;
    if (id == null) return '';
    return context
        .read<FinanceCubit>()
        .state
        .category(id)
        .name(context.isArabic);
  }

  return switch (i.kind) {
    InsightKind.budgetOver => s.insightBudgetOver(i.text, money(0)),
    InsightKind.budgetNear => s.insightBudgetNear(i.text, pct(0), money(1)),
    InsightKind.overspendingPace => s.insightOverspending(money(0), money(1)),
    InsightKind.spendingUp => s.insightSpendingUp(pct(0)),
    InsightKind.spendingDown => s.insightSpendingDown(pct(0)),
    InsightKind.projectedMonthEnd => s.insightProjected(money(0)),
    InsightKind.topCategory => s.insightTopCategory(categoryName(), pct(0)),
    InsightKind.savingsRate => s.insightSavingsRate(pct(0)),
    InsightKind.subscriptionsShare =>
      s.insightSubscriptions(money(0), pct(1)),
    InsightKind.noSpendDays => s.insightNoSpend(pct(0)),
    InsightKind.biggestExpense => s.insightBiggest(
        money(0), i.text.isNotEmpty ? i.text : categoryName()),
    InsightKind.debtsOverdue => s.insightDebtsOverdue(pct(0)),
    InsightKind.gameyaDue => s.insightGameyaDue(i.text, money(0)),
    InsightKind.start => s.insightStart,
  };
}

IconData insightIcon(InsightKind kind) => switch (kind) {
      InsightKind.budgetOver => Icons.report_rounded,
      InsightKind.budgetNear => Icons.speed_rounded,
      InsightKind.overspendingPace => Icons.trending_up_rounded,
      InsightKind.spendingUp => Icons.arrow_upward_rounded,
      InsightKind.spendingDown => Icons.arrow_downward_rounded,
      InsightKind.projectedMonthEnd => Icons.query_stats_rounded,
      InsightKind.topCategory => Icons.donut_large_rounded,
      InsightKind.savingsRate => Icons.savings_rounded,
      InsightKind.subscriptionsShare => Icons.autorenew_rounded,
      InsightKind.noSpendDays => Icons.emoji_events_rounded,
      InsightKind.biggestExpense => Icons.local_fire_department_rounded,
      InsightKind.debtsOverdue => Icons.handshake_rounded,
      InsightKind.gameyaDue => Icons.groups_rounded,
      InsightKind.start => Icons.lightbulb_rounded,
    };

class InsightCard extends StatelessWidget {
  const InsightCard(this.insight, {super.key});

  final Insight insight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = switch (insight.tone) {
      InsightTone.warning => c.warning,
      InsightTone.positive => c.income,
      InsightTone.neutral => c.isDark ? AppColors.primaryBright : AppColors.primary,
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: c.isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(insightIcon(insight.kind), color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              insightText(context, insight),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
