import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';
import '../../widgets/basics.dart';

/// A person named on another record: the patient of a booking, its doctor.
class PersonRef {
  const PersonRef({this.id, this.name, this.nameAr, this.phone, this.code});

  factory PersonRef.from(Json? json, {String? id}) => PersonRef(
        id: json?.str('id') ?? id,
        name: json?.str('name'),
        nameAr: json?.str('name_ar') ?? json?.str('nameAr'),
        phone: json?.str('phone'),
        code: json?.str('code'),
      );

  final String? id;
  final String? name;
  final String? nameAr;
  final String? phone;
  final String? code;

  String label(L10n l) => l.name(name, nameAr);
}

enum AppointmentStatus {
  pending,
  scheduled,
  checkedIn,
  withDoctor,
  done,
  noShow,
  cancelled,
  other;

  static AppointmentStatus parse(String? value) => switch (value) {
        'pending' => pending,
        'scheduled' || 'confirmed' => scheduled,
        'checked-in' => checkedIn,
        'with-doctor' || 'in-progress' => withDoctor,
        'done' || 'completed' => done,
        'no-show' => noShow,
        'cancelled' => cancelled,
        _ => other,
      };

  String label(L10n l) => switch (this) {
        pending => l('Needs confirmation', 'بانتظار التأكيد'),
        scheduled => l('Booked', 'محجوز'),
        checkedIn => l('Checked in', 'وصل'),
        withDoctor => l('With doctor', 'مع الطبيب'),
        done => l('Done', 'تم'),
        noShow => l('Did not come', 'لم يحضر'),
        cancelled => l('Cancelled', 'ملغي'),
        other => l('Unknown', 'غير معروف'),
      };

  Tone get tone => switch (this) {
        pending => Tone.warning,
        scheduled => Tone.navy,
        checkedIn || withDoctor => Tone.info,
        done => Tone.success,
        noShow || cancelled || other => Tone.neutral,
      };

  /// Still ahead, so it can be moved or cancelled.
  bool get isOpen => this == pending || this == scheduled;
}

class Appointment {
  Appointment.from(Json json)
      : id = json.text('id'),
        date = json.text('date'),
        time = json.text('time'),
        duration = json.integer('duration'),
        reason = json.str('reason'),
        status = AppointmentStatus.parse(json.str('status')),
        type = json.str('type'),
        source = json.str('source'),
        patient = PersonRef.from(json.object('patients'), id: json.str('patient_id')),
        doctor = PersonRef.from(json.object('profiles'), id: json.str('doctor_id')),
        allergies = json.object('patients')?.strings('allergies') ?? const [];

  final String id;
  final String date;
  final String time;
  final int duration;
  final String? reason;
  final AppointmentStatus status;
  final String? type;
  final String? source;
  final PersonRef patient;
  final PersonRef doctor;
  final List<String> allergies;

  /// Booked by the patient, not by someone at the clinic.
  bool get isOnline => source != null && !_staffSources.contains(source);
  static const _staffSources = {'reception', 'walk_in', 'manual', 'import'};
}

enum QueueStatus {
  waiting,
  withDoctor,
  done,
  noShow;

  static QueueStatus parse(String? value) => switch (value) {
        'with_doctor' => withDoctor,
        'done' => done,
        'no_show' => noShow,
        _ => waiting,
      };

  String label(L10n l) => switch (this) {
        waiting => l('Waiting', 'في الانتظار'),
        withDoctor => l('With doctor', 'مع الطبيب'),
        done => l('Done', 'تم'),
        noShow => l('Did not come', 'لم يحضر'),
      };

  Tone get tone => switch (this) {
        waiting => Tone.warning,
        withDoctor => Tone.info,
        done => Tone.success,
        noShow => Tone.neutral,
      };
}

class QueueEntry {
  QueueEntry.from(Json json)
      : id = json.text('id'),
        number = json.integer('queue_number'),
        status = QueueStatus.parse(json.str('status')),
        waitingSince = json.str('wait_since'),
        sessionStart = json.str('session_start'),
        reason = json.str('reason'),
        urgent = json.flag('is_urgent'),
        appointmentId = json.str('appointment_id'),
        appointmentTime = json.object('appointments')?.str('time'),
        patient = PersonRef.from(json.object('patients'), id: json.str('patient_id')),
        doctor = PersonRef.from(json.object('profiles'), id: json.str('doctor_id'));

  final String id;
  final int number;
  final QueueStatus status;
  final String? waitingSince;
  final String? sessionStart;
  final String? reason;
  final bool urgent;
  final String? appointmentId;
  final String? appointmentTime;
  final PersonRef patient;
  final PersonRef doctor;

  /// Minutes since check-in, or since the visit started.
  int? minutesIn(DateTime clinicNow) {
    final start = parseClock(status == QueueStatus.withDoctor ? sessionStart : waitingSince);
    if (start == null) return null;
    final passed = clinicNow.hour * 60 + clinicNow.minute - start;
    // A shift can run past midnight.
    return passed < 0 ? passed + 24 * 60 : passed;
  }
}

class Doctor {
  const Doctor({required this.id, this.name, this.nameAr, this.specialty});

  final String id;
  final String? name;
  final String? nameAr;
  final String? specialty;

  String label(L10n l) => l.name(name, nameAr);
}

class Slot {
  const Slot(this.time, {required this.available});

  final String time;
  final bool available;
}

class DaySlots {
  const DaySlots({required this.slots, required this.duration, this.closedReason});

  factory DaySlots.from(Json json) => DaySlots(
        slots: [
          for (final slot in json.rows('slots'))
            Slot(slot.text('time'), available: slot.str('state') == 'available'),
        ],
        duration: json.integer('duration'),
        closedReason: json.str('reason'),
      );

  final List<Slot> slots;
  final int duration;
  final String? closedReason;
}

typedef SlotQuery = ({String doctorId, String date, String? excludeAppointmentId});

class ScheduleApi {
  const ScheduleApi(this._api);

  final ApiClient _api;

  static const pageSize = 20;

  Future<Paged<Appointment>> appointments({
    String? dateFrom,
    String? dateTo,
    String? status,
    String? doctorId,
    String? patientId,
    int page = 1,
  }) async {
    final json = asJson(await _api.get('/api/appointments', query: {
          'dateFrom': dateFrom,
          'dateTo': dateTo,
          'status': status,
          'doctorId': doctorId,
          'patientId': patientId,
          'page': page,
        })) ??
        const {};
    final total = json.integer('total');
    return Paged(
      [for (final row in json.rows('appointments')) Appointment.from(row)],
      total: total,
      hasMore: page * pageSize < total,
    );
  }

  Future<Appointment> book({
    required String id,
    required String patientId,
    required String doctorId,
    required String date,
    required String time,
    required int duration,
    String? reason,
    String? type,
  }) async =>
      Appointment.from(asJson(await _api.post('/api/appointments', {
            'id': id,
            'patientId': patientId,
            'doctorId': doctorId,
            'date': date,
            'time': time,
            'duration': duration,
            'reason': ?reason,
            'type': ?type,
          })) ??
          const {});

  Future<void> reschedule(
    String id, {
    required String doctorId,
    required String date,
    required String time,
    required int duration,
  }) =>
      _api.patch('/api/appointments/$id', {
        'doctorId': doctorId,
        'date': date,
        'time': time,
        'duration': duration,
      });

  Future<void> cancel(String id, {required bool byPatient}) =>
      _api.patch('/api/appointments/$id', {
        'status': 'cancelled',
        'cancelledBy': byPatient ? 'patient' : 'clinic',
      });

  Future<void> markNoShow(String id) => _api.patch('/api/appointments/$id', {'status': 'no-show'});

  Future<void> review(String id, {required bool accept}) =>
      _api.patch('/api/appointments/$id/review', {'action': accept ? 'confirm' : 'decline'});

  Future<DaySlots> slots(SlotQuery query) async =>
      DaySlots.from(asJson(await _api.get('/api/availability', query: {
            'doctorId': query.doctorId,
            'date': query.date,
            'excludeAppointmentId': query.excludeAppointmentId,
          })) ??
          const {});

  Future<List<QueueEntry>> queue({String? doctorId}) async => [
        for (final row in asRows(await _api.get('/api/queue', query: {'doctorId': doctorId})))
          QueueEntry.from(row),
      ];

  Future<void> checkIn(String queueId, String appointmentId, {bool urgent = false}) =>
      _api.post('/api/queue', {
        'id': queueId,
        'appointmentId': appointmentId,
        'isUrgent': urgent,
      });

  Future<void> walkIn({
    required String queueId,
    required String patientId,
    required String doctorId,
    required bool urgent,
    String? reason,
  }) =>
      _api.post('/api/queue', {
        'id': queueId,
        'patientId': patientId,
        'doctorId': doctorId,
        'isUrgent': urgent,
        'reason': ?reason,
      });

  Future<void> setQueueStatus(String entryId, QueueStatus status) =>
      _api.patch('/api/queue/$entryId', {
        'status': switch (status) {
          QueueStatus.withDoctor => 'with_doctor',
          QueueStatus.noShow => 'no_show',
          QueueStatus.done => 'done',
          QueueStatus.waiting => 'waiting',
        },
      });

  Future<void> moveInQueue(String entryId, {required bool up}) =>
      _api.patch('/api/queue/$entryId', {'direction': up ? 'up' : 'down'});
}

final scheduleApiProvider = Provider((ref) => ScheduleApi(ref.watch(apiProvider)));

/// Doctors who take patients, from the clinic's active team.
final doctorsProvider = FutureProvider.autoDispose<List<Doctor>>((ref) async {
  ref.dependsOn([Topic.team]);
  final json = asJson(await ref.watch(apiProvider).get('/api/Team/members')) ?? const {};
  final members = [
    for (final row in json.rows('members'))
      if (row['active'] != false) row,
  ];
  bool practises(Json row) =>
      row.str('primaryRole') == 'doctor' || row.strings('secondaryRoles').contains('doctor');
  final doctors = members.where(practises).toList();
  // A clinic run by one owner may never mark them as a doctor. The API still
  // accepts bookings for a manager, so they are offered here too.
  final rows = doctors.isNotEmpty
      ? doctors
      : members.where((row) => row.str('primaryRole') == 'manager').toList();
  return [
    for (final row in rows)
      Doctor(
        id: row.text('id'),
        name: row.str('name'),
        nameAr: row.str('nameAr'),
        specialty: row.str('specialty'),
      ),
  ];
});

/// Who a new booking starts with: the clinic's only doctor, or the viewer when
/// they take patients themselves.
final defaultDoctorProvider = Provider.autoDispose<String?>((ref) {
  final doctors = ref.watch(doctorsProvider).value ?? const [];
  if (doctors.length == 1) return doctors.single.id;
  final me = ref.watch(viewerProvider).id;
  return doctors.any((doctor) => doctor.id == me) ? me : null;
});

/// Today's live queue. A doctor sees the patients waiting for them.
final queueProvider = FutureProvider.autoDispose<List<QueueEntry>>((ref) {
  ref.dependsOn([Topic.queue]);
  final viewer = ref.watch(viewerProvider);
  final ownOnly = viewer.isDoctor && !viewer.isAdmin;
  return ref.watch(scheduleApiProvider).queue(doctorId: ownOnly ? viewer.id : null);
});

final slotsProvider = FutureProvider.autoDispose.family<DaySlots, SlotQuery>((ref, query) {
  ref.dependsOn([Topic.appointments]);
  return ref.watch(scheduleApiProvider).slots(query);
});

/// Online bookings waiting for someone to confirm them.
final pendingBookingsProvider = FutureProvider.autoDispose<Paged<Appointment>>((ref) {
  ref.dependsOn([Topic.appointments]);
  return ref
      .watch(scheduleApiProvider)
      .appointments(status: 'pending', dateFrom: cairoToday());
});
