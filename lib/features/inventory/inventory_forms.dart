import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/ids.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../billing/billing_widgets.dart';
import '../schedule/pickers.dart';
import 'inventory_data.dart';

enum StockMove { restock, use, give, giveBack }

/// Adds, uses, hands over or takes back a quantity. Give the stock [item], or
/// the doctor's [row] for moves out of what a doctor carries.
Future<void> showMoveStock(
  BuildContext context,
  StockMove move, {
  StockItem? item,
  DoctorStock? row,
}) {
  final l = context.l;
  final unit = item?.unit ?? row!.unit;
  final available = item?.quantity ?? row!.quantity;
  return showAppSheet<void>(
    context,
    title: switch (move) {
      StockMove.restock => l('Restock', 'إضافة مخزون'),
      StockMove.use => l('Record use', 'تسجيل استخدام'),
      StockMove.give => l('Give to doctor', 'تسليم لطبيب'),
      StockMove.giveBack => l('Return to clinic stock', 'إرجاع لمخزون العيادة'),
    },
    subtitle: '${item?.label(l) ?? l.name(row!.name, row.nameAr)}  ·  '
        '${formatNumber(available)} $unit',
    builder: (_) => _MoveForm(move: move, item: item, row: row),
  );
}

class _MoveForm extends ConsumerStatefulWidget {
  const _MoveForm({required this.move, this.item, this.row});

  final StockMove move;
  final StockItem? item;
  final DoctorStock? row;

  @override
  ConsumerState<_MoveForm> createState() => _MoveFormState();
}

class _MoveFormState extends ConsumerState<_MoveForm> with Submitting {
  final _form = GlobalKey<FormState>();

  /// The same for every attempt, so a retry never moves the stock twice.
  final _id = newId();
  final _quantity = TextEditingController();
  String? _doctorId;

  int get _entered => int.tryParse(_quantity.text) ?? 0;
  bool get _restocks => widget.move == StockMove.restock;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final api = ref.read(inventoryApiProvider);
    final itemId = widget.item?.id ?? widget.row!.itemId;
    final quantity = _entered;
    final ok = await submit(
      () => switch (widget.move) {
        StockMove.restock => api.restock(_id, itemId, quantity),
        StockMove.use => api.use(_id, itemId, quantity),
        StockMove.give => api.giveToDoctor(_id, itemId, _doctorId!, quantity),
        StockMove.giveBack => api.returnFromDoctor(_id, itemId, widget.row!.doctorId, quantity),
      },
      changes: [Topic.inventory, if (_restocks) Topic.billing],
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final available = (widget.item?.quantity ?? widget.row!.quantity).floor();
    final cost = widget.item?.cost ?? 0;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          submitNotice,
          if (widget.move == StockMove.give)
            DoctorPicker(value: _doctorId, onChanged: (id) => setState(() => _doctorId = id)),
          AppField(
            label: l.quantity,
            controller: _quantity,
            kind: FieldKind.number,
            suffix: widget.item?.unit ?? widget.row!.unit,
            maxLength: 6,
            action: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            validator: (value) {
              final number = int.tryParse(value) ?? 0;
              if (number < 1) return l('Enter 1 or more', 'أدخل 1 أو أكثر');
              return !_restocks && number > available
                  ? l('Only $available available', 'المتاح $available فقط')
                  : null;
            },
          ),
          if (_restocks && cost > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.lg),
              child: Notice(
                l('Adds ${l.money(cost * _entered)} to today’s expenses, at ${l.money(cost)} each.',
                    'يضاف ${l.money(cost * _entered)} إلى مصروفات اليوم، بسعر ${l.money(cost)} للوحدة.'),
              ),
            ),
          AppButton(
            switch (widget.move) {
              StockMove.restock => l('Add to stock', 'إضافة للمخزون'),
              StockMove.use => l('Record use', 'تسجيل الاستخدام'),
              StockMove.give => l('Hand over', 'تسليم'),
              StockMove.giveBack => l('Return', 'إرجاع'),
            },
            busy: busy,
            onPressed: _entered > 0 && (widget.move != StockMove.give || _doctorId != null)
                ? _save
                : null,
          ),
        ],
      ),
    );
  }
}

Future<void> showItemForm(BuildContext context, StockItem? item) => showAppSheet<void>(
      context,
      title: item == null
          ? context.l('Add item', 'إضافة صنف')
          : context.l('Edit item', 'تعديل الصنف'),
      builder: (_) => _ItemForm(item),
    );

/// The API changes an item's count and expiry only through stock movements, so
/// those fields appear when adding and not when editing.
class _ItemForm extends ConsumerStatefulWidget {
  const _ItemForm(this.existing);

  final StockItem? existing;

  @override
  ConsumerState<_ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends ConsumerState<_ItemForm> with Submitting {
  final _form = GlobalKey<FormState>();
  late final _id = widget.existing?.id ?? newId();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _nameAr = TextEditingController(text: widget.existing?.nameAr);
  late final _unit = TextEditingController(text: widget.existing?.unit);
  late final _cost = _number(widget.existing?.cost);
  late final _price = _number(widget.existing?.price);
  late final _batch = TextEditingController(text: widget.existing?.batch);
  final _quantity = TextEditingController();
  final _minimum = TextEditingController(text: '5');
  late String _category = widget.existing?.category ?? 'medication';
  DateTime? _expiry;

  static TextEditingController _number(num? value) =>
      TextEditingController(text: value == null ? '' : plainNumber(value));

  bool get _isNew => widget.existing == null;

  @override
  void dispose() {
    for (final field in [_name, _nameAr, _unit, _cost, _price, _batch, _quantity, _minimum]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    String? orNull(TextEditingController field) =>
        field.text.trim().isEmpty ? null : field.text.trim();
    final Json fields = {
      'nameEn': _name.text.trim(),
      'nameAr': orNull(_nameAr),
      'category': _category,
      'unit': _unit.text.trim(),
      'unitCost': num.parse(_cost.text),
      'unitPrice': num.parse(_price.text),
      'batchNo': orNull(_batch),
      if (_isNew) ...{
        'quantity': num.parse(_quantity.text),
        'minStock': num.parse(_minimum.text),
        'expiry': _expiry == null ? null : isoDay(_expiry!),
      },
    };
    final api = ref.read(inventoryApiProvider);
    final ok = await submit(
      () => _isNew ? api.create(_id, fields) : api.update(_id, fields),
      changes: const [Topic.inventory, Topic.billing],
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final pounds = l('EGP', 'ج.م');
    Widget pair(Widget a, Widget b) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: a),
            const SizedBox(width: Gap.md),
            Expanded(child: b),
          ],
        );
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          submitNotice,
          AppField(
            label: l('Name in English', 'الاسم بالإنجليزية'),
            controller: _name,
            maxLength: 150,
          ),
          AppField(
            label: l('Name in Arabic', 'الاسم بالعربية'),
            controller: _nameAr,
            optional: true,
            maxLength: 150,
          ),
          FieldLabel(
            l('Type', 'النوع'),
            child: ChoiceRow(
              options: {
                for (final category in itemCategories) category: itemCategoryLabel(l, category),
              },
              value: _category,
              onChanged: (value) => setState(() => _category = value),
            ),
          ),
          AppField(
            label: l('Counted in', 'وحدة العد'),
            controller: _unit,
            hint: l('box, strip, piece', 'علبة، شريط، قطعة'),
            maxLength: 50,
          ),
          if (_isNew) ...[
            pair(
              AppField(
                label: l.quantity,
                controller: _quantity,
                kind: FieldKind.number,
                maxLength: 6,
              ),
              AppField(
                label: l('Warn at', 'تنبيه عند'),
                controller: _minimum,
                kind: FieldKind.number,
                maxLength: 6,
              ),
            ),
            DateField(
              label: l('Expires', 'تاريخ الانتهاء'),
              value: _expiry,
              optional: true,
              first: dateOnly(cairoNow()),
              last: DateTime.utc(cairoNow().year + 10, 12, 31),
              onChanged: (day) => setState(() => _expiry = day),
            ),
          ],
          pair(
            AppField(
              label: l('Cost', 'سعر الشراء'),
              controller: _cost,
              kind: FieldKind.decimal,
              suffix: pounds,
            ),
            AppField(
              label: l('Price', 'سعر البيع'),
              controller: _price,
              kind: FieldKind.decimal,
              suffix: pounds,
            ),
          ),
          AppField(
            label: l('Batch', 'رقم التشغيلة'),
            controller: _batch,
            optional: true,
            maxLength: 100,
            action: TextInputAction.done,
          ),
          AppButton(l.save, busy: busy, onPressed: _save),
        ],
      ),
    );
  }
}
