import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/data.dart';
import '../../core/i18n.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';
import '../../widgets/basics.dart';
import '../schedule/schedule_data.dart';

/// Today's money, as the billing screen shows it.
class BillingSummary {
  BillingSummary.from(Json json)
      : collected = json.number('todayRevenue'),
        payments = json.integer('paymentsCount'),
        unpaid = json.number('outstandingToday'),
        unpaidCount = json.integer('unpaidCount'),
        expenses = json.number('totalExpenses'),
        net = json.number('netRevenue'),
        byMethod = {
          for (final method in paymentMethods)
            method: json.object('collectedByMethod')?.number(method) ?? 0,
        };

  final num collected;
  final int payments;
  final num unpaid;
  final int unpaidCount;
  final num expenses;
  final num net;
  final Map<String, num> byMethod;
}

const paymentMethods = ['cash', 'card', 'insurance'];

String paymentMethodLabel(L10n l, String? method) => switch (method) {
      'cash' => l('Cash', 'نقدي'),
      'card' => l('Card', 'بطاقة'),
      'insurance' => l('Insurance', 'تأمين'),
      _ => l('Not paid', 'لم يُدفع'),
    };

enum InvoiceStatus {
  paid,
  partial,
  unpaid,
  refunded;

  String label(L10n l) => switch (this) {
        paid => l('Paid', 'مدفوعة'),
        partial => l('Part paid', 'مدفوعة جزئيًا'),
        unpaid => l('Unpaid', 'غير مدفوعة'),
        refunded => l('Refunded', 'مستردة'),
      };

  Tone get tone => switch (this) {
        paid => Tone.success,
        partial || unpaid => Tone.warning,
        refunded => Tone.neutral,
      };
}

/// An invoice as it appears in a list.
class Invoice {
  Invoice.from(Json json, {PersonRef? patient})
      : id = json.text('id'),
        number = json.str('invoice_no'),
        date = json.text('date'),
        amount = json.number('amount'),
        paid = json.number('amount_paid'),
        refunded = json.number('refunded_amount'),
        method = json.str('method'),
        service = json.str('service_type'),
        dueDate = json.str('due_date'),
        visitId = json.str('visit_id'),
        _status = json.str('status'),
        refundRequested = json.str('refund_request_status') == 'pending',
        refundRequestAmount = json.number('refund_request_amount'),
        refundRequestReason = json.str('refund_request_reason'),
        hasPatient = patient != null || json.object('patient') != null,
        patient = patient ?? PersonRef.from(json.object('patient'), id: json.str('patient_id'));

  final String id;
  final String? number;
  final String date;
  final num amount;
  final num paid;
  final num refunded;
  final String? method;
  final String? service;
  final String? dueDate;
  final String? visitId;
  final String? _status;
  final bool refundRequested;
  final num refundRequestAmount;
  final String? refundRequestReason;

  /// Searching returns invoices of other patients with the patient left out.
  final bool hasPatient;
  final PersonRef patient;

  num get remaining => amount > paid ? amount - paid : 0;

  InvoiceStatus get status => switch (_status) {
        'refunded' => InvoiceStatus.refunded,
        'paid' => InvoiceStatus.paid,
        _ => paid > 0 ? InvoiceStatus.partial : InvoiceStatus.unpaid,
      };
}

/// One invoice with its payments and refunds.
class InvoiceDetail {
  InvoiceDetail.from(Json json)
      : id = json.text('id'),
        number = json.str('invoiceNo'),
        date = json.text('date'),
        rawStatus = json.str('status'),
        patient = PersonRef.from(json.object('patient')),
        total = json.object('summary')?.number('invoiceTotal') ?? 0,
        paid = json.object('summary')?.number('amountPaid') ?? 0,
        refunded = json.object('summary')?.number('refundedAmount') ?? 0,
        remaining = json.object('summary')?.number('outstanding') ?? 0,
        service = json.object('details')?.str('service'),
        method = json.object('details')?.str('paymentMethod'),
        receipt = json.object('details')?.str('receiptNo'),
        dueDate = json.object('details')?.str('dueDate'),
        doctor = PersonRef.from(json.object('details')?.object('doctor')),
        visitId = json.object('details')?.str('visitId'),
        activity = [
          for (final row in json.rows('activity'))
            (
              refund: row.str('direction') == 'out',
              amount: row.number('amount'),
              method: row.str('method'),
              reason: row.str('reason'),
              at: row.time('createdAt'),
            ),
        ];

  final String id;
  final String? number;
  final String date;
  final String? rawStatus;
  final PersonRef patient;
  final num total;
  final num paid;
  final num refunded;
  final num remaining;
  final String? service;
  final String? method;
  final String? receipt;
  final String? dueDate;
  final PersonRef doctor;
  final String? visitId;
  final List<({bool refund, num amount, String? method, String? reason, DateTime? at})> activity;

  num get refundable => paid > refunded ? paid - refunded : 0;

  InvoiceStatus get status => switch (rawStatus) {
        'refunded' => InvoiceStatus.refunded,
        'paid' => InvoiceStatus.paid,
        _ => paid > 0 ? InvoiceStatus.partial : InvoiceStatus.unpaid,
      };
}

const expenseCategories = [
  'supplies', 'maintenance', 'utilities', 'salaries', 'equipment', 'other', //
];

String expenseCategoryLabel(L10n l, String category) => switch (category) {
      'supplies' => l('Supplies', 'مستلزمات'),
      'maintenance' => l('Maintenance', 'صيانة'),
      'utilities' => l('Utilities', 'مرافق'),
      'salaries' => l('Salaries', 'رواتب'),
      'equipment' => l('Equipment', 'أجهزة'),
      _ => l('Other', 'أخرى'),
    };

class Expense {
  Expense.from(Json json)
      : id = json.text('id'),
        date = json.text('date'),
        category = json.text('category', 'other'),
        description = json.text('description'),
        amount = json.number('amount');

  final String id;
  final String date;
  final String category;
  final String description;
  final num amount;
}

/// How a payment was made.
class PaymentInput {
  const PaymentInput({
    required this.amount,
    required this.method,
    this.dueDate,
    this.insurer,
    this.insuredAmount,
  });

  final num amount;
  final String method;

  /// Required by the API while part of the invoice stays unpaid.
  final String? dueDate;
  final String? insurer;
  final num? insuredAmount;

  Json toJson() => {
        'dueDate': ?dueDate,
        if (method == 'insurance') ...{
          'insuranceProvider': ?insurer,
          'insuranceAmount': ?insuredAmount,
        },
      };
}

class BillingApi {
  const BillingApi(this._api);

  final ApiClient _api;

  Future<BillingSummary> summary() async => BillingSummary.from(
      asJson(await _api.get('/api/Billing/Billingsummary'))?.object('summary') ?? const {});

  Future<List<Invoice>> invoices({String? status, String search = ''}) async {
    final term = search.replaceAll(RegExp('[,()]'), ' ').trim();
    final json = asJson(await _api.get('/api/Billing/invoices', query: {
      'status': status,
      'search': term,
    }));
    return [
      for (final row in json?.rows('invoices') ?? const <Json>[])
        if (Invoice.from(row) case final invoice when invoice.hasPatient || term.isEmpty) invoice,
    ];
  }

  Future<InvoiceDetail> invoice(String id) async => InvoiceDetail.from(
      asJson(await _api.get('/api/Billing/invoices/$id'))?.object('invoice') ?? const {});

  Future<void> create({
    required String id,
    required String patientId,
    required String? visitFeeType,
    required Map<String, int> procedures,
    required String date,
    required PaymentInput payment,
  }) =>
      _api.post('/api/Billing/invoices', {
        'id': id,
        'patientId': patientId,
        'visitFeeType': ?visitFeeType,
        'items': [
          for (final entry in procedures.entries)
            {'procedureId': entry.key, 'quantity': entry.value},
        ],
        'date': date,
        'amountPaid': payment.amount,
        'paymentMethod': payment.amount == 0 ? 'unpaid' : payment.method,
        ...payment.toJson(),
      });

  Future<void> collect(String id, String invoiceId, PaymentInput payment) =>
      _api.post('/api/Billing/payments', {
        'id': id,
        'invoiceId': invoiceId,
        'amount': payment.amount,
        'method': payment.method,
        ...payment.toJson(),
      });

  Future<void> refund(String invoiceId, num amount, String reason) =>
      _api.post('/api/Billing/refunds', {
        'invoiceId': invoiceId,
        'amount': amount,
        'reason': reason,
      });

  Future<void> requestRefund(String invoiceId, num amount, String reason) =>
      _api.post('/api/Billing/refund-requests', {
        'invoiceId': invoiceId,
        'amount': amount,
        'reason': reason,
      });

  Future<void> answerRefundRequest(String invoiceId, {required bool accept}) =>
      _api.patch('/api/Billing/refund-requests/$invoiceId', {
        'decision': accept ? 'accept' : 'reject',
      });

  Future<List<Expense>> expenses() async => [
        for (final row in asJson(await _api.get('/api/Billing/expenses'))?.rows('expenses') ??
            const <Json>[])
          Expense.from(row),
      ];

  Future<void> saveExpense(String id, Json fields, {required bool isNew}) => isNew
      ? _api.post('/api/Billing/expenses', {'id': id, ...fields})
      : _api.patch('/api/Billing/expenses/$id', fields);

  Future<void> deleteExpense(String id) => _api.delete('/api/Billing/expenses/$id');
}

final billingApiProvider = Provider((ref) => BillingApi(ref.watch(apiProvider)));

final billingSummaryProvider = FutureProvider.autoDispose<BillingSummary>((ref) {
  ref.dependsOn([Topic.billing]);
  return ref.watch(billingApiProvider).summary();
});

final invoicesProvider =
    FutureProvider.autoDispose.family<List<Invoice>, ({String? status, String search})>(
  (ref, query) {
    ref.dependsOn([Topic.billing]);
    return ref.watch(billingApiProvider).invoices(status: query.status, search: query.search);
  },
);

final invoiceProvider = FutureProvider.autoDispose.family<InvoiceDetail, String>((ref, id) {
  ref.dependsOn([Topic.billing]);
  return ref.watch(billingApiProvider).invoice(id);
});

final expensesProvider = FutureProvider.autoDispose<List<Expense>>((ref) {
  ref.dependsOn([Topic.billing]);
  return ref.watch(billingApiProvider).expenses();
});
