import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/data.dart';
import '../../core/i18n.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';
import '../billing/billing_data.dart';
import '../prescriptions/prescriptions_data.dart';
import '../schedule/schedule_data.dart';

class Patient {
  Patient.from(Json json)
      : id = json.text('id'),
        code = json.str('code'),
        name = json.str('name'),
        nameAr = json.str('name_ar'),
        age = json.maybeNumber('age')?.round(),
        gender = json.str('gender'),
        phone = json.str('phone') ?? json.str('phone_full'),
        bloodType = json.str('blood_type'),
        allergies = json.strings('allergies'),
        chronic = json.strings('chronic'),
        medications = json.strings('daily_medications'),
        lastVisit = json.str('last_visit'),
        totalVisits = json.integer('total_visits'),
        isNew = json.flag('is_new'),
        consentSigned = json.flag('consent_signed'),
        balance = json.number('outstanding_balance'),
        nationalId = json.str('national_id'),
        notes = json.str('notes');

  final String id;
  final String? code;
  final String? name;
  final String? nameAr;
  final int? age;
  final String? gender;
  final String? phone;
  final String? bloodType;
  final List<String> allergies;
  final List<String> chronic;
  final List<String> medications;
  final String? lastVisit;
  final int totalVisits;
  final bool isNew;
  final bool consentSigned;
  final num balance;
  final String? nationalId;
  final String? notes;

  String label(L10n l) => l.name(name, nameAr);

  String genderLabel(L10n l) => switch (gender) {
        'male' => l('Male', 'ذكر'),
        'female' => l('Female', 'أنثى'),
        _ => '',
      };

  /// "34 years, female"
  String about(L10n l) => [
        if (age != null) l('$age years', '$age سنة'),
        if (genderLabel(l).isNotEmpty) genderLabel(l),
      ].join(l(', ', '، '));
}

class VisitRecord {
  VisitRecord.from(Json json)
      : id = json.text('id'),
        doctorId = json.str('doctor_id'),
        date = json.text('date'),
        complaint = json.str('complaint'),
        diagnosis = json.str('diagnosis') == 'Pending' ? null : json.str('diagnosis'),
        prescription = json.str('prescription_text');

  final String id;
  final String? doctorId;
  final String date;
  final String? complaint;
  final String? diagnosis;
  final String? prescription;
}

class Attachment {
  Attachment.from(Json json)
      : id = json.text('id'),
        label = json.str('label'),
        category = json.text('category', 'other'),
        fileType = json.text('file_type'),
        notes = json.str('notes'),
        size = json.number('size_bytes'),
        createdAt = json.time('created_at');

  final String id;
  final String? label;
  final String category;
  final String fileType;
  final String? notes;
  final num size;
  final DateTime? createdAt;

  bool get isImage => fileType.startsWith('image/') && fileType != 'image/heic';
}

const attachmentCategories = ['lab_result', 'xray', 'before', 'after', 'other'];

String attachmentCategoryLabel(L10n l, String category) => switch (category) {
      'lab_result' => l('Lab result', 'تحليل'),
      'xray' => l('X-ray', 'أشعة'),
      'before' => l('Before', 'قبل'),
      'after' => l('After', 'بعد'),
      _ => l('Other', 'أخرى'),
    };

/// Everything on one patient, as the API returns it in a single call.
class PatientFile {
  PatientFile.from(Json json)
      : patient = Patient.from(json.object('patient') ?? const {}),
        visits = [for (final row in json.rows('visits')) VisitRecord.from(row)],
        appointments = [for (final row in json.rows('appointments')) Appointment.from(row)],
        procedures = json.rows('visitProcedures'),
        plans = json.rows('treatmentPlans'),
        attachments = [for (final row in json.rows('labAttachments')) Attachment.from(row)] {
    final owner = PersonRef(
      id: patient.id,
      name: patient.name,
      nameAr: patient.nameAr,
      phone: patient.phone,
      code: patient.code,
    );
    prescriptions = [
      for (final row in json.rows('prescriptions')) Prescription.from(row, patient: owner),
    ];
    invoices = [for (final row in json.rows('invoices')) Invoice.from(row, patient: owner)];
  }

  final Patient patient;
  final List<VisitRecord> visits;
  final List<Appointment> appointments;
  late final List<Prescription> prescriptions;
  late final List<Invoice> invoices;
  final List<Json> plans;
  final List<Json> procedures;
  final List<Attachment> attachments;

  /// The names of what was done in a visit.
  List<String> proceduresIn(String visitId) => [
        for (final row in procedures)
          if (row.str('visit_id') == visitId) row.text('name_snapshot'),
      ];
}

class PatientPage extends Paged<Patient> {
  PatientPage(super.items, {required super.hasMore, super.total, required this.counts});

  final Map<String, int> counts;
}

class PatientsApi {
  const PatientsApi(this._api);

  final ApiClient _api;

  static const pageSize = 25;

  Future<PatientPage> list({
    String search = '',
    String flag = 'all',
    bool byName = false,
    int page = 1,
  }) async {
    final json = asJson(await _api.get('/api/patients', query: {
          'search': search.trim(),
          'flag': flag,
          'sort': byName ? 'name' : 'newest',
          'sortDir': byName ? 'asc' : 'desc',
          'page': page,
        })) ??
        const {};
    final total = json.integer('total');
    final counts = json.object('counts') ?? const <String, dynamic>{};
    return PatientPage(
      [for (final row in json.rows('patients')) Patient.from(row)],
      total: total,
      hasMore: page * pageSize < total,
      counts: {for (final key in counts.keys) key: counts.integer(key)},
    );
  }

  Future<PatientFile> file(String id) async =>
      PatientFile.from(asJson(await _api.get('/api/patients/$id')) ?? const {});

  Future<Patient> create(Json data) async => Patient.from(
      asJson(await _api.post('/api/patients', data))?.object('patient') ?? const {});

  Future<void> update(String id, Json changes) => _api.patch('/api/patients/$id', changes);

  Future<void> delete(String id) => _api.delete('/api/patients/$id');

  Future<void> signConsent(String id) => _api.patch('/api/patients/$id/consent');

  Future<Uint8List> attachmentBytes(String id) => _api.download('/api/files/attachments/$id');

  Future<void> deleteAttachment(String id) => _api.delete('/api/attachments/$id');

  /// Uploads a file in the parts the server asks for, then files it.
  Future<void> uploadAttachment({
    required String patientId,
    required Uint8List bytes,
    required String contentType,
    required String category,
    String? label,
    void Function(double progress)? onProgress,
  }) async {
    final start = asJson(await _api.post('/api/uploads', {
          'kind': 'lab_attachment',
          'contentType': contentType,
          'size': bytes.length,
          'patientId': patientId,
        })) ??
        const {};
    final key = start.text('key');
    final uploadId = start.text('uploadId');
    final partSize = start.integer('partSize');
    final parts = <Json>[];
    for (var offset = 0, number = 1; offset < bytes.length; offset += partSize, number++) {
      final end = offset + partSize < bytes.length ? offset + partSize : bytes.length;
      final part = asJson(await _api.putBytes(
            '/api/uploads/part',
            Uint8List.sublistView(bytes, offset, end),
            {'key': key, 'uploadId': uploadId, 'partNumber': number},
          )) ??
          const {};
      parts.add({'partNumber': part.integer('partNumber'), 'etag': part.text('etag')});
      onProgress?.call(end / bytes.length);
    }
    await _api.post('/api/attachments', {
      'patient_id': patientId,
      'upload': {'key': key, 'uploadId': uploadId, 'parts': parts},
      'category': category,
      'label': ?label,
    });
  }
}

final patientsApiProvider = Provider((ref) => PatientsApi(ref.watch(apiProvider)));

final patientFileProvider = FutureProvider.autoDispose.family<PatientFile, String>((ref, id) {
  ref.dependsOn([
    Topic.patients,
    Topic.visits,
    Topic.appointments,
    Topic.prescriptions,
    Topic.billing,
    Topic.plans,
  ]);
  return ref.watch(patientsApiProvider).file(id);
});

final attachmentBytesProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, id) => ref.watch(patientsApiProvider).attachmentBytes(id),
);

const bloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

/// The API accepts Egyptian mobile numbers without the country code.
bool isEgyptianMobile(String value) => RegExp(r'^01[0125]\d{8}$').hasMatch(value);
