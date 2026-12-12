import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masroofy/core/theme/app_colors.dart';
import 'package:masroofy/core/ui.dart';
import 'package:masroofy/core/utils/dates.dart';
import 'package:masroofy/data/defaults/default_categories.dart';
import 'package:masroofy/data/models/models.dart';
import 'package:masroofy/domain/calculator.dart';
import 'package:masroofy/domain/money.dart';
import 'package:masroofy/logic/finance/finance_cubit.dart';
import 'package:masroofy/ui/common/app_scope.dart';
import 'package:masroofy/ui/common/form_widgets.dart';
import 'package:masroofy/ui/common/widgets.dart';

/// Full-screen add / edit transaction with a calculator keypad.
class TransactionEditor extends StatefulWidget {
  const TransactionEditor({super.key, this.initial, this.isNew = true});

  /// Existing transaction (edit) or a pre-filled draft (smart add).
  final Txn? initial;
  final bool isNew;

  static Future<void> open(
    BuildContext context, {
    Txn? initial,
    TxType? type,
  }) {
    final isNew = initial == null ||
        !context
            .read<FinanceCubit>()
            .state
            .transactions
            .any((t) => t.id == initial.id);
    final draft = initial ??
        (type == null
            ? null
            : Txn(
                id: '',
                amount: 0,
                type: type,
                categoryId: DefaultCategories.fallbackFor(type),
                walletId: kDefaultWalletId,
                date: DateTime.now(),
              ));
    return Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => TransactionEditor(initial: draft, isNew: isNew),
    ));
  }

  @override
  State<TransactionEditor> createState() => _TransactionEditorState();
}

class _TransactionEditorState extends State<TransactionEditor> {
  late TxType _type;
  late String _expr;
  String? _categoryId;
  late String _walletId;
  String? _toWalletId;
  late DateTime _date;
  late final TextEditingController _note;
  late final TxSource _source;
  final _noteFocus = FocusNode();

  /// Set while the "maximum amount" hint is showing under the amount. Shown
  /// in place rather than as a snackbar, which would cover the save key.
  bool _limitHit = false;
  Timer? _limitTimer;

  @override
  void initState() {
    super.initState();
    final t = widget.initial;
    _type = t?.type ?? TxType.expense;
    _expr = (t == null || t.amount == 0) ? '' : amountToText(t.amount);
    // Drafts arrive with the "other" fallback; leave it unselected so the
    // user picks a real category. Existing transactions keep theirs.
    _categoryId = t == null ||
            (widget.isNew &&
                t.categoryId == DefaultCategories.fallbackFor(t.type))
        ? null
        : t.categoryId;
    _walletId = t?.walletId ?? kDefaultWalletId;
    _toWalletId = t?.toWalletId;
    _date = t?.date ?? DateTime.now();
    _note = TextEditingController(text: t?.note ?? '');
    _source = t?.source ?? TxSource.manual;
    _noteFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _limitTimer?.cancel();
    _note.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  double? get _amount => Calculator.evaluate(_expr);

  Color _typeColor(ColorScheme c) => switch (_type) {
        TxType.expense => c.expense,
        TxType.income => c.income,
        TxType.transfer => c.transfer,
      };

  void _press(String key) {
    if (Calculator.exceedsLimit(_expr, key)) {
      HapticFeedback.heavyImpact();
      _limitTimer?.cancel();
      _limitTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _limitHit = false);
      });
      setState(() => _limitHit = true);
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _expr = Calculator.press(_expr, key);
      if (key == '⌫') _limitHit = false;
    });
  }

  void _setType(TxType type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      _categoryId = null;
      if (type == TxType.transfer) {
        final wallets = context.read<FinanceCubit>().state.wallets;
        final other = wallets.where((w) => w.id != _walletId);
        _toWalletId = other.isEmpty ? null : other.first.id;
      }
    });
  }

  void _save() {
    final s = context.s;
    final amount = _amount;
    if (amount == null || amount <= 0) {
      context.toast(s.invalidAmount, error: true);
      return;
    }
    if (_type == TxType.transfer &&
        (_toWalletId == null || _toWalletId == _walletId)) {
      context.toast(s.sameWalletError, error: true);
      return;
    }
    final cubit = context.read<FinanceCubit>();
    final id = (widget.initial?.id.isNotEmpty ?? false)
        ? widget.initial!.id
        : cubit.newTransactionId();
    final txn = Txn(
      id: id,
      amount: amount,
      type: _type,
      categoryId: _type == TxType.transfer
          ? 'transfer'
          : (_categoryId ?? DefaultCategories.fallbackFor(_type)),
      walletId: _walletId,
      toWalletId: _type == TxType.transfer ? _toWalletId : null,
      date: _date,
      note: _note.text.trim(),
      source: _source,
    );
    final alert = cubit.saveTransaction(txn);
    HapticFeedback.mediumImpact();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(alert == null
          ? s.transactionSaved
          : s.budgetAlertAfterSave(alert.budget.name, alert.percent)),
      backgroundColor: alert == null ? null : AppColors.warning,
    ));
  }

  Future<void> _delete() async {
    final t = widget.initial;
    if (t == null) return;
    final ok = await confirmDelete(context);
    if (!ok || !mounted) return;
    context.read<FinanceCubit>().deleteTransaction(t.id);
    context.toast(context.s.transactionDeleted);
    Navigator.of(context).pop();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _date = DateTime(
            picked.year,
            picked.month,
            picked.day,
            _date.hour,
            _date.minute,
          ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final c = context.colors;
    final color = _typeColor(c);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final today = Dates.dateOnly(DateTime.now());
    final isToday = Dates.isSameDay(_date, today);
    final isYesterday =
        Dates.isSameDay(_date, today.subtract(const Duration(days: 1)));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(widget.isNew ? s.newTransaction : s.editTransaction),
        actions: [
          if (!widget.isNew)
            IconButton(
              tooltip: s.delete,
              onPressed: _delete,
              icon: Icon(Icons.delete_outline_rounded, color: c.error),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<TxType>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                    value: TxType.expense,
                    label: Text(s.expense),
                    icon: const Icon(Icons.arrow_upward_rounded)),
                ButtonSegment(
                    value: TxType.income,
                    label: Text(s.income),
                    icon: const Icon(Icons.arrow_downward_rounded)),
                ButtonSegment(
                    value: TxType.transfer,
                    label: Text(s.transfer),
                    icon: const Icon(Icons.swap_horiz_rounded)),
              ],
              selected: {_type},
              onSelectionChanged: (v) => _setType(v.first),
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) =>
                    states.contains(WidgetState.selected)
                        ? color.withValues(alpha: 0.16)
                        : null),
                foregroundColor: WidgetStateProperty.resolveWith((states) =>
                    states.contains(WidgetState.selected) ? color : null),
              ),
            ),
          ),
          _AmountDisplay(
            expr: _expr,
            amount: _amount,
            color: color,
            limitHint: _limitHit
                ? context.s.amountTooLarge(
                    context.fmt.money(Money.max, ignoreHidden: true))
                : null,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              children: [
                if (_type == TxType.transfer) ...[
                  FieldLabel(s.fromWallet),
                  WalletChips(
                    selected: _walletId,
                    onChanged: (id) => setState(() {
                      _walletId = id;
                      if (_toWalletId == id) _toWalletId = null;
                    }),
                  ),
                  FieldLabel(s.toWallet),
                  WalletChips(
                    selected: _toWalletId,
                    exclude: _walletId,
                    onChanged: (id) => setState(() => _toWalletId = id),
                  ),
                ] else ...[
                  FieldLabel(s.category),
                  CategoryGrid(
                    type: _type,
                    selected: {?_categoryId},
                    onTap: (id) => setState(() => _categoryId = id),
                  ),
                  if (context.watch<FinanceCubit>().state.wallets.length > 1) ...[
                    FieldLabel(s.wallet),
                    WalletChips(
                      selected: _walletId,
                      onChanged: (id) => setState(() => _walletId = id),
                    ),
                  ],
                ],
                FieldLabel(s.date),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(s.today),
                      selected: isToday,
                      onSelected: (_) => setState(() => _date = DateTime.now()),
                    ),
                    ChoiceChip(
                      label: Text(s.yesterday),
                      selected: isYesterday,
                      onSelected: (_) => setState(() => _date =
                          DateTime.now().subtract(const Duration(days: 1))),
                    ),
                    ChoiceChip(
                      avatar: const Icon(Icons.calendar_month_rounded, size: 18),
                      label: Text(isToday || isYesterday
                          ? s.date
                          : context.fmt.fullDate(_date)),
                      selected: !isToday && !isYesterday,
                      onSelected: (_) => _pickDate(),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _note,
                  focusNode: _noteFocus,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 120,
                  decoration: InputDecoration(
                    hintText: s.noteHint,
                    prefixIcon: const Icon(Icons.edit_note_rounded),
                    counterText: '',
                  ),
                ),
              ],
            ),
          ),
          if (!keyboardOpen)
            _Keypad(
              onKey: _press,
              onSave: _save,
              accent: color,
              canSave: (_amount ?? 0) > 0,
            )
          else
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: FilledButton(
                  onPressed: () => _noteFocus.unfocus(),
                  child: Text(s.done),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AmountDisplay extends StatelessWidget {
  const _AmountDisplay({
    required this.expr,
    required this.amount,
    required this.color,
    this.limitHint,
  });

  final String expr;
  final double? amount;
  final Color color;

  /// Shown under the amount when a key was refused for exceeding the limit.
  final String? limitHint;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final showExpr = Calculator.hasOperator(expr);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      child: Column(
        children: [
          // The expression line doubles as the place for the limit hint, so
          // the layout never jumps.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: FittedBox(
              key: ValueKey(limitHint ?? (showExpr ? expr : '')),
              fit: BoxFit.scaleDown,
              child: limitHint != null
                  ? Text(
                      limitHint!,
                      maxLines: 1,
                      style: context.text.titleMedium?.copyWith(
                        color: context.colors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : Text(
                      showExpr ? expr : ' ',
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      style: context.text.titleMedium
                          ?.copyWith(color: context.colors.onSurfaceVariant),
                    ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              fmt.money(amount ?? 0, ignoreHidden: true),
              style: context.text.displaySmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: (amount ?? 0) > 0 ? color : context.colors.outline,
                letterSpacing: -1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onKey,
    required this.onSave,
    required this.accent,
    required this.canSave,
  });

  final ValueChanged<String> onKey;
  final VoidCallback onSave;
  final Color accent;
  final bool canSave;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const rows = [
      ['7', '8', '9', '⌫'],
      ['4', '5', '6', Calculator.minus],
      ['1', '2', '3', Calculator.plus],
      ['.', '0', Calculator.times, 'save'],
    ];
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: SafeArea(
        top: false,
        child: Directionality(
          // Keypads read left-to-right in every language.
          textDirection: TextDirection.ltr,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final row in rows)
                Row(
                  children: [
                    for (final key in row)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: key == 'save'
                              ? _SaveKey(
                                  key: const ValueKey('keypad-save'),
                                  color: accent,
                                  enabled: canSave,
                                  onTap: onSave,
                                )
                              : _Key(
                                  key: ValueKey('keypad-$key'),
                                  label: key,
                                  onTap: () => onKey(key),
                                  isOp: !RegExp(r'^[0-9.]$').hasMatch(key),
                                ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    super.key,
    required this.label,
    required this.onTap,
    required this.isOp,
  });

  final String label;
  final VoidCallback onTap;
  final bool isOp;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: isOp ? c.surfaceContainerHigh : c.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        onLongPress: label == '⌫' ? () => onTap() : null,
        child: SizedBox(
          height: 58,
          child: Center(
            child: label == '⌫'
                ? const Icon(Icons.backspace_outlined)
                : Text(
                    label,
                    style: context.text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isOp ? c.primary : c.onSurface,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _SaveKey extends StatelessWidget {
  const _SaveKey({
    super.key,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 58,
      decoration: BoxDecoration(
        color: enabled ? color : color.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: const Center(
            child: Icon(Icons.check_rounded, color: Colors.white, size: 30),
          ),
        ),
      ),
    );
  }
}
