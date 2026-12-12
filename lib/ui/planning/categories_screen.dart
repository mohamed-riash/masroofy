import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/theme/app_icons.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  TxType _type = TxType.expense;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final data = context.watch<FinanceCubit>().state;
    final ar = context.isArabic;
    final custom = data.customCategories.where((c) => c.type == _type).toList();
    final builtIn =
        data.categories.where((c) => c.isDefault && c.type == _type).toList();

    Widget tile(TxCategory c) => ListTile(
          leading: CategoryBadge(c, size: 40),
          title: Text(c.name(ar), style: context.text.titleSmall),
          trailing: c.isDefault ? null : const Icon(Icons.edit_rounded, size: 20),
          onTap: c.isDefault ? null : () => CategoryEditor.open(context, category: c),
        );

    return Scaffold(
      appBar: AppBar(title: Text(s.categories)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'category',
        onPressed: () => CategoryEditor.open(context, type: _type),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.newCategory),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          SegmentedButton<TxType>(
            segments: [
              ButtonSegment(value: TxType.expense, label: Text(s.expenses)),
              ButtonSegment(value: TxType.income, label: Text(s.incomes)),
            ],
            selected: {_type},
            onSelectionChanged: (v) => setState(() => _type = v.first),
          ),
          if (custom.isNotEmpty) ...[
            SectionHeader(s.customCategories),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [for (final c in custom) tile(c)]),
            ),
          ],
          SectionHeader(s.builtInCategories),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [for (final c in builtIn) tile(c)]),
          ),
        ],
      ),
    );
  }
}

class CategoryEditor extends StatefulWidget {
  const CategoryEditor({super.key, this.category, this.type = TxType.expense});

  final TxCategory? category;
  final TxType type;

  static Future<void> open(
    BuildContext context, {
    TxCategory? category,
    TxType type = TxType.expense,
  }) =>
      showSheet(context, (_) => CategoryEditor(category: category, type: type));

  @override
  State<CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<CategoryEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late TxType _type;
  late String _icon;
  late int _color;

  @override
  void initState() {
    super.initState();
    final c = widget.category;
    _name = TextEditingController(text: c?.nameAr ?? '');
    _type = c?.type ?? widget.type;
    _icon = c?.iconKey ?? 'star';
    _color = c?.colorValue ?? AppColors.picker[5].toARGB32();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final cubit = context.read<FinanceCubit>();
    final name = _name.text.trim();
    cubit.saveCategory(TxCategory(
      id: widget.category?.id ?? cubit.newCategoryId(),
      nameAr: name,
      nameEn: name,
      iconKey: _icon,
      colorValue: _color,
      type: _type,
    ));
    final s = context.s;
    Navigator.pop(context);
    context.toast(s.saved);
  }

  Future<void> _delete() async {
    final nav = Navigator.of(context);
    if (!await confirmDelete(context) || !mounted) return;
    context.read<FinanceCubit>().deleteCategory(widget.category!.id);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SheetForm(
      formKey: _form,
      title: widget.category == null ? s.newCategory : s.editCategory,
      onSave: _save,
      onDelete: widget.category == null ? null : _delete,
      children: [
        Center(
          child: IconBadge(
            icon: AppIcons.of(_icon),
            color: Color(_color),
            size: 64,
            filled: true,
          ),
        ),
        gap12,
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: s.name),
          validator: (v) => (v ?? '').trim().isEmpty ? s.required : null,
        ),
        FieldLabel(s.categoryType),
        SegmentedButton<TxType>(
          segments: [
            ButtonSegment(value: TxType.expense, label: Text(s.expense)),
            ButtonSegment(value: TxType.income, label: Text(s.income)),
          ],
          selected: {_type},
          onSelectionChanged: (v) => setState(() => _type = v.first),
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
