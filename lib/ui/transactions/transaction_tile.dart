import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';
import 'package:personal_expense_tracker/ui/transactions/transaction_editor.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile(this.txn, {super.key, this.showDate = false});

  final Txn txn;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<FinanceCubit>().state;
    final fmt = context.fmt;
    final c = context.colors;
    final ar = context.isArabic;

    final String title;
    final Widget badge;
    if (txn.isTransfer) {
      final from = data.wallet(txn.walletId);
      final to = data.wallet(txn.toWalletId);
      final arrow = ar ? '←' : '→';
      title = '${from == null ? '?' : walletName(context, from)} $arrow '
          '${to == null ? '?' : walletName(context, to)}';
      badge = IconBadge(icon: Icons.swap_horiz_rounded, color: c.transfer);
    } else {
      final cat = data.category(txn.categoryId, type: txn.type);
      title = cat.name(ar);
      badge = CategoryBadge(cat);
    }

    final subtitleParts = <String>[
      if (txn.note.isNotEmpty) txn.note,
      if (showDate) fmt.shortDate(txn.date),
    ];
    if (subtitleParts.isEmpty && !txn.isTransfer) {
      final w = data.wallet(txn.walletId);
      if (w != null && data.wallets.length > 1) {
        subtitleParts.add(walletName(context, w));
      }
    }

    final amountColor = switch (txn.type) {
      TxType.income => c.income,
      TxType.expense => c.onSurface,
      TxType.transfer => c.transfer,
    };
    final sourceIcon = switch (txn.source) {
      TxSource.subscription => Icons.autorenew_rounded,
      TxSource.sms => Icons.sms_outlined,
      TxSource.voice => Icons.mic_none_rounded,
      TxSource.smart => Icons.auto_awesome_outlined,
      TxSource.manual => null,
    };

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => TransactionEditor.open(context, initial: txn),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            badge,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (sourceIcon != null) ...[
                        const SizedBox(width: 6),
                        Icon(sourceIcon, size: 14, color: c.onSurfaceVariant),
                      ],
                    ],
                  ),
                  if (subtitleParts.isNotEmpty)
                    Text(
                      subtitleParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall
                          ?.copyWith(color: c.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              fmt.money(
                txn.isExpense ? -txn.amount : txn.amount,
                signed: txn.isIncome,
              ),
              style: context.text.titleSmall?.copyWith(
                color: amountColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Transactions grouped under day headers with daily net totals.
class GroupedTransactionList extends StatelessWidget {
  const GroupedTransactionList({super.key, required this.txns});

  final List<Txn> txns;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final c = context.colors;
    final groups = <DateTime, List<Txn>>{};
    for (final t in txns) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      (groups[day] ??= []).add(t);
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return SliverList.builder(
      itemCount: days.length,
      itemBuilder: (context, i) {
        final day = days[i];
        final items = groups[day]!;
        final net = items.fold(0.0, (sum, t) => sum + t.signedAmount);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          fmt.dayLabel(day),
                          style: context.text.labelLarge
                              ?.copyWith(color: c.onSurfaceVariant),
                        ),
                      ),
                      Text(
                        fmt.money(net, signed: true),
                        style: context.text.labelLarge?.copyWith(
                          color: net >= 0 ? c.income : c.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                for (final t in items)
                  Dismissible(
                    key: ValueKey(t.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: AlignmentDirectional.centerEnd,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      color: c.error.withValues(alpha: 0.12),
                      child: Icon(Icons.delete_outline_rounded, color: c.error),
                    ),
                    confirmDismiss: (_) => confirmDelete(context),
                    onDismissed: (_) => deleteWithUndo(context, t),
                    child: TransactionTile(t),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

void deleteWithUndo(BuildContext context, Txn txn) {
  final cubit = context.read<FinanceCubit>();
  cubit.deleteTransaction(txn.id);
  context.toast(
    context.s.transactionDeleted,
    action: SnackBarAction(
      label: context.s.undo,
      onPressed: () => cubit.saveTransaction(txn),
    ),
  );
}
