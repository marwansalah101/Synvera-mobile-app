import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/ids.dart';
import '../../core/permissions.dart';
import '../../core/session/session.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import 'billing_data.dart';
import 'billing_widgets.dart';

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final canEdit = ref.watch(viewerProvider).can(Permission.logPayments);
    return AppPage(
      title: l('Expenses', 'المصروفات'),
      onRefresh: () => ref.refresh(expensesProvider.future),
      fab: canEdit
          ? AddButton(l('Add expense', 'إضافة مصروف'), onPressed: () => _open(context, null))
          : null,
      children: [
        FilterBar<String?>(
          options: {
            null: l.all,
            for (final category in expenseCategories) category: expenseCategoryLabel(l, category),
          },
          value: _category,
          onChanged: (value) => setState(() => _category = value),
        ),
        const SizedBox(height: Gap.sm),
        AsyncView(
          value: ref.watch(expensesProvider),
          onRetry: () => ref.invalidate(expensesProvider),
          builder: (all) {
            final expenses = [
              for (final expense in all)
                if (_category == null || expense.category == _category) expense,
            ];
            if (expenses.isEmpty) {
              return EmptyState(
                icon: AppIcons.shoppingCart,
                title: l('No expenses here yet', 'لا توجد مصروفات هنا بعد'),
              );
            }
            final months = <String, List<Expense>>{};
            for (final expense in expenses) {
              final month = expense.date.length < 7 ? expense.date : expense.date.substring(0, 7);
              months.putIfAbsent(month, () => []).add(expense);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final MapEntry(key: month, value: rows) in months.entries) ...[
                  _MonthHeader(month, rows),
                  RowGroup(
                    children: [
                      for (final expense in rows)
                        LinkRow(
                          title: expense.description,
                          subtitle:
                              '${l.dayShortIso(expense.date)}  ·  ${expenseCategoryLabel(l, expense.category)}',
                          trailing:
                              Text(l.money(expense.amount), style: context.text.titleSmall!.tab),
                          onTap: canEdit ? () => _open(context, expense) : null,
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  void _open(BuildContext context, Expense? expense) => showAppSheet<void>(
        context,
        title: expense == null
            ? context.l('Add expense', 'إضافة مصروف')
            : context.l('Edit expense', 'تعديل المصروف'),
        builder: (_) => _ExpenseForm(expense),
      );
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader(this.month, this.rows);

  final String month;
  final List<Expense> rows;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final first = parseDay('$month-01');
    final total = rows.fold<num>(0, (sum, row) => sum + row.amount);
    return Padding(
      padding: const EdgeInsets.only(top: Gap.lg, bottom: Gap.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              first == null ? '' : '${l.month(first)} ${first.year}',
              style: context.text.titleMedium!.tint(AppColors.title),
            ),
          ),
          Text(l.money(total), style: context.text.titleSmall!.tab.tint(AppColors.muted)),
        ],
      ),
    );
  }
}

class _ExpenseForm extends ConsumerStatefulWidget {
  const _ExpenseForm(this.existing);

  final Expense? existing;

  @override
  ConsumerState<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends ConsumerState<_ExpenseForm> with Submitting {
  final _form = GlobalKey<FormState>();
  late final _id = widget.existing?.id ?? newId();
  late final _description = TextEditingController(text: widget.existing?.description);
  late final _amount = TextEditingController(
    text: widget.existing == null ? '' : plainNumber(widget.existing!.amount),
  );
  late String _category = widget.existing?.category ?? 'supplies';
  late DateTime _date = parseDay(widget.existing?.date) ?? dateOnly(cairoNow());

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await submit(
      () => ref.read(billingApiProvider).saveExpense(
            _id,
            {
              'description': _description.text.trim(),
              'amount': num.parse(_amount.text),
              'category': _category,
              'date': isoDay(_date),
            },
            isNew: widget.existing == null,
          ),
      changes: const [Topic.billing],
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final l = context.l;
    final sure = await confirm(
      context,
      title: l('Delete this expense?', 'حذف هذا المصروف؟'),
      message: widget.existing!.description,
      action: l.delete,
      danger: true,
    );
    if (!sure || !mounted) return;
    final ok = await submit(
      () => ref.read(billingApiProvider).deleteExpense(_id),
      changes: const [Topic.billing],
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          submitNotice,
          AppField(
            label: l('What was it for?', 'وصف المصروف'),
            controller: _description,
            maxLength: 500,
          ),
          AppField(
            label: l.amount,
            controller: _amount,
            kind: FieldKind.decimal,
            suffix: l('EGP', 'ج.م'),
            validator: (value) => amountError(l, value),
          ),
          FieldLabel(
            l('Category', 'الفئة'),
            child: ChoiceRow(
              options: {
                for (final category in expenseCategories)
                  category: expenseCategoryLabel(l, category),
              },
              value: _category,
              onChanged: (value) => setState(() => _category = value),
            ),
          ),
          DateField(
            label: l.date,
            value: _date,
            last: dateOnly(cairoNow()),
            onChanged: (day) => setState(() => _date = day),
          ),
          AppButton(l.save, busy: busy, onPressed: _save),
          if (widget.existing != null) ...[
            const SizedBox(height: Gap.sm),
            AppButton(
              l.delete,
              icon: AppIcons.trash,
              kind: ButtonKind.secondary,
              onPressed: busy ? null : _delete,
            ),
          ],
        ],
      ),
    );
  }
}
