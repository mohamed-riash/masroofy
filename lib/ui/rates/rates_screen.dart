import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/repositories/rates_repository.dart';
import 'package:personal_expense_tracker/logic/rates/rates_cubit.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';

class RatesScreen extends StatelessWidget {
  const RatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final state = context.watch<RatesCubit>().state;
    final snap = state.snapshot;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.rates),
        actions: [
          IconButton(
            onPressed: state.loading
                ? null
                : () => context.read<RatesCubit>().refresh(),
            icon: state.loading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4))
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: snap == null
          ? (state.loading
              ? const Center(child: CircularProgressIndicator())
              : EmptyState(
                  icon: Icons.wifi_off_rounded,
                  title: state.error == RatesError.network
                      ? s.noInternet
                      : s.somethingWrong,
                  actionLabel: s.retry,
                  onAction: () => context.read<RatesCubit>().refresh(),
                ))
          : RefreshIndicator(
              onRefresh: () => context.read<RatesCubit>().refresh(),
              child: _RatesBody(snap: snap, offline: state.error != null),
            ),
    );
  }
}

class _RatesBody extends StatelessWidget {
  const _RatesBody({required this.snap, required this.offline});

  final RatesSnapshot snap;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final c = context.colors;
    final local = context.settings.currencyCode;

    final golds = [
      (s.gold24, snap.goldGram(24, local)),
      (s.gold21, snap.goldGram(21, local)),
      (s.gold18, snap.goldGram(18, local)),
      (s.goldPound, snap.goldPound(local)),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        if (offline)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Tag(s.offlineNote, color: c.warning, icon: Icons.wifi_off_rounded),
          ),
        if (snap.goldUsdPerOunce > 0) ...[
          SectionHeader(s.goldPrices),
          AppCard(
            gradient: LinearGradient(
              colors: [
                AppColors.gold.withValues(alpha: 0.25),
                AppColors.gold.withValues(alpha: 0.08),
              ],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            child: Column(
              children: [
                for (final (label, value) in golds)
                  if (value != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.diamond_rounded,
                              color: AppColors.goldDark, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              label == s.goldPound ? label : '$label · ${s.perGram}',
                              style: context.text.titleSmall,
                            ),
                          ),
                          Text(
                            fmt.money(value, ignoreHidden: true),
                            style: context.text.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ],
        SectionHeader(s.exchangeRates),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (final code in RatesSnapshot.displayCurrencies)
                if (code != local && snap.convert(1, code, local) != null)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: c.primary.withValues(alpha: 0.12),
                      child: Text(
                        code.substring(0, 2),
                        style: TextStyle(
                          color: c.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    title: Text(s.currencyName(code),
                        style: context.text.titleSmall),
                    subtitle: Text('1 $code'),
                    trailing: Text(
                      fmt.money(snap.convert(1, code, local)!, ignoreHidden: true),
                      style: context.text.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
            ],
          ),
        ),
        SectionHeader(s.converter),
        _Converter(snap: snap, local: local),
        const SizedBox(height: 16),
        Text(
          '${s.lastUpdated}: ${fmt.dayLabel(snap.fetchedAt)} ${fmt.time(snap.fetchedAt)}',
          textAlign: TextAlign.center,
          style: context.text.labelMedium?.copyWith(color: c.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(
          s.ratesDisclaimer,
          textAlign: TextAlign.center,
          style: context.text.labelSmall?.copyWith(color: c.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Converter extends StatefulWidget {
  const _Converter({required this.snap, required this.local});

  final RatesSnapshot snap;
  final String local;

  @override
  State<_Converter> createState() => _ConverterState();
}

class _ConverterState extends State<_Converter> {
  final _amount = TextEditingController(text: '100');
  late String _from = widget.local == 'USD' ? 'EUR' : 'USD';
  late String _to = widget.local;

  static const _codes = ['EGP', ...RatesSnapshot.displayCurrencies];

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Widget _picker(String value, ValueChanged<String> onChanged) {
    return DropdownButtonFormField<String>(
      // initialValue is read once; the key resets it after a swap.
      key: ValueKey(value),
      initialValue: value,
      isExpanded: true,
      items: [
        for (final code in _codes)
          if (widget.snap.usdRates.containsKey(code))
            DropdownMenuItem(value: code, child: Text(code)),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final amount = parseAmount(_amount.text) ?? 0;
    final result = widget.snap.convert(amount, _from, _to);
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: context.s.amount),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: _picker(_from, (v) => setState(() => _from = v))),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: IconButton.filledTonal(
              onPressed: () => setState(() {
                final t = _from;
                _from = _to;
                _to = t;
              }),
              icon: const Icon(Icons.swap_vert_rounded),
            ),
          ),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: context.colors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    result == null ? '—' : context.fmt.number(result),
                    style: context.text.titleLarge?.copyWith(
                      color: context.colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: _picker(_to, (v) => setState(() => _to = v))),
            ],
          ),
        ],
      ),
    );
  }
}
