import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
import '../consult/charges.dart';
import '../consult/consult_data.dart';
import '../schedule/booking_screens.dart';
import '../schedule/pickers.dart';
import 'billing_data.dart';
import 'billing_widgets.dart';

/// The refund request waiting on an invoice. Only the list carries it.
final _refundRequestProvider = Provider.autoDispose.family<Invoice?, String>((ref, id) {
  final invoices = ref.watch(invoicesProvider((status: null, search: ''))).value;
  return invoices?.where((invoice) => invoice.id == id && invoice.refundRequested).firstOrNull;
});

class InvoiceScreen extends ConsumerWidget {
  const InvoiceScreen(this.invoiceId, {super.key});

  final String invoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final value = ref.watch(invoiceProvider(invoiceId));
    final request = ref.watch(_refundRequestProvider(invoiceId));
    final invoice = value.value;
    final collects = viewer.can(Permission.logPayments) && (invoice?.remaining ?? 0) > 0;
    return AppPage(
      title: l('Invoice', 'فاتورة'),
      subtitle: invoice?.number,
      onRefresh: () => ref.refresh(invoiceProvider(invoiceId).future),
      bottom: collects
          ? AppButton(
              l('Collect payment', 'تحصيل دفعة'),
              icon: AppIcons.handCoins,
              onPressed: () => showCollectPayment(context, invoice!),
            )
          : null,
      children: [
        AsyncView(
          value: value,
          onRetry: () => ref.invalidate(invoiceProvider(invoiceId)),
          builder: (invoice) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (request != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.lg),
                  child: _RefundRequest(request, answers: viewer.isManager),
                ),
              _Totals(invoice),
              const SizedBox(height: Gap.lg),
              _Details(invoice),
              if (invoice.activity.isNotEmpty) ...[
                SectionHeader(l('Payments', 'المدفوعات')),
                RowGroup(
                  children: [
                    for (final entry in invoice.activity)
                      LinkRow(
                        icon: entry.refund ? AppIcons.arrowUUpLeft : AppIcons.handCoins,
                        title: entry.refund
                            ? l('Refund', 'استرداد')
                            : paymentMethodLabel(l, entry.method),
                        subtitle: [l.moment(entry.at), ?entry.reason].join('\n'),
                        trailing: Text(
                          entry.refund ? '-${l.money(entry.amount)}' : l.money(entry.amount),
                          style: context.text.titleSmall!.tab,
                        ),
                      ),
                  ],
                ),
              ],
              if (_canRefund(viewer.isManager, viewer.can(Permission.viewBilling), invoice) &&
                  request == null)
                Padding(
                  padding: const EdgeInsets.only(top: Gap.lg),
                  child: AppButton(
                    viewer.isManager
                        ? l('Refund payment', 'رد المبلغ')
                        : l('Ask for a refund', 'طلب استرداد'),
                    icon: AppIcons.arrowUUpLeft,
                    kind: ButtonKind.secondary,
                    onPressed: () =>
                        showRefund(context, invoice, asksOwner: !viewer.isManager),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Staff may only ask once an invoice is fully paid.
  static bool _canRefund(bool manager, bool seesBilling, InvoiceDetail invoice) =>
      invoice.refundable > 0 && (manager || (seesBilling && invoice.status == InvoiceStatus.paid));
}

class _Totals extends StatelessWidget {
  const _Totals(this.invoice);

  final InvoiceDetail invoice;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l('Total', 'الإجمالي'), style: context.text.labelMedium),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(l.money(invoice.total), style: context.text.displaySmall!.tab),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Gap.sm),
              Pill(invoice.status.label(l), tone: invoice.status.tone),
            ],
          ),
          const Divider(height: Gap.xl),
          DetailRow(l('Paid', 'المدفوع'), l.money(invoice.paid)),
          if (invoice.refunded > 0)
            DetailRow(l('Refunded', 'المسترد'), '-${l.money(invoice.refunded)}'),
          if (invoice.remaining > 0)
            DetailRow(
              l('Left to pay', 'المتبقي'),
              l.money(invoice.remaining),
              strong: true,
              color: AppColors.warning,
            ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details(this.invoice);

  final InvoiceDetail invoice;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final patientId = invoice.patient.id;
    final doctor = invoice.doctor.label(l);
    final visitId = invoice.visitId;
    return Column(
      children: [
        AppCard(
          child: Column(
            children: [
              DetailRow(l.date, l.dayIso(invoice.date)),
              DetailRow(l('For', 'مقابل'), serviceLabel(l, invoice.service)),
              if (doctor.isNotEmpty) DetailRow(l.doctor, doctor),
              if (invoice.remaining > 0 && invoice.dueDate != null)
                DetailRow(l('Due on', 'تاريخ الاستحقاق'), l.dayIso(invoice.dueDate)),
              if (invoice.receipt != null)
                DetailRow(l('Receipt', 'رقم الإيصال'), invoice.receipt!, ltr: true),
            ],
          ),
        ),
        const SizedBox(height: Gap.lg),
        RowGroup(
          children: [
            LinkRow(
              icon: AppIcons.user,
              title: invoice.patient.label(l),
              subtitle: l('Patient file', 'ملف المريض'),
              onTap: patientId == null ? null : () => context.push('/patient/$patientId'),
            ),
            if (visitId != null && patientId != null)
              LinkRow(
                icon: AppIcons.stethoscope,
                title: l('Visit details', 'تفاصيل الزيارة'),
                onTap: () => context.push('/visit/$visitId/summary?patientId=$patientId'),
              ),
          ],
        ),
      ],
    );
  }
}

class _RefundRequest extends ConsumerStatefulWidget {
  const _RefundRequest(this.invoice, {required this.answers});

  final Invoice invoice;
  final bool answers;

  @override
  ConsumerState<_RefundRequest> createState() => _RefundRequestState();
}

class _RefundRequestState extends ConsumerState<_RefundRequest> with Submitting {
  Future<void> _answer({required bool accept}) async {
    final l = context.l;
    final amount = l.money(widget.invoice.refundRequestAmount);
    if (accept) {
      final sure = await confirm(
        context,
        title: l('Refund $amount?', 'رد $amount؟'),
        message: l('The invoice is refunded at once. This cannot be undone.',
            'سيتم رد المبلغ على الفاتورة فورًا. لا يمكن التراجع عن ذلك.'),
        action: l('Refund', 'رد المبلغ'),
        danger: true,
      );
      if (!sure || !mounted) return;
    }
    await submit(
      () => ref.read(billingApiProvider).answerRefundRequest(widget.invoice.id, accept: accept),
      changes: const [Topic.billing, Topic.patients, Topic.notifications],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final reason = widget.invoice.refundRequestReason;
    return AppCard(
      color: AppColors.warningTint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l('Refund of ${l.money(widget.invoice.refundRequestAmount)} requested',
                'مطلوب استرداد ${l.money(widget.invoice.refundRequestAmount)}'),
            style: context.text.titleMedium!.tab.tint(AppColors.title),
          ),
          if (reason != null) TypedText(reason, style: context.text.bodyMedium),
          if (!widget.answers)
            Text(l('Waiting for the owner', 'في انتظار رد المالك'), style: context.text.bodySmall),
          if (widget.answers) ...[
            const SizedBox(height: Gap.md),
            submitNotice,
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    l('Decline', 'رفض'),
                    kind: ButtonKind.secondary,
                    small: true,
                    onPressed: busy ? null : () => _answer(accept: false),
                  ),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: AppButton(
                    l('Refund', 'رد المبلغ'),
                    small: true,
                    busy: busy,
                    onPressed: () => _answer(accept: true),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Writes an invoice outside a visit. The server adds the clinic's own visit
/// fee, so the total is only known once saved and payment is taken after that.
class NewInvoiceScreen extends ConsumerStatefulWidget {
  const NewInvoiceScreen({this.draft = const BookingDraft(), super.key});

  final BookingDraft draft;

  @override
  ConsumerState<NewInvoiceScreen> createState() => _NewInvoiceScreenState();
}

class _NewInvoiceScreenState extends ConsumerState<NewInvoiceScreen> with Submitting {
  final _id = newId();
  late String? _patientId = widget.draft.patientId;
  late String? _patientName = widget.draft.patientName;
  String _fee = 'consultation';
  final _lines = <Procedure, int>{};
  late DateTime _due = dateOnly(cairoNow());

  Future<void> _addProcedure() async {
    final picked = await pickProcedure(context, ref);
    if (picked == null || !mounted) return;
    if (_lines.keys.any((item) => item.id == picked.id)) return;
    setState(() => _lines[picked] = 1);
  }

  Future<void> _save() async {
    final ok = await submit(
      () => ref.read(billingApiProvider).create(
            id: _id,
            patientId: _patientId!,
            visitFeeType: _fee == 'none' ? null : _fee,
            procedures: {for (final entry in _lines.entries) entry.key.id: entry.value},
            date: cairoToday(),
            payment: PaymentInput(amount: 0, method: 'cash', dueDate: isoDay(_due)),
          ),
      changes: const [Topic.billing, Topic.patients],
    );
    if (ok && mounted) context.pushReplacement('/invoice/$_id');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final procedures = _lines.entries.fold<num>(0, (sum, e) => sum + e.key.price * e.value);
    final ready = _patientId != null && (_fee != 'none' || _lines.isNotEmpty);
    return AppPage(
      title: l('New invoice', 'فاتورة جديدة'),
      bottom: AppButton(
        l('Create invoice', 'إنشاء الفاتورة'),
        busy: busy,
        onPressed: ready ? _save : null,
      ),
      children: [
        submitNotice,
        PatientField(
          name: _patientName,
          onPicked: (patient) => setState(() {
            _patientId = patient.id;
            _patientName = patient.label(l);
          }),
        ),
        FieldLabel(
          l('Visit fee', 'رسوم الكشف'),
          child: ChoiceRow(
            options: {
              'consultation': l('Consultation', 'كشف'),
              'follow_up': l('Follow-up', 'متابعة'),
              'none': l('No fee', 'بدون رسوم'),
            },
            value: _fee,
            onChanged: (value) => setState(() => _fee = value),
          ),
        ),
        FieldLabel(
          l('Procedures', 'الإجراءات'),
          optional: _fee != 'none',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final MapEntry(key: item, value: quantity) in _lines.entries)
                Padding(
                  key: ValueKey(item.id),
                  padding: const EdgeInsets.only(bottom: Gap.sm),
                  child: AppCard(
                    padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 4, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name, style: context.text.titleSmall),
                              Text(
                                l.money(item.price * quantity),
                                style: context.text.bodySmall!.tab,
                              ),
                            ],
                          ),
                        ),
                        QuantityStepper(
                          value: quantity,
                          max: 100,
                          onChanged: (value) => setState(() => _lines[item] = value),
                        ),
                        IconButton(
                          tooltip: l('Remove', 'إزالة'),
                          onPressed: () => setState(() => _lines.remove(item)),
                          icon: const Icon(AppIcons.x, size: 18, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              AppButton(
                l('Add a procedure', 'إضافة إجراء'),
                icon: AppIcons.plus,
                kind: ButtonKind.secondary,
                small: true,
                onPressed: _addProcedure,
              ),
            ],
          ),
        ),
        DateField(
          label: l('Payment due by', 'موعد السداد'),
          value: _due,
          first: dateOnly(cairoNow()),
          onChanged: (day) => setState(() => _due = day),
        ),
        Notice(
          _fee == 'none'
              ? l('Total ${l.money(procedures)}. You can collect it on the next screen.',
                  'الإجمالي ${l.money(procedures)}. يمكنك التحصيل في الشاشة التالية.')
              : _lines.isEmpty
                  ? l('The clinic’s own visit fee is used. You can collect it on the next screen.',
                      'تُستخدم رسوم الكشف المحددة للعيادة. يمكنك التحصيل في الشاشة التالية.')
                  : l('${l.money(procedures)} plus the clinic’s visit fee. You can collect it on the next screen.',
                      '${l.money(procedures)} بالإضافة إلى رسوم الكشف. يمكنك التحصيل في الشاشة التالية.'),
        ),
      ],
    );
  }
}
