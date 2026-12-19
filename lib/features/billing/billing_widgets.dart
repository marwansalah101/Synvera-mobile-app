import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/ids.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import 'billing_data.dart';

/// Names the services an invoice was written for. The server stores the two
/// visit fees in English.
String serviceLabel(L10n l, String? service) => switch (service) {
      null => l('Visit', 'كشف'),
      'Consultation' => l('Consultation', 'كشف'),
      'Follow-up' => l('Follow-up', 'متابعة'),
      _ => service,
    };

class InvoiceTile extends StatelessWidget {
  const InvoiceTile(this.invoice, {this.showPatient = true, super.key});

  final Invoice invoice;
  final bool showPatient;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final status = invoice.status;
    final service = serviceLabel(l, invoice.service);
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/invoice/${invoice.id}'),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  showPatient ? invoice.patient.label(l) : service,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
                Text(
                  [l.dayShortIso(invoice.date), if (showPatient) service].join('  ·  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall!.tab,
                ),
                if (invoice.refundRequested)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Pill(l('Refund requested', 'طلب استرداد'), tone: Tone.warning),
                  ),
              ],
            ),
          ),
          const SizedBox(width: Gap.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(l.money(invoice.amount), style: context.text.titleSmall!.tab),
              const SizedBox(height: 4),
              Pill(
                status == InvoiceStatus.partial
                    ? l('${l.money(invoice.remaining)} left', 'متبقي ${l.money(invoice.remaining)}')
                    : status.label(l),
                tone: status.tone,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Collects all or part of what an invoice still owes.
Future<void> showCollectPayment(BuildContext context, InvoiceDetail invoice) => showAppSheet(
      context,
      title: context.l('Collect payment', 'تحصيل دفعة'),
      subtitle: '${invoice.patient.label(context.l)}  ·  '
          '${context.l('${context.l.money(invoice.remaining)} left', 'متبقي ${context.l.money(invoice.remaining)}')}',
      builder: (_) => _CollectForm(invoice),
    );

class _CollectForm extends ConsumerStatefulWidget {
  const _CollectForm(this.invoice);

  final InvoiceDetail invoice;

  @override
  ConsumerState<_CollectForm> createState() => _CollectFormState();
}

class _CollectFormState extends ConsumerState<_CollectForm> with Submitting {
  final _form = GlobalKey<FormState>();

  /// The same for every attempt, so a retry never collects twice.
  final _id = newId();
  late final _amount = TextEditingController(text: plainNumber(widget.invoice.remaining));
  final _insurer = TextEditingController();
  String _method = 'cash';
  late DateTime _due = _firstDue();

  DateTime _firstDue() {
    final today = dateOnly(cairoNow());
    final due = parseDay(widget.invoice.dueDate);
    return due == null || due.isBefore(today) ? today.add(const Duration(days: 7)) : due;
  }

  num get _entered => num.tryParse(_amount.text) ?? 0;
  bool get _leavesDebt => _entered < widget.invoice.remaining;

  @override
  void dispose() {
    _amount.dispose();
    _insurer.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final amount = _entered;
    final insurer = _insurer.text.trim();
    final ok = await submit(
      () => ref.read(billingApiProvider).collect(
            _id,
            widget.invoice.id,
            PaymentInput(
              amount: amount,
              method: _method,
              dueDate: _leavesDebt ? isoDay(_due) : null,
              insurer: insurer.isEmpty ? null : insurer,
              insuredAmount: amount,
            ),
          ),
      changes: const [Topic.billing, Topic.patients],
    );
    if (!ok || !mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(
      content: Text(l('${l.money(amount)} collected', 'تم تحصيل ${l.money(amount)}')),
    ));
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
            label: l.amount,
            controller: _amount,
            kind: FieldKind.decimal,
            suffix: l('EGP', 'ج.م'),
            onChanged: (_) => setState(() {}),
            validator: (value) => amountError(l, value, max: widget.invoice.remaining),
          ),
          FieldLabel(
            l('Paid by', 'طريقة الدفع'),
            child: ChoiceRow(
              options: {for (final method in paymentMethods) method: paymentMethodLabel(l, method)},
              value: _method,
              onChanged: (value) => setState(() => _method = value),
            ),
          ),
          if (_method == 'insurance')
            AppField(
              label: l('Insurance company', 'شركة التأمين'),
              controller: _insurer,
              optional: true,
              maxLength: 200,
            ),
          if (_leavesDebt)
            DateField(
              label: l('The rest is due on', 'موعد سداد الباقي'),
              value: _due,
              first: dateOnly(cairoNow()),
              onChanged: (day) => setState(() => _due = day),
            ),
          AppButton(
            l('Collect ${l.money(_entered)}', 'تحصيل ${l.money(_entered)}'),
            busy: busy,
            onPressed: _entered > 0 ? _save : null,
          ),
        ],
      ),
    );
  }
}

/// Text for an amount field, without separators.
String plainNumber(num value) => formatNumber(value).replaceAll(',', '');

String? amountError(L10n l, String value, {num? max}) {
  final amount = num.tryParse(value) ?? 0;
  if (amount <= 0) return l('Enter an amount above zero', 'أدخل مبلغًا أكبر من صفر');
  if (max != null && amount > max) {
    return l('The most you can enter is ${l.money(max)}', 'أقصى مبلغ ${l.money(max)}');
  }
  return null;
}

/// Refunds a payment, or asks the owner to.
Future<void> showRefund(
  BuildContext context,
  InvoiceDetail invoice, {
  required bool asksOwner,
}) =>
    showAppSheet(
      context,
      title: asksOwner
          ? context.l('Ask for a refund', 'طلب استرداد')
          : context.l('Refund payment', 'رد المبلغ'),
      subtitle: invoice.patient.label(context.l),
      builder: (_) => _RefundForm(invoice, asksOwner: asksOwner),
    );

class _RefundForm extends ConsumerStatefulWidget {
  const _RefundForm(this.invoice, {required this.asksOwner});

  final InvoiceDetail invoice;
  final bool asksOwner;

  @override
  ConsumerState<_RefundForm> createState() => _RefundFormState();
}

class _RefundFormState extends ConsumerState<_RefundForm> with Submitting {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(text: plainNumber(widget.invoice.refundable));
  final _reason = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final amount = num.parse(_amount.text);
    final reason = _reason.text.trim();
    final api = ref.read(billingApiProvider);
    if (!widget.asksOwner) {
      final sure = await confirm(
        context,
        title: l('Refund ${l.money(amount)}?', 'رد ${l.money(amount)}؟'),
        message: l('Give the money back first. A refund cannot be undone.',
            'سلّم المبلغ للمريض أولًا. لا يمكن التراجع عن الاسترداد.'),
        action: l('Refund', 'رد المبلغ'),
        danger: true,
      );
      if (!sure || !mounted) return;
    }
    final ok = await submit(
      () => widget.asksOwner
          ? api.requestRefund(widget.invoice.id, amount, reason)
          : api.refund(widget.invoice.id, amount, reason),
      changes: const [Topic.billing, Topic.patients],
    );
    if (!ok || !mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(
      content: Text(widget.asksOwner
          ? l('Request sent to the owner', 'تم إرسال الطلب إلى المالك')
          : l('${l.money(amount)} refunded', 'تم رد ${l.money(amount)}')),
    ));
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
            label: l.amount,
            controller: _amount,
            kind: FieldKind.decimal,
            suffix: l('EGP', 'ج.م'),
            validator: (value) => amountError(l, value, max: widget.invoice.refundable),
          ),
          AppField(
            label: l.reason,
            controller: _reason,
            kind: FieldKind.multiline,
            maxLength: 500,
          ),
          AppButton(
            widget.asksOwner ? l('Send request', 'إرسال الطلب') : l('Refund', 'رد المبلغ'),
            icon: widget.asksOwner ? AppIcons.paperPlaneTilt : AppIcons.arrowUUpLeft,
            kind: widget.asksOwner ? ButtonKind.primary : ButtonKind.danger,
            busy: busy,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
