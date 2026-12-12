import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';

class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final c = context.colors;
    final debts = context.watch<FinanceCubit>().state.debts;
    final now = DateTime.now();
    final owedToMe = debts
        .where((d) => d.direction == DebtDirection.lent && !d.isSettled)
        .fold(0.0, (a, d) => a + d.remaining);
    final iOwe = debts
        .where((d) => d.direction == DebtDirection.borrowed && !d.isSettled)
        .fold(0.0, (a, d) => a + d.remaining);
    final sorted = [...debts]..sort((a, b) {
        if (a.isSettled != b.isSettled) return a.isSettled ? 1 : -1;
        final ad = a.dueDate ?? DateTime(9999);
        final bd = b.dueDate ?? DateTime(9999);
        return ad.compareTo(bd);
      });

    return Scaffold(
      appBar: AppBar(title: Text(s.debts)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'debt',
        onPressed: () => DebtEditor.open(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.newDebt),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryTile(
                  label: s.owedToMe,
                  value: fmt.money(owedToMe),
                  color: c.income,
                  icon: Icons.call_received_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryTile(
                  label: s.iOwe,
                  value: fmt.money(iOwe),
                  color: c.expense,
                  icon: Icons.call_made_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (sorted.isEmpty)
            EmptyState(
              icon: Icons.handshake_rounded,
              title: s.noDebts,
              subtitle: s.noDebtsHint,
            )
          else
            for (var i = 0; i < sorted.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FadeSlideIn(
                  index: i,
                  child: _DebtCard(sorted[i], now: now),
                ),
              ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon: icon, color: color, size: 36),
          const SizedBox(height: 10),
          Text(label,
              style: context.text.labelMedium
                  ?.copyWith(color: context.colors.onSurfaceVariant)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value,
                style: context.text.titleLarge
                    ?.copyWith(color: color, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class _DebtCard extends StatelessWidget {
  const _DebtCard(this.debt, {required this.now});

  final Debt debt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final c = context.colors;
    final lent = debt.direction == DebtDirection.lent;
    final color = lent ? c.income : c.expense;
    return Opacity(
      opacity: debt.isSettled ? 0.6 : 1,
      child: AppCard(
        onTap: () => _DebtActions.open(context, debt),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.14),
                  child: Text(
                    debt.person.isEmpty
                        ? '?'
                        : debt.person.characters.first.toUpperCase(),
                    style: TextStyle(color: color, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(debt.person, style: context.text.titleMedium),
                      Text(
                        lent ? s.iLent : s.iBorrowed,
                        style: context.text.bodySmall
                            ?.copyWith(color: c.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      fmt.money(debt.remaining),
                      style: context.text.titleMedium
                          ?.copyWith(color: color, fontWeight: FontWeight.w800),
                    ),
                    if (debt.isSettled)
                      Tag(s.settled, color: c.income,
                          icon: Icons.check_circle_rounded)
                    else if (debt.isOverdue(now))
                      Tag(s.overdue, color: c.expense)
                    else if (debt.dueDate != null)
                      Text(
                        fmt.relativeDay(debt.dueDate!, now: now),
                        style: context.text.labelSmall
                            ?.copyWith(color: c.onSurfaceVariant),
                      ),
                  ],
                ),
              ],
            ),
            if (debt.paid > 0 && !debt.isSettled) ...[
              const SizedBox(height: 12),
              ProgressBar(value: debt.progress, color: color, semantic: false),
              const SizedBox(height: 6),
              Text(
                s.paidOf(fmt.money(debt.paid), fmt.money(debt.amount)),
                style: context.text.labelSmall
                    ?.copyWith(color: c.onSurfaceVariant),
              ),
            ],
            if (debt.note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(debt.note,
                  style: context.text.bodySmall
                      ?.copyWith(color: c.onSurfaceVariant)),
            ],
          ],
        ),
      ),
    );
  }
}

class _DebtActions extends StatefulWidget {
  const _DebtActions(this.debt);

  final Debt debt;

  static Future<void> open(BuildContext context, Debt debt) =>
      showSheet(context, (_) => _DebtActions(debt));

  @override
  State<_DebtActions> createState() => _DebtActionsState();
}

class _DebtActionsState extends State<_DebtActions> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _amount =
      TextEditingController(text: amountToText(widget.debt.remaining));

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _pay() {
    if (!_form.currentState!.validate()) return;
    final v = parseAmount(_amount.text)!;
    final debt = widget.debt;
    final applied = v.clamp(0, debt.remaining).toDouble();
    context.read<FinanceCubit>().addDebtPayment(debt.id, applied);
    final s = context.s;
    Navigator.pop(context);
    context.toast(applied >= debt.remaining ? s.settled : s.saved);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final debt = widget.debt;
    return SheetForm(
      formKey: _form,
      title: debt.person,
      onSave: debt.isSettled ? () => Navigator.pop(context) : _pay,
      saveLabel: debt.isSettled ? s.close : s.recordPayment,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                s.paidOf(context.fmt.money(debt.paid),
                    context.fmt.money(debt.amount)),
                style: context.text.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                final nav = Navigator.of(context);
                nav.pop();
                DebtEditor.open(nav.context, debt: debt);
              },
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: Text(s.edit),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ProgressBar(value: debt.progress, semantic: false),
        if (!debt.isSettled) ...[
          const SizedBox(height: 16),
          AmountField(controller: _amount, autofocus: true),
        ],
      ],
    );
  }
}

class DebtEditor extends StatefulWidget {
  const DebtEditor({super.key, this.debt});

  final Debt? debt;

  static Future<void> open(BuildContext context, {Debt? debt}) =>
      showSheet(context, (_) => DebtEditor(debt: debt));

  @override
  State<DebtEditor> createState() => _DebtEditorState();
}

class _DebtEditorState extends State<DebtEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _person;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late DebtDirection _direction;
  DateTime? _due;

  @override
  void initState() {
    super.initState();
    final d = widget.debt;
    _person = TextEditingController(text: d?.person ?? '');
    _amount = TextEditingController(text: d == null ? '' : amountToText(d.amount));
    _note = TextEditingController(text: d?.note ?? '');
    _direction = d?.direction ?? DebtDirection.lent;
    _due = d?.dueDate;
  }

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<FinanceCubit>();
    final old = widget.debt;
    cubit.saveDebt(Debt(
      id: old?.id ?? cubit.newDebtId(),
      person: _person.text.trim(),
      amount: parseAmount(_amount.text)!,
      paid: old?.paid ?? 0,
      direction: _direction,
      createdAt: old?.createdAt ?? DateTime.now(),
      dueDate: _due,
      note: _note.text.trim(),
    ));
    final s = context.s;
    Navigator.pop(context);
    context.toast(s.saved);
  }

  Future<void> _delete() async {
    final nav = Navigator.of(context);
    if (!await confirmDelete(context) || !mounted) return;
    context.read<FinanceCubit>().deleteDebt(widget.debt!.id);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SheetForm(
      formKey: _form,
      title: widget.debt == null ? s.newDebt : s.editDebt,
      onSave: _save,
      onDelete: widget.debt == null ? null : _delete,
      children: [
        SegmentedButton<DebtDirection>(
          segments: [
            ButtonSegment(
              value: DebtDirection.lent,
              label: Text(s.iLent),
              icon: const Icon(Icons.call_made_rounded),
            ),
            ButtonSegment(
              value: DebtDirection.borrowed,
              label: Text(s.iBorrowed),
              icon: const Icon(Icons.call_received_rounded),
            ),
          ],
          selected: {_direction},
          onSelectionChanged: (v) => setState(() => _direction = v.first),
        ),
        gap12,
        TextFormField(
          controller: _person,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: s.person,
            prefixIcon: const Icon(Icons.person_outline_rounded),
          ),
          validator: (v) => (v ?? '').trim().isEmpty ? s.required : null,
        ),
        gap12,
        AmountField(controller: _amount),
        gap12,
        DateTile(
          label: '${s.dueDate} (${s.optional})',
          date: _due,
          clearable: true,
          icon: Icons.event_available_rounded,
          onChanged: (d) => setState(() => _due = d),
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
