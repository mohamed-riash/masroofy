import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/domain/analytics.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/logic/finance/finance_state.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  DateTime _month = Dates.startOfMonth(DateTime.now());
  TxType _type = TxType.expense;

  bool get _isCurrentMonth => Dates.isSameMonth(_month, DateTime.now());

  void _shift(int delta) => setState(
      () => _month = Dates.addMonths(_month, delta, anchorDay: 1));

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final c = context.colors;
    final data = context.watch<FinanceCubit>().state;
    final now = DateTime.now();
    final from = _month;
    final to = Dates.endOfMonth(_month);
    final summary = Analytics.summarize(data.transactions, from, to);
    final breakdown =
        Analytics.categoryBreakdown(data.transactions, from, to, type: _type);
    final daysElapsed = _isCurrentMonth
        ? now.day
        : Dates.daysInMonth(_month.year, _month.month);
    final avg = daysElapsed == 0 ? 0.0 : summary.expense / daysElapsed;
    final rate = summary.savingsRate;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(floating: true, title: Text(s.stats)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
            sliver: SliverList.list(
              children: [
                _MonthSelector(
                  label: fmt.monthYear(_month),
                  onPrev: () => _shift(-1),
                  onNext: _isCurrentMonth ? null : () => _shift(1),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: s.income,
                        value: fmt.money(summary.income),
                        color: c.income,
                        icon: Icons.south_west_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: s.expense,
                        value: fmt.money(summary.expense),
                        color: c.expense,
                        icon: Icons.north_east_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: s.net,
                        value: fmt.money(summary.net, signed: true),
                        color: summary.net >= 0 ? c.primary : c.expense,
                        icon: Icons.account_balance_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: rate == null ? s.avgPerDay : s.savingsRate,
                        value: rate == null
                            ? fmt.money(avg)
                            : fmt.percent(rate.clamp(-9.99, 9.99)),
                        color: AppColors.goldDark,
                        icon: rate == null
                            ? Icons.calendar_today_rounded
                            : Icons.savings_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _type == TxType.expense
                                  ? s.spendingByCategory
                                  : s.incomeByCategory,
                              style: context.text.titleMedium,
                            ),
                          ),
                          SegmentedButton<TxType>(
                            showSelectedIcon: false,
                            style: const ButtonStyle(
                              visualDensity: VisualDensity.compact,
                            ),
                            segments: [
                              ButtonSegment(
                                  value: TxType.expense,
                                  label: Text(s.expense)),
                              ButtonSegment(
                                  value: TxType.income, label: Text(s.income)),
                            ],
                            selected: {_type},
                            onSelectionChanged: (v) =>
                                setState(() => _type = v.first),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (breakdown.isEmpty)
                        EmptyState(
                          icon: Icons.pie_chart_outline_rounded,
                          title: s.noDataForPeriod,
                          compact: true,
                        )
                      else
                        _CategoryDonut(breakdown: breakdown, data: data),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.last6Months, style: context.text.titleMedium),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _Legend(color: c.income, label: s.income),
                          const SizedBox(width: 14),
                          _Legend(color: c.expense, label: s.expense),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 200,
                        child: _TrendBars(
                          points: Analytics.monthlyTrend(
                              data.transactions, _month),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.dailySpending, style: context.text.titleMedium),
                      Text(
                        '${s.avgPerDay}: ${fmt.money(avg)}',
                        style: context.text.bodySmall
                            ?.copyWith(color: c.onSurfaceVariant),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 170,
                        child: _DailyLine(
                          values: Analytics.dailyExpense(
                              data.transactions, _month),
                          upToDay: daysElapsed,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.label,
    required this.onPrev,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrev,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                label,
                key: ValueKey(label),
                textAlign: TextAlign.center,
                style: context.text.titleMedium,
              ),
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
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
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBadge(icon: icon, color: color, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelMedium?.copyWith(
                        color: context.colors.onSurfaceVariant)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(value,
                      style: context.text.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: context.text.labelMedium),
      ],
    );
  }
}

class _CategoryDonut extends StatefulWidget {
  const _CategoryDonut({required this.breakdown, required this.data});

  final List<CategoryShare> breakdown;
  final FinanceState data;

  @override
  State<_CategoryDonut> createState() => _CategoryDonutState();
}

class _CategoryDonutState extends State<_CategoryDonut> {
  int _touched = -1;

  @override
  void didUpdateWidget(_CategoryDonut oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_touched >= widget.breakdown.length) _touched = -1;
  }

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final ar = context.isArabic;
    final total = widget.breakdown.fold(0.0, (a, b) => a + b.amount);
    final touched = _touched >= 0 ? widget.breakdown[_touched] : null;
    final touchedCat =
        touched == null ? null : widget.data.category(touched.categoryId);

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: 66,
                  startDegreeOffset: -90,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      final index =
                          response?.touchedSection?.touchedSectionIndex ?? -1;
                      if (event.isInterestedForInteractions &&
                          index != _touched) {
                        setState(() => _touched = index);
                      }
                    },
                  ),
                  sections: [
                    for (var i = 0; i < widget.breakdown.length; i++)
                      PieChartSectionData(
                        value: widget.breakdown[i].amount,
                        color: Color(widget.data
                            .category(widget.breakdown[i].categoryId)
                            .colorValue),
                        radius: i == _touched ? 34 : 26,
                        showTitle: false,
                      ),
                  ],
                ),
                duration: const Duration(milliseconds: 300),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    touchedCat?.name(ar) ?? context.s.all,
                    style: context.text.labelMedium
                        ?.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                  SizedBox(
                    width: 120,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        fmt.money(touched?.amount ?? total),
                        style: context.text.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  if (touched != null)
                    Text(fmt.percent(touched.share),
                        style: context.text.labelMedium),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < widget.breakdown.length; i++)
          _BreakdownRow(
            share: widget.breakdown[i],
            category: widget.data.category(widget.breakdown[i].categoryId),
            highlighted: i == _touched,
            onTap: () => setState(() => _touched = _touched == i ? -1 : i),
          ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.share,
    required this.category,
    required this.highlighted,
    required this.onTap,
  });

  final CategoryShare share;
  final TxCategory category;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final color = Color(category.colorValue);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: highlighted ? color.withValues(alpha: 0.1) : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            CategoryBadge(category, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          category.name(context.isArabic),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleSmall,
                        ),
                      ),
                      Text(fmt.money(share.amount),
                          style: context.text.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ProgressBar(
                          value: share.share,
                          color: color,
                          height: 6,
                          semantic: false,
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 40,
                        child: Text(
                          fmt.percent(share.share),
                          textAlign: TextAlign.end,
                          style: context.text.labelSmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendBars extends StatelessWidget {
  const _TrendBars({required this.points});

  final List<MonthPoint> points;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fmt = context.fmt;
    final maxY = points.fold(
        0.0, (m, p) => math.max(m, math.max(p.income, p.expense)));
    final top = maxY <= 0 ? 100.0 : maxY * 1.2;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: BarChart(
        BarChartData(
          maxY: top,
          alignment: BarChartAlignment.spaceAround,
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: top / 4,
            getDrawingHorizontalLine: (_) => FlLine(
              color: c.outlineVariant.withValues(alpha: 0.4),
              strokeWidth: 1,
              dashArray: const [4, 4],
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                interval: top / 4,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(fmt.compact(value),
                      style: context.text.labelSmall
                          ?.copyWith(color: c.onSurfaceVariant)),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(fmt.monthShort(points[i].month),
                        style: context.text.labelSmall),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => c.inverseSurface,
              getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                  BarTooltipItem(
                fmt.money(rod.toY),
                TextStyle(
                  color: c.onInverseSurface,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Cairo',
                ),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < points.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 4,
                barRods: [
                  BarChartRodData(
                    toY: points[i].income,
                    color: c.income,
                    width: 10,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  BarChartRodData(
                    toY: points[i].expense,
                    color: c.expense,
                    width: 10,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _DailyLine extends StatelessWidget {
  const _DailyLine({required this.values, required this.upToDay});

  final List<double> values;
  final int upToDay;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fmt = context.fmt;
    final shown = values.take(upToDay.clamp(1, values.length)).toList();
    final maxY = shown.fold(0.0, math.max);
    final top = maxY <= 0 ? 100.0 : maxY * 1.25;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: LineChart(
        LineChartData(
          minX: 1,
          maxX: values.length.toDouble(),
          minY: 0,
          maxY: top,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 5,
                reservedSize: 24,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text('${value.toInt()}',
                      style: context.text.labelSmall
                          ?.copyWith(color: c.onSurfaceVariant)),
                ),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => c.inverseSurface,
              getTooltipItems: (spots) => [
                for (final spot in spots)
                  LineTooltipItem(
                    '${spot.x.toInt()} · ${fmt.money(spot.y)}',
                    TextStyle(
                      color: c.onInverseSurface,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Cairo',
                    ),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < shown.length; i++)
                  FlSpot(i + 1.0, shown[i]),
              ],
              isCurved: true,
              preventCurveOverShooting: true,
              color: c.primary,
              barWidth: 3,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    c.primary.withValues(alpha: 0.3),
                    c.primary.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
