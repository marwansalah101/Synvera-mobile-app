import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/data.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';
import '../schedule/schedule_data.dart';

class Medication {
  const Medication({
    required this.name,
    this.dose = '',
    this.frequency = '',
    this.duration = '',
    this.notes = '',
  });

  Medication.from(Json json)
      : name = json.text('name'),
        dose = json.str('dose') ?? json.text('dosage'),
        frequency = json.text('frequency'),
        duration = json.text('duration'),
        notes = json.text('notes');

  final String name;
  final String dose;
  final String frequency;
  final String duration;
  final String notes;

  String get instructions => [dose, frequency, duration].where((s) => s.isNotEmpty).join('  ·  ');

  Json toJson() => {
        'name': name,
        'dose': dose,
        'frequency': frequency,
        'duration': duration,
        'notes': notes,
      };
}

class Prescription {
  Prescription.from(Json json, {PersonRef? patient})
      : id = json.text('id'),
        date = json.text('date'),
        diagnosis = json.str('diagnosis'),
        medications = [for (final row in json.rows('medications')) Medication.from(row)],
        followup = json.str('followup'),
        sent = json.flag('sent_via_whatsapp'),
        sentAt = json.time('sent_at'),
        patient = patient ?? PersonRef.from(json.object('patients'), id: json.str('patient_id')),
        doctor = PersonRef.from(json.object('profiles'), id: json.str('doctor_id'));

  final String id;
  final String date;
  final String? diagnosis;
  final List<Medication> medications;
  final String? followup;
  final bool sent;
  final DateTime? sentAt;
  final PersonRef patient;
  final PersonRef doctor;
}

/// What WhatsApp did with a prescription.
enum SendResult { sent, noPhone, optedOut, notConnected, notInPlan, failed }

class PrescriptionsApi {
  const PrescriptionsApi(this._api);

  final ApiClient _api;

  static const pageSize = 20;

  Future<Paged<Prescription>> list({String search = '', String? doctorId, int page = 1}) async {
    final json = asJson(await _api.get('/api/prescriptions', query: {
          'search': search.trim(),
          'doctorId': doctorId,
          'page': page,
        })) ??
        const {};
    final total = json.integer('total');
    return Paged(
      [for (final row in json.rows('prescriptions')) Prescription.from(row)],
      total: total,
      hasMore: page * pageSize < total,
    );
  }

  Future<void> save({
    required String id,
    required bool isNew,
    required String patientId,
    required String date,
    required List<Medication> medications,
    required String diagnosis,
    required String followup,
  }) {
    final fields = {
      'diagnosis': diagnosis,
      'followup': followup,
      'medications': [for (final medication in medications) medication.toJson()],
    };
    return isNew
        ? _api.post('/api/prescriptions', {
            'id': id,
            'patientId': patientId,
            'date': date,
            ...fields,
          })
        : _api.patch('/api/prescriptions/$id', fields);
  }

  Future<void> delete(String id) => _api.delete('/api/prescriptions/$id');

  Future<SendResult> send(String id, Uint8List pdf) async {
    final json = asJson(await _api.post(
      '/api/prescriptions/$id/send',
      FormData.fromMap({
        'file': MultipartFile.fromBytes(
          pdf,
          filename: 'prescription.pdf',
          contentType: DioMediaType('application', 'pdf'),
        ),
        'filename': 'prescription.pdf',
      }),
    ));
    return switch (json?.str('status')) {
      'sent' => SendResult.sent,
      'no-phone' => SendResult.noPhone,
      'opted-out' || 'opted_out' => SendResult.optedOut,
      'no-credentials' => SendResult.notConnected,
      'not-entitled' => SendResult.notInPlan,
      _ => SendResult.failed,
    };
  }
}

final prescriptionsApiProvider = Provider((ref) => PrescriptionsApi(ref.watch(apiProvider)));
