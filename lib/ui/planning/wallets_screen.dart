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
import 'package:personal_expense_tracker/ui/transactions/transaction_editor.dart';

class WalletsScreen extends StatelessWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final data = context.watch<FinanceCubit>().state;
    final balances = Analytics.walletBalances(data.wallets, data.transactions);
    final total = Analytics.totalBalance(data.wallets, data.transactions);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.wallets),
        actions: [
          if (data.wallets.length > 1)
            IconButton(
              tooltip: s.transferBetweenWallets,
              onPressed: () =>
                  TransactionEditor.open(context, type: TxType.transfer),
              icon: const Icon(Icons.swap_horiz_rounded),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'wallet',
        onPressed: () => WalletEditor.open(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.newWallet),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          AppCard(
            gradient: const LinearGradient(
              colors: AppColors.heroGradient,
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.totalBalance,
                    style: context.text.labelLarge
                        ?.copyWith(color: Colors.white70)),
                AnimatedMoney(
                  total,
                  style: context.text.headlineMedium?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < data.wallets.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FadeSlideIn(
                index: i,
                child: AppCard(
                  onTap: () =>
                      WalletEditor.open(context, wallet: data.wallets[i]),
                  child: Row(
                    children: [
                      IconBadge(
                        icon: AppIcons.of(data.wallets[i].type.iconKey),
                        color: Color(data.wallets[i].colorValue),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(walletName(context, data.wallets[i]),
                                style: context.text.titleMedium),
                            Text(s.walletTypeName(data.wallets[i].type),
                                style: context.text.bodySmall?.copyWith(
                                    color: context.colors.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      Text(
                        fmt.money(balances[data.wallets[i].id] ?? 0),
                        style: context.text.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class WalletEditor extends StatefulWidget {
  const WalletEditor({super.key, this.wallet});

  final Wallet? wallet;

  static Future<void> open(BuildContext context, {Wallet? wallet}) =>
      showSheet(context, (_) => WalletEditor(wallet: wallet));

  @override
  State<WalletEditor> createState() => _WalletEditorState();
}

class _WalletEditorState extends State<WalletEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _initial;
  late WalletType _type;
  late int _color;

  bool get _isDefault => widget.wallet?.id == kDefaultWalletId;

  @override
  void initState() {
    super.initState();
    final w = widget.wallet;
    _name = TextEditingController(text: w?.name ?? '');
    _initial = TextEditingController(
        text: w == null || w.initialBalance == 0 ? '' : amountToText(w.initialBalance));
    _type = w?.type ?? WalletType.bank;
    _color = w?.colorValue ?? AppColors.picker[3].toARGB32();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isDefault && _name.text.isEmpty) _name.text = context.s.cash;
  }

  @override
  void dispose() {
    _name.dispose();
    _initial.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<FinanceCubit>();
    final old = widget.wallet;
    final name = _name.text.trim();
    cubit.saveWallet(Wallet(
      id: old?.id ?? cubit.newWalletId(),
      name: _isDefault && name == context.s.cash ? '' : name,
      type: _type,
      colorValue: _color,
      initialBalance: parseAmount(_initial.text) ?? 0,
      order: old?.order ?? cubit.state.wallets.length,
    ));
    final s = context.s;
    Navigator.pop(context);
    context.toast(s.saved);
  }

  Future<void> _delete() async {
    final nav = Navigator.of(context);
    final cubit = context.read<FinanceCubit>();
    final id = widget.wallet!.id;
    final used = cubit.state.transactions
        .any((t) => t.walletId == id || t.toWalletId == id);
    final ok = await confirmDelete(
      context,
      title: used ? context.s.walletHasTransactions : null,
    );
    if (!ok || !mounted) return;
    cubit.deleteWallet(id);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SheetForm(
      formKey: _form,
      title: widget.wallet == null ? s.newWallet : s.editWallet,
      onSave: _save,
      onDelete: widget.wallet == null || _isDefault ? null : _delete,
      children: [
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: s.name,
            hintText: 'CIB, Vodafone Cash, InstaPay...',
            prefixIcon: Icon(AppIcons.of(_type.iconKey), color: Color(_color)),
          ),
          validator: (v) => (v ?? '').trim().isEmpty ? s.required : null,
        ),
        gap12,
        AmountField(
          controller: _initial,
          label: s.initialBalance,
          allowZero: true,
          optional: true,
        ),
        FieldLabel(s.walletType),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in WalletType.values)
              ChoiceChip(
                avatar: Icon(AppIcons.of(t.iconKey), size: 18),
                label: Text(s.walletTypeName(t)),
                selected: _type == t,
                onSelected: (_) => setState(() => _type = t),
              ),
          ],
        ),
        FieldLabel(s.color),
        ColorPickerRow(
          selected: _color,
          onChanged: (v) => setState(() => _color = v),
        ),
        if (_isDefault) ...[
          const SizedBox(height: 12),
          Text(s.defaultWalletNote,
              style: context.text.bodySmall
                  ?.copyWith(color: context.colors.onSurfaceVariant)),
        ],
      ],
    );
  }
}
