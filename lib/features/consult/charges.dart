import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/picker.dart';
import '../inventory/inventory_data.dart';
import 'consult_data.dart';

Future<Procedure?> pickProcedure(BuildContext context, WidgetRef ref) {
  final l = context.l;
  return pickOne<Procedure>(
    context,
    hint: l('Search procedures', 'ابحث عن إجراء'),
    source: proceduresProvider,
    onRetry: () => ref.invalidate(proceduresProvider),
    searchText: (item) => '${item.name} ${item.code}',
    emptyTitle: l('No procedures yet. Add them from Settings.',
        'لا توجد إجراءات بعد. أضفها من الإعدادات.'),
    row: (context, item, onTap) => PickerRow(
      title: item.name,
      subtitle: item.code,
      figure: l.money(item.price),
      onTap: onTap,
    ),
  );
}

/// Picks something from stock. Medicines are kept apart from supplies.
Future<StockItem?> pickStockItem(BuildContext context, WidgetRef ref, {required bool medicine}) {
  final l = context.l;
  return pickOne<StockItem>(
    context,
    hint: medicine ? l('Search medicines', 'ابحث عن دواء') : l('Search supplies', 'ابحث عن مستلزم'),
    source: _stockOf(medicine),
    onRetry: () => ref.invalidate(stockProvider),
    searchText: (item) => '${item.name} ${item.nameAr}',
    emptyTitle: medicine
        ? l('No medicines in stock yet', 'لا توجد أدوية في المخزون بعد')
        : l('No supplies in stock yet', 'لا توجد مستلزمات في المخزون بعد'),
    row: (context, item, onTap) => PickerRow(
      title: item.label(l),
      subtitle: item.quantity <= 0
          ? l('Out of stock', 'نفد')
          : '${l('In stock', 'المتاح')}: ${item.amount()}',
      figure: l.money(item.price),
      enabled: item.quantity > 0,
      onTap: onTap,
    ),
  );
}

final _stockOf = Provider.autoDispose.family<AsyncValue<List<StockItem>>, bool>(
  (ref, medicine) => ref.watch(stockProvider).whenData((items) => [
        for (final item in items)
          if ((item.category == 'medication') == medicine) item,
      ]),
);

/// What the visit charges for: procedures, supplies used, medicines given.
class ChargesEditor extends ConsumerWidget {
  const ChargesEditor({
    required this.visitId,
    required this.encounter,
    required this.diagnosis,
    super.key,
  });

  final String visitId;
  final Encounter encounter;
  final String diagnosis;

  static const _changes = [Topic.visits, Topic.inventory];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final api = ref.watch(consultApiProvider);

    Future<void> act(Future<void> Function() action) =>
        runAction(context, ref, action, changes: _changes);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Group(
          title: l('Procedures', 'الإجراءات'),
          empty: l('At least one is needed to finish the visit.', 'يلزم إجراء واحد على الأقل لإنهاء الكشف.'),
          addLabel: l('Add a procedure', 'إضافة إجراء'),
          lines: encounter.procedures,
          onAdd: () async {
            final picked = await pickProcedure(context, ref);
            if (picked != null && context.mounted) {
              await act(() => api.addProcedure(visitId, picked.id, 1));
            }
          },
          onQuantity: (line, quantity) =>
              act(() => api.setProcedureQuantity(visitId, line.id, quantity)),
          onRemove: (line) => act(() => api.removeProcedure(visitId, line.id)),
        ),
        _Group(
          title: l('Supplies used', 'مستلزمات مستخدمة'),
          empty: l('Taken from the clinic’s stock.', 'تُخصم من مخزون العيادة.'),
          addLabel: l('Add a supply', 'إضافة مستلزم'),
          lines: encounter.supplies,
          onAdd: () async {
            final picked = await pickStockItem(context, ref, medicine: false);
            if (picked == null || !context.mounted) return;
            final quantity = await askQuantity(
              context,
              title: picked.label(l),
              subtitle: '${l('In stock', 'المتاح')}: ${picked.amount()}',
              max: picked.quantity.floor(),
            );
            if (quantity != null && context.mounted) {
              await act(() => api.addComponent(visitId, picked.id, quantity));
            }
          },
          onRemove: (line) => act(() => api.removeComponent(visitId, line.id)),
        ),
        _Group(
          title: l('Medicines given', 'أدوية مصروفة'),
          empty: l('Handed over from the clinic’s stock.', 'تُصرف من مخزون العيادة.'),
          addLabel: l('Add medicines', 'إضافة أدوية'),
          lines: encounter.medicines,
          onAdd: () => showAppSheet<void>(
            context,
            title: l('Medicines from stock', 'أدوية من المخزون'),
            builder: (_) => _MedicinesForm(visitId: visitId, diagnosis: diagnosis),
          ),
          onRemove: (line) => act(() => api.removeMedicine(visitId, line.id)),
        ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.empty,
    required this.addLabel,
    required this.lines,
    required this.onAdd,
    required this.onRemove,
    this.onQuantity,
  });

  final String title;
  final String empty;
  final String addLabel;
  final List<ChargeLine> lines;
  final VoidCallback onAdd;
  final ValueChanged<ChargeLine> onRemove;
  final void Function(ChargeLine line, int quantity)? onQuantity;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.lg),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.lg, 14, Gap.lg, Gap.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.text.titleMedium!.tint(AppColors.title)),
                  if (lines.isEmpty) Text(empty, style: context.text.bodySmall),
                ],
              ),
            ),
            for (final line in lines) ...[
              const Divider(),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, 10, Gap.sm, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(line.name, style: context.text.titleSmall),
                          if (line.instructions.isNotEmpty)
                            TypedText(line.instructions, style: context.text.bodySmall),
                          Text(
                            onQuantity == null && line.quantity > 1
                                ? '${line.quantity} × ${l.money(line.price)}'
                                : l.money(line.total),
                            style: context.text.bodySmall!.tab.tint(AppColors.navy),
                          ),
                        ],
                      ),
                    ),
                    if (onQuantity != null)
                      QuantityStepper(
                        value: line.quantity,
                        onChanged: (value) => onQuantity!(line, value),
                      ),
                    IconButton(
                      tooltip: l('Remove ${line.name}', 'إزالة ${line.name}'),
                      onPressed: () => onRemove(line),
                      icon: const Icon(AppIcons.x, size: 18, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(),
            AppButton(
              addLabel,
              icon: AppIcons.plus,
              kind: ButtonKind.ghost,
              small: true,
              onPressed: onAdd,
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for a whole number, no higher than what is available.
Future<int?> askQuantity(
  BuildContext context, {
  required String title,
  String? subtitle,
  String? action,
  int max = 9999,
}) =>
    showAppSheet<int>(
      context,
      title: title,
      subtitle: subtitle,
      builder: (_) => _QuantityForm(max: max, action: action),
    );

class _QuantityForm extends StatefulWidget {
  const _QuantityForm({required this.max, this.action});

  final int max;
  final String? action;

  @override
  State<_QuantityForm> createState() => _QuantityFormState();
}

class _QuantityFormState extends State<_QuantityForm> {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController(text: '1');

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _done() {
    if (_form.currentState!.validate()) {
      Navigator.of(context).pop(int.parse(_quantity.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppField(
            label: l.quantity,
            controller: _quantity,
            kind: FieldKind.number,
            maxLength: 6,
            action: TextInputAction.done,
            onSubmitted: _done,
            validator: (value) {
              final number = int.tryParse(value) ?? 0;
              if (number < 1) return l('Enter 1 or more', 'أدخل 1 أو أكثر');
              return number > widget.max
                  ? l('Only ${widget.max} available', 'المتاح ${widget.max} فقط')
                  : null;
            },
          ),
          AppButton(widget.action ?? l.add, onPressed: _done),
        ],
      ),
    );
  }
}

class _MedicineLine {
  _MedicineLine(this.item);

  final StockItem item;
  final dose = TextEditingController();
  final frequency = TextEditingController();
  final duration = TextEditingController();
  int quantity = 1;

  void dispose() {
    dose.dispose();
    frequency.dispose();
    duration.dispose();
  }

  Json toJson() => {
        'inventoryItemId': item.id,
        'quantity': quantity,
        for (final (key, field) in [
          ('dosage', dose),
          ('frequency', frequency),
          ('duration', duration),
        ])
          if (field.text.trim().isNotEmpty) key: field.text.trim(),
      };
}

/// Several medicines at once, so they end up on one prescription.
class _MedicinesForm extends ConsumerStatefulWidget {
  const _MedicinesForm({required this.visitId, required this.diagnosis});

  final String visitId;
  final String diagnosis;

  @override
  ConsumerState<_MedicinesForm> createState() => _MedicinesFormState();
}

class _MedicinesFormState extends ConsumerState<_MedicinesForm> with Submitting {
  final _lines = <_MedicineLine>[];
  final _followup = TextEditingController();
  bool _prescribe = true;

  @override
  void dispose() {
    for (final line in _lines) {
      line.dispose();
    }
    _followup.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final picked = await pickStockItem(context, ref, medicine: true);
    if (picked == null || !mounted) return;
    if (_lines.any((line) => line.item.id == picked.id)) return;
    setState(() => _lines.add(_MedicineLine(picked)));
  }

  Future<void> _save() async {
    final ok = await submit(
      () => ref.read(consultApiProvider).addMedicines(
            widget.visitId,
            [for (final line in _lines) line.toJson()],
            saveAsPrescription: _prescribe,
            diagnosis: widget.diagnosis.isEmpty ? null : widget.diagnosis,
            followup: _followup.text.trim().isEmpty ? null : _followup.text.trim(),
          ),
      changes: const [Topic.visits, Topic.inventory, Topic.prescriptions],
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        submitNotice,
        for (final line in _lines)
          Padding(
            key: ObjectKey(line),
            padding: const EdgeInsets.only(bottom: Gap.md),
            child: _lineCard(l, line),
          ),
        AppButton(
          _lines.isEmpty ? l('Choose a medicine', 'اختيار دواء') : l('Add another', 'إضافة دواء آخر'),
          icon: AppIcons.plus,
          kind: ButtonKind.secondary,
          small: true,
          onPressed: _add,
        ),
        if (_lines.isNotEmpty) ...[
          const SizedBox(height: Gap.lg),
          AppCard(
            padding: EdgeInsets.zero,
            child: SwitchRow(
              title: l('Also write a prescription', 'كتابة روشتة أيضًا'),
              subtitle: l('It can be sent on WhatsApp later', 'يمكن إرسالها عبر واتساب لاحقًا'),
              value: _prescribe,
              onChanged: (value) => setState(() => _prescribe = value),
            ),
          ),
          const SizedBox(height: Gap.lg),
          if (_prescribe)
            AppField(
              label: l('Instructions for the patient', 'تعليمات للمريض'),
              controller: _followup,
              optional: true,
              maxLength: 500,
              action: TextInputAction.done,
            ),
          AppButton(
            l('Add to the visit', 'إضافة إلى الكشف'),
            busy: busy,
            onPressed: _save,
          ),
        ],
      ],
    );
  }

  Widget _lineCard(L10n l, _MedicineLine line) {
    Widget small(String label, TextEditingController controller, String hint) => AppField(
          label: label,
          controller: controller,
          hint: hint,
          optional: true,
          showOptional: false,
          maxLength: 100,
        );
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(line.item.label(l), style: context.text.titleSmall),
                    Text(
                      '${l('In stock', 'المتاح')}: ${line.item.amount()}',
                      style: context.text.bodySmall!.tab,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l('Remove', 'إزالة'),
                onPressed: () => setState(() => _lines.remove(line)),
                icon: const Icon(AppIcons.x, size: 18, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          Row(
            children: [
              Expanded(child: small(l('Dose', 'الجرعة'), line.dose, l('1 tablet', 'قرص'))),
              const SizedBox(width: Gap.md),
              Expanded(
                child: small(l('How often', 'التكرار'), line.frequency, l('Twice a day', 'مرتين يوميًا')),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: small(l('For how long', 'المدة'), line.duration, l('5 days', '5 أيام'))),
              const SizedBox(width: Gap.md),
              Expanded(
                child: FieldLabel(
                  l.quantity,
                  child: QuantityStepper(
                    value: line.quantity,
                    max: line.item.quantity.floor(),
                    onChanged: (value) => setState(() => line.quantity = value),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
