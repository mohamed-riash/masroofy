import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masroofy/core/theme/app_colors.dart';
import 'package:masroofy/core/theme/app_icons.dart';
import 'package:masroofy/core/ui.dart';
import 'package:masroofy/data/models/models.dart';
import 'package:masroofy/domain/analytics.dart';
import 'package:masroofy/domain/money.dart';
import 'package:masroofy/logic/finance/finance_cubit.dart';
import 'package:masroofy/ui/common/app_scope.dart';
import 'package:masroofy/ui/common/widgets.dart';

/// Parses user-typed money ("1,250.5", "١٢٥٠") or returns null, also for
/// amounts beyond ±[Money.max].
double? parseAmount(String raw) {
  final v = _parseRaw(raw);
  return v == null || !Money.isValid(v) ? null : v;
}

double? _parseRaw(String raw) {
  final cleaned = Analytics.normalizeDigits(raw)
      .replaceAll(RegExp('[,٬]'), '')
      .replaceAll('٫', '.')
      .trim();
  if (cleaned.isEmpty) return null;
  return double.tryParse(cleaned);
}

/// Input formatters for amount fields: digits (Latin, Arabic, Persian),
/// separators, and at most 9 digits before the decimal point (see [Money]).
final List<TextInputFormatter> amountInputFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹.,٫٬]')),
  LengthLimitingTextInputFormatter(16),
  TextInputFormatter.withFunction((oldValue, newValue) {
    final v = _parseRaw(newValue.text);
    return v != null && !Money.isValid(v) ? oldValue : newValue;
  }),
];

/// Shows editable amounts without trailing ".0".
String amountToText(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    this.label,
    this.allowZero = false,
    this.autofocus = false,
    this.optional = false,
  });

  final TextEditingController controller;
  final String? label;
  final bool allowZero;
  final bool autofocus;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: amountInputFormatters,
      textInputAction: TextInputAction.next,
      style: context.text.titleMedium,
      decoration: InputDecoration(
        labelText: label ?? s.amount,
        suffixText: context.fmt.symbol,
        prefixIcon: const Icon(Icons.payments_outlined),
      ),
      validator: (v) {
        if (optional && (v == null || v.trim().isEmpty)) return null;
        final raw = _parseRaw(v ?? '');
        if (raw != null && !Money.isValid(raw)) {
          return s.amountTooLarge(context.fmt.money(Money.max, ignoreHidden: true));
        }
        final a = parseAmount(v ?? '');
        if (a == null || a < 0 || (!allowZero && a == 0)) {
          return s.invalidAmount;
        }
        return null;
      },
    );
  }
}

class DateTile extends StatelessWidget {
  const DateTile({
    super.key,
    required this.label,
    required this.date,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.clearable = false,
    this.icon = Icons.event_rounded,
  });

  final String label;
  final DateTime? date;
  final ValueChanged<DateTime?> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool clearable;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: Theme.of(context).inputDecorationTheme.fillColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final now = DateTime.now();
          final picked = await showDatePicker(
            context: context,
            initialDate: date ?? now,
            firstDate: firstDate ?? DateTime(2000),
            lastDate: lastDate ?? DateTime(now.year + 10),
          );
          if (picked != null) onChanged(picked);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: c.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: context.text.labelMedium
                            ?.copyWith(color: c.onSurfaceVariant)),
                    Text(
                      date == null ? '—' : context.fmt.fullDate(date!),
                      style: context.text.titleSmall,
                    ),
                  ],
                ),
              ),
              if (clearable && date != null)
                IconButton(
                  onPressed: () => onChanged(null),
                  icon: const Icon(Icons.close_rounded),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ColorPickerRow extends StatelessWidget {
  const ColorPickerRow({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final color in AppColors.picker)
          Pressable(
            onTap: () => onChanged(color.toARGB32()),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected == color.toARGB32()
                      ? context.colors.onSurface
                      : Colors.transparent,
                  width: 3,
                ),
              ),
              child: selected == color.toARGB32()
                  ? const Icon(Icons.check_rounded,
                      color: Colors.white, size: 18)
                  : null,
            ),
          ),
      ],
    );
  }
}

class IconPickerGrid extends StatelessWidget {
  const IconPickerGrid({
    super.key,
    required this.selected,
    required this.color,
    required this.onChanged,
  });

  final String selected;
  final Color color;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final key in AppIcons.pickable)
          Pressable(
            onTap: () => onChanged(key),
            child: IconBadge(
              icon: AppIcons.of(key),
              color: key == selected ? color : context.colors.onSurfaceVariant,
              filled: key == selected,
              size: 42,
            ),
          ),
      ],
    );
  }
}

/// Grid of categories for [type]. Single or multi select.
class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    super.key,
    required this.type,
    required this.selected,
    required this.onTap,
    this.showAdd = true,
  });

  final TxType type;
  final Set<String> selected;
  final ValueChanged<String> onTap;
  final bool showAdd;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<FinanceCubit>().state;
    final cats = data.categoriesFor(type);
    final ar = context.isArabic;
    return LayoutBuilder(builder: (context, constraints) {
      final perRow = (constraints.maxWidth / 84).floor().clamp(3, 6);
      final width = constraints.maxWidth / perRow;
      return Wrap(
        children: [
          for (final c in cats)
            SizedBox(
              width: width,
              child: _CategoryCell(
                label: c.name(ar),
                icon: AppIcons.of(c.iconKey),
                color: Color(c.colorValue),
                selected: selected.contains(c.id),
                onTap: () => onTap(c.id),
              ),
            ),
        ],
      );
    });
  }
}

class _CategoryCell extends StatelessWidget {
  const _CategoryCell({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: selected ? color : color.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(17),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Icon(icon, color: selected ? Colors.white : color),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall?.copyWith(
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal chips to pick a wallet.
class WalletChips extends StatelessWidget {
  const WalletChips({
    super.key,
    required this.selected,
    required this.onChanged,
    this.exclude,
  });

  final String? selected;
  final ValueChanged<String> onChanged;
  final String? exclude;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<FinanceCubit>().state;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final w in data.wallets)
          if (w.id != exclude)
            ChoiceChip(
              selected: w.id == selected,
              onSelected: (_) => onChanged(w.id),
              avatar: Icon(AppIcons.of(w.type.iconKey),
                  size: 18, color: Color(w.colorValue)),
              label: Text(walletName(context, w)),
              showCheckmark: false,
              selectedColor: Color(w.colorValue).withValues(alpha: 0.2),
            ),
      ],
    );
  }
}

String walletName(BuildContext context, Wallet w) =>
    w.id == kDefaultWalletId && w.name.trim().isEmpty ? context.s.cash : w.name;

/// Standard layout for forms shown in a bottom sheet.
class SheetForm extends StatelessWidget {
  const SheetForm({
    super.key,
    required this.title,
    required this.children,
    required this.onSave,
    this.formKey,
    this.onDelete,
    this.saveLabel,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback onSave;
  final GlobalKey<FormState>? formKey;
  final VoidCallback? onDelete;
  final String? saveLabel;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(title, style: context.text.titleLarge),
                  ),
                  if (onDelete != null)
                    IconButton(
                      tooltip: context.s.delete,
                      onPressed: onDelete,
                      icon: Icon(Icons.delete_outline_rounded,
                          color: context.colors.error),
                    ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: FilledButton(
                  onPressed: onSave,
                  child: Text(saveLabel ?? context.s.save),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<T?> showSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.92),
      child: builder(ctx),
    ),
  );
}

/// Label above a form group.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: context.text.labelLarge
                  ?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

const gap12 = SizedBox(height: 12);
