import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/theme/app_icons.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/domain/analytics.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final data = context.watch<FinanceCubit>().state;
    final now = DateTime.now();
    final progress = data.budgets
        .map((b) => Analytics.budgetProgress(b, data.transactions, now))
        .toList()
      ..sort((a, b) {
        // Active first, then most used.
        final aa = a.budget.isActiveAt(now) ? 0 : 1;
        final bb = b.budget.isActiveAt(now) ? 0 : 1;
        return aa != bb ? aa.compareTo(bb) : b.ratio.compareTo(a.ratio);
      });

    return Scaffold(
      appBar: AppBar(title: Text(s.budgets)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'budget',
        onPressed: () => BudgetEditor.open(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.newBudget),
      ),
      body: progress.isEmpty
          ? ListView(
              children: [
                EmptyState(
                  icon: Icons.savings_rounded,
                  title: s.noBudgets,
                  subtitle: s.noBudgetsHint,
                ),
                _Templates(),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              children: [
                for (var i = 0; i < progress.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FadeSlideIn(
                      index: i,
                      child: _BudgetCard(progress[i], now: now),
                    ),
                  ),
                _Templates(),
              ],
            ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard(this.p, {required this.now});

  final BudgetProgress p;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final c = context.colors;
    final b = p.budget;
    final data = context.watch<FinanceCubit>().state;
    final ar = context.isArabic;
    final finished = b.isFinishedAt(now);
    final notStarted = !b.isMonthly && now.isBefore(b.window(now).$1);
    final scope = b.coversAllCategories
        ? s.allExpenses
        : b.categoryIds.map((id) => data.category(id).name(ar)).join('، ');
    final period = b.isMonthly
        ? '${s.monthlyBudget} · ${fmt.monthYear(now)}'
        : '${fmt.shortDate(b.start!)} – ${fmt.shortDate(b.end!)}';

    return AppCard(
      onTap: () => BudgetEditor.open(context, budget: b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon: AppIcons.of(b.iconKey), color: c.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.name, style: context.text.titleMedium),
                    Text(
                      scope,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall
                          ?.copyWith(color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (finished)
                Tag(s.finished, color: c.onSurfaceVariant)
              else if (notStarted)
                Tag(s.upcoming, color: c.primary)
              else if (p.isOver)
                Tag(s.overBy(fmt.money(-p.remaining)), color: c.expense)
              else if (p.isNearLimit)
                Tag(fmt.percent(p.ratio), color: c.warning),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: fmt.money(p.spent),
                      style: context.text.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    TextSpan(
                      text: '  / ${fmt.money(b.amount)}',
                      style: context.text.bodyMedium
                          ?.copyWith(color: c.onSurfaceVariant),
                    ),
                  ]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ProgressBar(value: p.ratio, height: 10),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(period,
                    style: context.text.labelMedium
                        ?.copyWith(color: c.onSurfaceVariant)),
              ),
              if (!finished && !p.isOver && p.daysLeft > 0)
                Text(
                  s.perDayAllowance(fmt.money(p.dailyAllowance)),
                  style: context.text.labelMedium?.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Templates extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final now = DateTime.now();
    final templates = [
      (s.ramadan, 'moon', 30),
      (s.eid, 'celebration', 5),
      (s.backToSchool, 'education', 30),
      (s.summerTrip, 'travel', 10),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(s.templates),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (name, icon, days) in templates)
              ActionChip(
                avatar: Icon(AppIcons.of(icon), size: 18),
                label: Text(name),
                onPressed: () => BudgetEditor.open(
                  context,
                  template: Budget(
                    id: '',
                    name: name,
                    amount: 0,
                    iconKey: icon,
                    start: DateTime(now.year, now.month, now.day),
                    end: DateTime(now.year, now.month, now.day + days - 1),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class BudgetEditor extends StatefulWidget {
  const BudgetEditor({super.key, this.budget, this.template});

  final Budget? budget;
  final Budget? template;

  static Future<void> open(
    BuildContext context, {
    Budget? budget,
    Budget? template,
  }) =>
      showSheet(
        context,
        (_) => BudgetEditor(budget: budget, template: template),
      );

  @override
  State<BudgetEditor> createState() => _BudgetEditorState();
}

class _BudgetEditorState extends State<BudgetEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late bool _monthly;
  late DateTime _start;
  late DateTime _end;
  late Set<String> _categories;
  late String _icon;

  @override
  void initState() {
    super.initState();
    final b = widget.budget ?? widget.template;
    final now = DateTime.now();
    _name = TextEditingController(text: b?.name ?? '');
    _amount = TextEditingController(
        text: b == null || b.amount == 0 ? '' : amountToText(b.amount));
    _monthly = b?.isMonthly ?? true;
    _start = b?.start ?? DateTime(now.year, now.month, now.day);
    _end = b?.end ?? _start.add(const Duration(days: 29));
    _categories = {...?b?.categoryIds};
    _icon = b?.iconKey ?? 'target';
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<FinanceCubit>();
    final s = context.s;
    final end = _end.isBefore(_start) ? _start : _end;
    cubit.saveBudget(Budget(
      id: widget.budget?.id ?? cubit.newBudgetId(),
      name: _name.text.trim(),
      amount: parseAmount(_amount.text)!,
      categoryIds: _categories.toList(),
      start: _monthly ? null : _start,
      end: _monthly ? null : end,
      iconKey: _icon,
    ));
    Navigator.pop(context);
    context.toast(s.saved);
  }

  Future<void> _delete() async {
    final nav = Navigator.of(context);
    if (!await confirmDelete(context) || !mounted) return;
    context.read<FinanceCubit>().deleteBudget(widget.budget!.id);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SheetForm(
      formKey: _form,
      title: widget.budget == null ? s.newBudget : s.editBudget,
      onSave: _save,
      onDelete: widget.budget == null ? null : _delete,
      children: [
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: s.name,
            prefixIcon: Icon(AppIcons.of(_icon)),
          ),
          validator: (v) => (v ?? '').trim().isEmpty ? s.required : null,
        ),
        gap12,
        AmountField(controller: _amount, label: s.budgetLimit),
        FieldLabel(s.frequency),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: true, label: Text(s.monthlyBudget)),
            ButtonSegment(value: false, label: Text(s.occasionBudget)),
          ],
          selected: {_monthly},
          onSelectionChanged: (v) => setState(() => _monthly = v.first),
        ),
        if (!_monthly) ...[
          gap12,
          Row(
            children: [
              Expanded(
                child: DateTile(
                  label: s.startDate,
                  date: _start,
                  onChanged: (d) => setState(() => _start = d ?? _start),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DateTile(
                  label: s.endDate,
                  date: _end,
                  firstDate: _start,
                  onChanged: (d) => setState(() => _end = d ?? _end),
                ),
              ),
            ],
          ),
        ],
        FieldLabel(
          s.categories,
          trailing: _categories.isEmpty
              ? Tag(s.allExpenses, color: context.colors.primary)
              : TextButton(
                  onPressed: () => setState(_categories.clear),
                  child: Text(s.allExpenses),
                ),
        ),
        Text(s.budgetCategoriesHint,
            style: context.text.bodySmall
                ?.copyWith(color: context.colors.onSurfaceVariant)),
        const SizedBox(height: 8),
        CategoryGrid(
          type: TxType.expense,
          selected: _categories,
          onTap: (id) => setState(() {
            if (!_categories.remove(id)) _categories.add(id);
          }),
        ),
        FieldLabel(s.icon),
        IconPickerGrid(
          selected: _icon,
          color: context.colors.primary,
          onChanged: (k) => setState(() => _icon = k),
        ),
      ],
    );
  }
}
