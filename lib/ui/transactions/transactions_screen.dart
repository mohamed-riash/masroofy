import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/domain/analytics.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/logic/finance/finance_state.dart';
import 'package:personal_expense_tracker/services/export_service.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';
import 'package:personal_expense_tracker/ui/transactions/transaction_tile.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _search = TextEditingController();
  TxnFilter _filter = const TxnFilter();
  bool _exporting = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String Function(String) _labels(FinanceState data) => (id) {
        final c = data.category(id);
        return '${c.nameAr} ${c.nameEn}';
      };

  Future<void> _export(List<Txn> txns, FinanceState data) async {
    final s = context.s;
    if (txns.isEmpty) {
      context.toast(s.nothingToExport);
      return;
    }
    setState(() => _exporting = true);
    try {
      await ExportService.shareCsv(txns, data, s);
    } catch (_) {
      if (mounted) context.toast(s.somethingWrong, error: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _openFilters() async {
    final result = await showSheet<TxnFilter>(
      context,
      (_) => _FilterSheet(initial: _filter),
    );
    if (result != null) setState(() => _filter = result.copyWith(query: _filter.query));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final c = context.colors;
    final data = context.watch<FinanceCubit>().state;
    final results = _filter.apply(data.transactions, _labels(data));
    final income = results.where((t) => t.isIncome).fold(0.0, (a, t) => a + t.amount);
    final expense = results.where((t) => t.isExpense).fold(0.0, (a, t) => a + t.amount);

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            title: Text(s.transactions),
            actions: [
              IconButton(
                tooltip: s.exportCsv,
                onPressed: _exporting ? null : () => _export(results, data),
                icon: _exporting
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4))
                    : const Icon(Icons.ios_share_rounded),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: (v) =>
                          setState(() => _filter = _filter.copyWith(query: v)),
                      decoration: InputDecoration(
                        hintText: s.searchHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () => setState(() {
                                  _search.clear();
                                  _filter = _filter.copyWith(query: '');
                                }),
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Badge(
                    isLabelVisible: _filter.activeCount > 0,
                    label: Text('${_filter.activeCount}'),
                    child: IconButton.filledTonal(
                      tooltip: s.filters,
                      onPressed: _openFilters,
                      icon: const Icon(Icons.tune_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final t in [null, TxType.expense, TxType.income, TxType.transfer])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(t == null ? s.all : s.txType(t)),
                        selected: _filter.type == t,
                        onSelected: (_) => setState(() => _filter =
                            _filter.copyWith(type: t, clearType: t == null)),
                      ),
                    ),
                  if (!_filter.isEmpty)
                    ActionChip(
                      avatar: const Icon(Icons.filter_alt_off_rounded, size: 18),
                      label: Text(s.clearFilters),
                      onPressed: () => setState(() {
                        _search.clear();
                        _filter = const TxnFilter();
                      }),
                    ),
                ],
              ),
            ),
          ),
          if (results.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Text(s.resultsCount(results.length),
                        style: context.text.labelLarge
                            ?.copyWith(color: c.onSurfaceVariant)),
                    const Spacer(),
                    if (income > 0)
                      Tag('+${fmt.money(income)}', color: c.income),
                    const SizedBox(width: 6),
                    if (expense > 0)
                      Tag('−${fmt.money(expense)}', color: c.expense),
                  ],
                ),
              ),
            ),
          if (!data.loaded)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (results.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: data.transactions.isEmpty
                  ? EmptyState(
                      icon: Icons.receipt_long_rounded,
                      title: s.noTransactionsYet,
                      subtitle: s.noTransactionsHint,
                    )
                  : EmptyState(
                      icon: Icons.search_off_rounded,
                      title: s.noResults,
                      subtitle: s.noResultsHint,
                    ),
            )
          else
            GroupedTransactionList(txns: results),
          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final TxnFilter initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late Set<String> _categories = {...widget.initial.categoryIds};
  late Set<String> _wallets = {...widget.initial.walletIds};
  late DateTime? _from = widget.initial.from;
  late DateTime? _to = widget.initial.to;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final data = context.watch<FinanceCubit>().state;
    final now = DateTime.now();
    final presets = [
      (s.thisMonth, DateTime(now.year, now.month), now),
      (s.last6Months, DateTime(now.year, now.month - 5), now),
    ];
    return SheetForm(
      title: s.filters,
      saveLabel: s.apply,
      onSave: () => Navigator.pop(
        context,
        widget.initial.copyWith(
          categoryIds: _categories,
          walletIds: _wallets,
          from: _from,
          to: _to,
          clearDates: _from == null && _to == null,
        ),
      ),
      children: [
        FieldLabel(
          s.dateRange,
          trailing: TextButton(
            onPressed: () => setState(() {
              _categories = {};
              _wallets = {};
              _from = null;
              _to = null;
            }),
            child: Text(s.clearFilters),
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(s.anyDate),
              selected: _from == null && _to == null,
              onSelected: (_) => setState(() {
                _from = null;
                _to = null;
              }),
            ),
            for (final (label, from, to) in presets)
              ChoiceChip(
                label: Text(label),
                selected: _from == from && _to != null &&
                    _to!.year == to.year && _to!.month == to.month && _to!.day == to.day,
                onSelected: (_) => setState(() {
                  _from = from;
                  _to = to;
                }),
              ),
            ActionChip(
              avatar: const Icon(Icons.date_range_rounded, size: 18),
              label: Text(_from != null && _to != null
                  ? '${context.fmt.shortDate(_from!)} – ${context.fmt.shortDate(_to!)}'
                  : s.dateRange),
              onPressed: () async {
                final range = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  initialDateRange: _from != null && _to != null
                      ? DateTimeRange(start: _from!, end: _to!)
                      : null,
                );
                if (range != null) {
                  setState(() {
                    _from = range.start;
                    _to = range.end;
                  });
                }
              },
            ),
          ],
        ),
        if (data.wallets.length > 1) ...[
          FieldLabel(s.wallets),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in data.wallets)
                FilterChip(
                  label: Text(walletName(context, w)),
                  selected: _wallets.contains(w.id),
                  onSelected: (v) => setState(() {
                    v ? _wallets.add(w.id) : _wallets.remove(w.id);
                  }),
                ),
            ],
          ),
        ],
        FieldLabel(s.expenses),
        CategoryGrid(
          type: TxType.expense,
          selected: _categories,
          onTap: (id) => setState(() {
            if (!_categories.remove(id)) _categories.add(id);
          }),
        ),
        FieldLabel(s.incomes),
        CategoryGrid(
          type: TxType.income,
          selected: _categories,
          onTap: (id) => setState(() {
            if (!_categories.remove(id)) _categories.add(id);
          }),
        ),
      ],
    );
  }
}
