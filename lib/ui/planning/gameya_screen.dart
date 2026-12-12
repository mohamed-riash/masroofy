import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';

class GameyaScreen extends StatelessWidget {
  const GameyaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final gameyas = context.watch<FinanceCubit>().state.gameyas;
    return Scaffold(
      appBar: AppBar(title: Text(s.gameyas)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'gameya',
        onPressed: () => GameyaEditor.open(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.newGameya),
      ),
      body: gameyas.isEmpty
          ? EmptyState(
              icon: Icons.groups_rounded,
              title: s.noGameyas,
              subtitle: '${s.noGameyasHint}\n\n${s.gameyaExplain}',
              actionLabel: s.newGameya,
              onAction: () => GameyaEditor.open(context),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              itemCount: gameyas.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) =>
                  FadeSlideIn(index: i, child: _GameyaCard(gameyas[i])),
            ),
    );
  }
}

class _GameyaCard extends StatelessWidget {
  const _GameyaCard(this.g);

  final Gameya g;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final c = context.colors;
    final now = DateTime.now();
    final current = g.currentRound(now);
    final unpaid = g.unpaidDueRounds(now);
    final payoutReached = !now.isBefore(g.payoutDate);
    final cubit = context.read<FinanceCubit>();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(icon: Icons.groups_rounded, color: Color(0xFF0EA5E9)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.name, style: context.text.titleMedium),
                    Text(
                      current < 1
                          ? '${s.firstMonth}: ${fmt.monthYear(g.startDate)}'
                          : s.roundOf(current.clamp(1, g.members), g.members),
                      style: context.text.bodySmall
                          ?.copyWith(color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: s.edit,
                onPressed: () => GameyaEditor.open(context, gameya: g),
                icon: const Icon(Icons.edit_rounded),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Metric(label: s.monthlyInstallment, value: fmt.money(g.monthlyAmount)),
              _Metric(label: s.payout, value: fmt.money(g.payout), color: AppColors.goldDark),
              _Metric(
                label: s.payoutDate,
                value: fmt.monthYear(g.payoutDate),
                color: c.primary,
              ),
            ],
          ),
          const SizedBox(height: 14),
          ProgressBar(value: g.progress, semantic: false),
          const SizedBox(height: 6),
          Text(
            unpaid.isEmpty ? s.allPaid : s.unpaidInstallments(unpaid.length),
            style: context.text.labelMedium?.copyWith(
              color: unpaid.isEmpty ? c.income : c.warning,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          // Rounds: tap to toggle paid. The gold ring is my turn.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var r = 1; r <= g.members; r++)
                _RoundDot(
                  round: r,
                  paid: g.paidRounds.contains(r),
                  mine: r == g.myTurn,
                  due: r <= current,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    cubit.setGameyaRoundPaid(g.id, r, !g.paidRounds.contains(r));
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              if (g.nextRoundToPay() != null)
                Expanded(
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
                    onPressed: () => cubit.setGameyaRoundPaid(
                        g.id, g.nextRoundToPay()!, true),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                        '${s.markPaid} (${g.nextRoundToPay()})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                ),
              if (g.nextRoundToPay() != null && payoutReached)
                const SizedBox(width: 10),
              if (payoutReached)
                Expanded(
                  child: g.received
                      ? Center(
                          child: Tag(s.received,
                              color: c.income, icon: Icons.verified_rounded),
                        )
                      : FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 46),
                            backgroundColor: AppColors.gold,
                            foregroundColor: const Color(0xFF2B1D00),
                          ),
                          onPressed: () => cubit.setGameyaReceived(g.id, true),
                          icon: const Icon(Icons.payments_rounded),
                          label: Text(s.markReceived),
                        ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall
                  ?.copyWith(color: context.colors.onSurfaceVariant)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value,
                style: context.text.titleSmall
                    ?.copyWith(color: color, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class _RoundDot extends StatelessWidget {
  const _RoundDot({
    required this.round,
    required this.paid,
    required this.mine,
    required this.due,
    required this.onTap,
  });

  final int round;
  final bool paid;
  final bool mine;
  final bool due;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = paid
        ? c.primary
        : due
            ? c.warning.withValues(alpha: 0.18)
            : c.surfaceContainerHigh;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: mine ? Border.all(color: AppColors.gold, width: 3) : null,
        ),
        child: Center(
          child: paid
              ? Icon(Icons.check_rounded, size: 18, color: c.onPrimary)
              : Text(
                  '$round',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: due ? c.warning : c.onSurfaceVariant,
                  ),
                ),
        ),
      ),
    );
  }
}

class GameyaEditor extends StatefulWidget {
  const GameyaEditor({super.key, this.gameya});

  final Gameya? gameya;

  static Future<void> open(BuildContext context, {Gameya? gameya}) =>
      showSheet(context, (_) => GameyaEditor(gameya: gameya));

  @override
  State<GameyaEditor> createState() => _GameyaEditorState();
}

class _GameyaEditorState extends State<GameyaEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late int _members;
  late int _turn;
  late DateTime _start;

  @override
  void initState() {
    super.initState();
    final g = widget.gameya;
    final now = DateTime.now();
    _name = TextEditingController(text: g?.name ?? '');
    _amount = TextEditingController(
        text: g == null ? '' : amountToText(g.monthlyAmount))
      ..addListener(() => setState(() {}));
    _members = g?.members ?? 10;
    _turn = g?.myTurn ?? 1;
    _start = g?.startDate ?? DateTime(now.year, now.month, now.day);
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
    final old = widget.gameya;
    cubit.saveGameya(Gameya(
      id: old?.id ?? cubit.newGameyaId(),
      name: _name.text.trim(),
      monthlyAmount: parseAmount(_amount.text)!,
      members: _members,
      myTurn: _turn.clamp(1, _members),
      startDate: _start,
      paidRounds:
          (old?.paidRounds ?? const []).where((r) => r <= _members).toList(),
      received: old?.received ?? false,
    ));
    final s = context.s;
    Navigator.pop(context);
    context.toast(s.saved);
  }

  Future<void> _delete() async {
    final nav = Navigator.of(context);
    if (!await confirmDelete(context) || !mounted) return;
    context.read<FinanceCubit>().deleteGameya(widget.gameya!.id);
    nav.pop();
  }

  Widget _stepper(String label, int value, int min, int max, ValueChanged<int> onChanged) {
    return Row(
      children: [
        Expanded(child: Text(label, style: context.text.titleSmall)),
        IconButton.filledTonal(
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        SizedBox(
          width: 44,
          child: Text('$value',
              textAlign: TextAlign.center, style: context.text.titleMedium),
        ),
        IconButton.filledTonal(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final amount = parseAmount(_amount.text) ?? 0;
    return SheetForm(
      formKey: _form,
      title: widget.gameya == null ? s.newGameya : s.edit,
      onSave: _save,
      onDelete: widget.gameya == null ? null : _delete,
      children: [
        Text(s.gameyaExplain,
            style: context.text.bodySmall
                ?.copyWith(color: context.colors.onSurfaceVariant)),
        gap12,
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: s.name,
            prefixIcon: const Icon(Icons.groups_rounded),
          ),
          validator: (v) => (v ?? '').trim().isEmpty ? s.required : null,
        ),
        gap12,
        AmountField(controller: _amount, label: s.monthlyInstallment),
        gap12,
        _stepper(s.membersCount, _members, 2, 60, (v) => setState(() {
              _members = v;
              if (_turn > v) _turn = v;
            })),
        const SizedBox(height: 8),
        _stepper(s.myTurn, _turn, 1, _members, (v) => setState(() => _turn = v)),
        gap12,
        DateTile(
          label: s.firstMonth,
          date: _start,
          onChanged: (d) => setState(() => _start = d ?? _start),
        ),
        const SizedBox(height: 14),
        AppCard(
          color: context.colors.surfaceContainerHigh,
          child: Row(
            children: [
              const Icon(Icons.payments_rounded, color: AppColors.goldDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${s.payout}: ${context.fmt.money(amount * _members, ignoreHidden: true)}',
                  style: context.text.titleSmall,
                ),
              ),
              Text(
                context.fmt.monthYear(
                    DateTime(_start.year, _start.month + _turn - 1)),
                style: context.text.labelLarge
                    ?.copyWith(color: context.colors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
