import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/data.dart';
import '../../core/i18n.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';
import '../../widgets/basics.dart';
import '../schedule/schedule_data.dart';

const planStatuses = ['active', 'overdue', 'completed', 'cancelled'];

(String, Tone) planStatusLabel(L10n l, String status) => switch (status) {
      'active' => (l('Active', 'جارية'), Tone.info),
      'overdue' => (l('Overdue', 'متأخرة'), Tone.warning),
      'completed' => (l('Completed', 'مكتملة'), Tone.success),
      'cancelled' => (l('Cancelled', 'ملغاة'), Tone.neutral),
      _ => (status, Tone.neutral),
    };

(String, Tone) sessionStatusLabel(L10n l, String status) => switch (status) {
      'done' => (l('Done', 'تمت'), Tone.success),
      'current' => (l('Today', 'اليوم'), Tone.info),
      'overdue' => (l('Missed', 'فاتت'), Tone.warning),
      'cancelled' => (l('Cancelled', 'ملغاة'), Tone.neutral),
      'unscheduled' => (l('Not booked', 'غير محجوزة'), Tone.neutral),
      _ => (l('Booked', 'محجوزة'), Tone.navy),
    };

String cadenceLabel(L10n l, String? cadence) => switch (cadence) {
      'weekly' => l('Every week', 'كل أسبوع'),
      'biweekly' => l('Every two weeks', 'كل أسبوعين'),
      'monthly' => l('Every month', 'كل شهر'),
      _ => '',
    };

class TreatmentPlan {
  TreatmentPlan.from(Json json)
      : id = json.text('id'),
        name = json.str('name'),
        cadence = json.str('cadence'),
        status = json.text('status', 'active'),
        done = json.integer('sessions_done'),
        total = json.integer('sessions_total'),
        nextDate = json.str('next_session_date'),
        instructions = json.str('instructions'),
        sessionStatuses = json.strings('session_statuses'),
        patient = PersonRef.from(json.object('visits')?.object('patients')),
        doctor = PersonRef.from(json.object('visits')?.object('profiles'));

  final String id;
  final String? name;
  final String? cadence;
  final String status;
  final int done;
  final int total;
  final String? nextDate;
  final String? instructions;
  final List<String> sessionStatuses;
  final PersonRef patient;
  final PersonRef doctor;

  String label(L10n l) => name ?? l('Treatment plan', 'خطة علاج');
}

class PlanSession {
  PlanSession.from(Json json)
      : id = json.text('id'),
        number = json.integer('session_number'),
        name = json.str('name'),
        status = json.text('status', 'upcoming'),
        date = json.object('appointments')?.str('date'),
        time = json.object('appointments')?.str('time');

  final String id;
  final int number;
  final String? name;
  final String status;
  final String? date;
  final String? time;
}

class PlanDetail {
  PlanDetail.from(Json json)
      : plan = TreatmentPlan.from(json.object('plan') ?? const {}),
        sessions = [for (final row in json.rows('sessions')) PlanSession.from(row)],
        invoiceId = json.object('billing')?.str('id'),
        invoiceTotal = json.object('billing')?.number('amount') ?? 0,
        due = json.object('billing')?.number('due_amount') ?? 0;

  final TreatmentPlan plan;
  final List<PlanSession> sessions;
  final String? invoiceId;
  final num invoiceTotal;
  final num due;
}

const followUpStatuses = ['open', 'completed', 'missed', 'cancelled'];

class FollowUp {
  FollowUp.from(Json json)
      : id = json.text('id'),
        reason = json.text('reason'),
        note = json.str('note'),
        dueDate = json.text('due_date'),
        outcome = json.str('outcome_status'),
        outcomeReason = json.str('outcome_reason'),
        needsBooking = json.flag('requires_appointment'),
        appointmentId = json.str('appointment_id'),
        assignee = json.object('assignee')?.str('name'),
        patient = PersonRef.from(json.object('patient'), id: json.str('patient_id')),
        doctor = PersonRef.from(json.object('originating_doctor'));

  final String id;
  final String reason;
  final String? note;
  final String dueDate;

  /// Null while the follow-up is still open.
  final String? outcome;
  final String? outcomeReason;
  final bool needsBooking;
  final String? appointmentId;
  final String? assignee;
  final PersonRef patient;
  final PersonRef doctor;

  bool get isOpen => outcome == null;

  (String, Tone) status(L10n l, String today) => switch (outcome) {
        'completed' => (l('Completed', 'مكتملة'), Tone.success),
        'missed' => (l('Missed', 'فاتت'), Tone.neutral),
        'cancelled' => (l('Cancelled', 'ملغاة'), Tone.neutral),
        _ when dueDate.compareTo(today) < 0 => (l('Overdue', 'متأخرة'), Tone.warning),
        _ when dueDate.startsWith(today) => (l('Due today', 'مستحقة اليوم'), Tone.info),
        _ => (l('Open', 'مفتوحة'), Tone.navy),
      };
}

class PlansApi {
  const PlansApi(this._api);

  final ApiClient _api;

  static const plansPageSize = 20;
  static const followUpsPageSize = 50;

  Future<Paged<TreatmentPlan>> plans({String? status, String search = '', int page = 1}) async {
    final json = asJson(await _api.get('/api/treatment-plans', query: {
          'status': status,
          'search': search.trim(),
          'page': page,
        })) ??
        const {};
    final total = json.integer('total');
    return Paged(
      [for (final row in json.rows('treatmentPlans')) TreatmentPlan.from(row)],
      total: total,
      hasMore: page * plansPageSize < total,
    );
  }

  Future<PlanDetail> plan(String id) async =>
      PlanDetail.from(asJson(await _api.get('/api/treatment-plans/$id')) ?? const {});

  /// Returns the numbers of the sessions that found no free time.
  Future<List<int>> createPlan({
    required String visitId,
    required int sessions,
    required String cadence,
    required String startDate,
    String? name,
    String? note,
  }) async {
    final json = asJson(await _api.post('/api/treatment-plans', {
      'visitId': visitId,
      'totalSessions': sessions,
      'cadence': cadence,
      'startDate': startDate,
      'name': ?name,
      'note': ?note,
    }));
    return [
      for (final number in json?.strings('unbookedSessions') ?? const <String>[])
        ?int.tryParse(number),
    ];
  }

  Future<void> updatePlan(String id, Json fields) =>
      _api.patch('/api/treatment-plans/$id', fields);

  Future<void> renameSession(String planId, String sessionId, String? name) =>
      _api.patch('/api/treatment-plans/$planId', {
        'session': {'id': sessionId, 'name': name},
      });

  Future<Paged<FollowUp>> followUps({String? status, bool overdue = false, int page = 1}) async {
    final rows = asRows(await _api.get('/api/follow-ups', query: {
      'status': status,
      'overdue': overdue ? 'true' : null,
      'sortDir': status == 'open' || overdue ? 'asc' : 'desc',
      'page': page,
    }));
    return Paged(
      [for (final row in rows) FollowUp.from(row)],
      hasMore: rows.length == followUpsPageSize,
    );
  }

  Future<void> createFollowUp({
    required String patientId,
    required String visitId,
    required String reason,
    required String dueDate,
    required bool needsBooking,
    String? note,
  }) =>
      _api.post('/api/follow-ups', {
        'patientId': patientId,
        'originatingVisitId': visitId,
        'reason': reason,
        'dueDate': dueDate,
        'requiresAppointment': needsBooking,
        'note': ?note,
      });

  Future<void> closeFollowUp(String id, String outcome, {String? reason}) =>
      _api.patch('/api/follow-ups/$id', {
        'outcomeStatus': outcome,
        'outcomeReason': ?reason,
      });

  Future<void> moveFollowUp(String id, String dueDate) =>
      _api.patch('/api/follow-ups/$id', {'dueDate': dueDate});
}

final plansApiProvider = Provider((ref) => PlansApi(ref.watch(apiProvider)));

final planProvider = FutureProvider.autoDispose.family<PlanDetail, String>((ref, id) {
  ref.dependsOn([Topic.plans, Topic.appointments, Topic.billing]);
  return ref.watch(plansApiProvider).plan(id);
});
