import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/domain/subscription_scheduler.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';

class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final data = context.watch<FinanceCubit>().state;
    final subs = [...data.subscriptions]..sort((a, b) {
        if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
        return a.nextDueDate.compareTo(b.nextDueDate);
      });
    final monthly = SubscriptionScheduler.monthlyTotal(subs);

    return Scaffold(
      appBar: AppBar(title: Text(s.subscriptions)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'sub',
        onPressed: () => SubscriptionEditor.open(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.newSubscription),
      ),
      body: subs.isEmpty
          ? EmptyState(
              icon: Icons.autorenew_rounded,
              title: s.noSubscriptions,
              subtitle: s.noSubscriptionsHint,
              actionLabel: s.newSubscription,
              onAction: () => SubscriptionEditor.open(context),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              children: [
                AppCard(
                  gradient: const LinearGradient(
                    colors: AppColors.heroGradient,
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.autorenew_rounded,
                          color: Colors.white, size: 32),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.monthlyCost,
                                style: context.text.labelLarge?.copyWith(
                                    color: Colors.white70)),
                            Text(
                              fmt.money(monthly),
                              style: context.text.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Tag(s.autoLogged,
                          color: Colors.white, icon: Icons.bolt_rounded),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < subs.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FadeSlideIn(index: i, child: _SubTile(subs[i])),
                  ),
              ],
            ),
    );
  }
}

class _SubTile extends StatelessWidget {
  const _SubTile(this.sub);

  final Subscription sub;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final c = context.colors;
    final data = context.watch<FinanceCubit>().state;
    final cat = data.category(sub.categoryId);
    final days = Dates.daysBetween(DateTime.now(), sub.nextDueDate);
    return Opacity(
      opacity: sub.isActive ? 1 : 0.55,
      child: AppCard(
        onTap: () => SubscriptionEditor.open(context, sub: sub),
        child: Row(
          children: [
            CategoryBadge(cat),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sub.name, style: context.text.titleMedium),
                  Text(
                    sub.isActive
                        ? '${s.frequencyName(sub.frequency)} · ${s.nextPayment}: ${fmt.relativeDay(sub.nextDueDate)}'
                        : s.paused,
                    style: context.text.bodySmall?.copyWith(
                      color: sub.isActive && days <= 2
                          ? c.warning
                          : c.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(fmt.money(sub.amount),
                    style: context.text.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                Switch(
                  value: sub.isActive,
                  onChanged: (_) =>
                      context.read<FinanceCubit>().toggleSubscription(sub),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SubscriptionEditor extends StatefulWidget {
  const SubscriptionEditor({super.key, this.sub});

  final Subscription? sub;

  static Future<void> open(BuildContext context, {Subscription? sub}) =>
      showSheet(context, (_) => SubscriptionEditor(sub: sub));

  @override
  State<SubscriptionEditor> createState() => _SubscriptionEditorState();
}

class _SubscriptionEditorState extends State<SubscriptionEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late Frequency _frequency;
  late DateTime _next;
  late String _category;
  late String _wallet;
  late int _remind;

  @override
  void initState() {
    super.initState();
    final sub = widget.sub;
    _name = TextEditingController(text: sub?.name ?? '');
    _amount = TextEditingController(text: sub == null ? '' : amountToText(sub.amount));
    _note = TextEditingController(text: sub?.note ?? '');
    _frequency = sub?.frequency ?? Frequency.monthly;
    _next = sub?.nextDueDate ?? Dates.dateOnly(DateTime.now());
    _category = sub?.categoryId ?? 'subscriptions';
    _wallet = sub?.walletId ?? kDefaultWalletId;
    _remind = sub?.remindDaysBefore ?? 1;
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<FinanceCubit>();
    final old = widget.sub;
    final next = Dates.dateOnly(_next);
    // Keep the original billing day unless the user moved the date.
    final anchor = old != null && Dates.isSameDay(old.nextDueDate, next)
        ? old.anchorDay
        : next.day;
    cubit.saveSubscription(Subscription(
      id: old?.id ?? cubit.newSubscriptionId(),
      name: _name.text.trim(),
      amount: parseAmount(_amount.text)!,
      frequency: _frequency,
      nextDueDate: next,
      anchorDay: anchor,
      categoryId: _category,
      walletId: _wallet,
      isActive: old?.isActive ?? true,
      note: _note.text.trim(),
      remindDaysBefore: _remind,
    ));
    final s = context.s;
    Navigator.pop(context);
    context.toast(s.saved);
  }

  Future<void> _delete() async {
    final nav = Navigator.of(context);
    if (!await confirmDelete(context) || !mounted) return;
    context.read<FinanceCubit>().deleteSubscription(widget.sub!.id);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final wallets = context.watch<FinanceCubit>().state.wallets;
    return SheetForm(
      formKey: _form,
      title: widget.sub == null ? s.newSubscription : s.editSubscription,
      onSave: _save,
      onDelete: widget.sub == null ? null : _delete,
      children: [
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: s.name,
            hintText: 'Netflix, WE, Gym...',
            prefixIcon: const Icon(Icons.autorenew_rounded),
          ),
          validator: (v) => (v ?? '').trim().isEmpty ? s.required : null,
        ),
        gap12,
        AmountField(controller: _amount),
        FieldLabel(s.frequency),
        SegmentedButton<Frequency>(
          segments: [
            for (final f in Frequency.values)
              ButtonSegment(value: f, label: Text(s.frequencyName(f))),
          ],
          selected: {_frequency},
          onSelectionChanged: (v) => setState(() => _frequency = v.first),
        ),
        gap12,
        DateTile(
          label: s.nextPayment,
          date: _next,
          firstDate: DateTime.now().subtract(const Duration(days: 365)),
          onChanged: (d) => setState(() => _next = d ?? _next),
        ),
        FieldLabel(s.remindBefore),
        Wrap(
          spacing: 8,
          children: [
            for (final d in const [0, 1, 2, 3, 7])
              ChoiceChip(
                label: Text(s.remindDays(d)),
                selected: _remind == d,
                onSelected: (_) => setState(() => _remind = d),
              ),
          ],
        ),
        if (wallets.length > 1) ...[
          FieldLabel(s.wallet),
          WalletChips(
            selected: _wallet,
            onChanged: (id) => setState(() => _wallet = id),
          ),
        ],
        FieldLabel(s.category),
        CategoryGrid(
          type: TxType.expense,
          selected: {_category},
          onTap: (id) => setState(() => _category = id),
        ),
        gap12,
        TextFormField(
          controller: _note,
          decoration: InputDecoration(
            labelText: s.note,
            prefixIcon: const Icon(Icons.edit_note_rounded),
          ),
        ),
      ],
    );
  }
}
