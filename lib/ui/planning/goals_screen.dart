import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/theme/app_icons.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final goals = [...context.watch<FinanceCubit>().state.goals]
      ..sort((a, b) {
        if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
        return b.progress.compareTo(a.progress);
      });
    return Scaffold(
      appBar: AppBar(title: Text(s.goals)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'goal',
        onPressed: () => GoalEditor.open(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.newGoal),
      ),
      body: goals.isEmpty
          ? EmptyState(
              icon: Icons.flag_rounded,
              title: s.noGoals,
              subtitle: s.noGoalsHint,
              actionLabel: s.newGoal,
              onAction: () => GoalEditor.open(context),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 260,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 250,
              ),
              itemCount: goals.length,
              itemBuilder: (context, i) =>
                  FadeSlideIn(index: i, child: _GoalCard(goals[i])),
            ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard(this.goal);

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final c = context.colors;
    final color = Color(goal.colorValue);
    final monthly = goal.monthlyNeeded(DateTime.now());
    return AppCard(
      onTap: () => _GoalActions.open(context, goal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon: AppIcons.of(goal.iconKey), color: color, size: 40),
              const Spacer(),
              if (goal.isCompleted)
                const Icon(Icons.verified_rounded, color: AppColors.gold),
            ],
          ),
          const SizedBox(height: 10),
          Text(goal.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleMedium),
          const Spacer(),
          Center(
            child: SizedBox.square(
              dimension: 74,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: goal.progress),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => CircularProgressIndicator(
                      value: v,
                      strokeWidth: 8,
                      strokeCap: StrokeCap.round,
                      color: color,
                      backgroundColor: color.withValues(alpha: 0.14),
                    ),
                  ),
                  Center(
                    child: Text(fmt.percent(goal.progress),
                        style: context.text.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              s.spentOf(fmt.money(goal.saved), fmt.money(goal.target)),
              style: context.text.labelMedium,
            ),
          ),
          Text(
            goal.isCompleted
                ? s.goalCompleted
                : monthly != null
                    ? s.monthlyToReach(fmt.money(monthly))
                    : s.remainingAmount(fmt.money(goal.remaining)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelSmall?.copyWith(color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Deposit / withdraw / edit sheet.
class _GoalActions extends StatefulWidget {
  const _GoalActions(this.goal);

  final Goal goal;

  static Future<void> open(BuildContext context, Goal goal) =>
      showSheet(context, (_) => _GoalActions(goal));

  @override
  State<_GoalActions> createState() => _GoalActionsState();
}

class _GoalActionsState extends State<_GoalActions> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  bool _deposit = true;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final value = parseAmount(_amount.text)!;
    final goal = widget.goal;
    final delta = _deposit ? value : -value.clamp(0, goal.saved).toDouble();
    final cubit = context.read<FinanceCubit>();
    cubit.addToGoal(goal.id, delta);
    final s = context.s;
    Navigator.pop(context);
    final reached = !goal.isCompleted && goal.saved + delta >= goal.target;
    context.toast(reached ? s.goalCompleted : s.saved);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final goal = widget.goal;
    return SheetForm(
      formKey: _form,
      title: goal.name,
      onSave: _save,
      saveLabel: _deposit ? s.deposit : s.withdraw,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                s.spentOf(context.fmt.money(goal.saved),
                    context.fmt.money(goal.target)),
                style: context.text.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                final nav = Navigator.of(context);
                nav.pop();
                GoalEditor.open(nav.context, goal: goal);
              },
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: Text(s.edit),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ProgressBar(value: goal.progress, color: Color(goal.colorValue)),
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(
                value: true,
                label: Text(s.deposit),
                icon: const Icon(Icons.add_rounded)),
            ButtonSegment(
                value: false,
                label: Text(s.withdraw),
                icon: const Icon(Icons.remove_rounded)),
          ],
          selected: {_deposit},
          onSelectionChanged: (v) => setState(() => _deposit = v.first),
        ),
        gap12,
        AmountField(controller: _amount, autofocus: true),
      ],
    );
  }
}

class GoalEditor extends StatefulWidget {
  const GoalEditor({super.key, this.goal});

  final Goal? goal;

  static Future<void> open(BuildContext context, {Goal? goal}) =>
      showSheet(context, (_) => GoalEditor(goal: goal));

  @override
  State<GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<GoalEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _target;
  late final TextEditingController _saved;
  late String _icon;
  late int _color;
  DateTime? _deadline;

  @override
  void initState() {
    super.initState();
    final g = widget.goal;
    _name = TextEditingController(text: g?.name ?? '');
    _target = TextEditingController(text: g == null ? '' : amountToText(g.target));
    _saved = TextEditingController(text: g == null ? '' : amountToText(g.saved));
    _icon = g?.iconKey ?? 'phone';
    _color = g?.colorValue ?? AppColors.picker[10].toARGB32();
    _deadline = g?.deadline;
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _saved.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<FinanceCubit>();
    cubit.saveGoal(Goal(
      id: widget.goal?.id ?? cubit.newGoalId(),
      name: _name.text.trim(),
      target: parseAmount(_target.text)!,
      saved: parseAmount(_saved.text) ?? 0,
      iconKey: _icon,
      colorValue: _color,
      deadline: _deadline,
    ));
    final s = context.s;
    Navigator.pop(context);
    context.toast(s.saved);
  }

  Future<void> _delete() async {
    final nav = Navigator.of(context);
    if (!await confirmDelete(context) || !mounted) return;
    context.read<FinanceCubit>().deleteGoal(widget.goal!.id);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SheetForm(
      formKey: _form,
      title: widget.goal == null ? s.newGoal : s.editGoal,
      onSave: _save,
      onDelete: widget.goal == null ? null : _delete,
      children: [
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: s.name,
            prefixIcon: Icon(AppIcons.of(_icon), color: Color(_color)),
          ),
          validator: (v) => (v ?? '').trim().isEmpty ? s.required : null,
        ),
        gap12,
        AmountField(controller: _target, label: s.targetAmount),
        gap12,
        AmountField(
          controller: _saved,
          label: s.savedSoFar,
          allowZero: true,
          optional: true,
        ),
        gap12,
        DateTile(
          label: '${s.deadline} (${s.optional})',
          date: _deadline,
          firstDate: DateTime.now(),
          clearable: true,
          onChanged: (d) => setState(() => _deadline = d),
        ),
        FieldLabel(s.color),
        ColorPickerRow(
          selected: _color,
          onChanged: (v) => setState(() => _color = v),
        ),
        FieldLabel(s.icon),
        IconPickerGrid(
          selected: _icon,
          color: Color(_color),
          onChanged: (k) => setState(() => _icon = k),
        ),
      ],
    );
  }
}
