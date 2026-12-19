import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/data.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';

/// Something charged to the visit: a procedure, an item used, or a medicine.
class ChargeLine {
  ChargeLine.from(Json json)
      : id = json.text('id'),
        name = json.str('name_snapshot') ?? json.text('name'),
        price = json.maybeNumber('price_snapshot') ?? json.number('unit_price_snapshot'),
        quantity = json.integer('quantity'),
        instructions = [
          ?json.str('dosage'),
          ?json.str('frequency'),
          ?json.str('duration'),
        ].join('  ·  ');

  final String id;
  final String name;
  final num price;
  final int quantity;

  /// Dose, frequency and duration. Empty for anything but a medicine.
  final String instructions;

  num get total => price * quantity;
}

/// Everything recorded so far in a visit.
class Encounter {
  Encounter.from(Json json)
      : checkup = json.object('checkup') ?? const {},
        record = json.object('record') ?? const {},
        procedures = [for (final row in json.rows('procedures')) ChargeLine.from(row)],
        supplies = [for (final row in json.rows('components')) ChargeLine.from(row)],
        medicines = [for (final row in json.rows('medicines')) ChargeLine.from(row)],
        planId = json.object('treatmentPlan')?.str('id'),
        planName = json.object('treatmentPlan')?.str('name'),
        planSessions = json.rows('treatmentPlanSessions').length;

  final Json checkup;
  final Json record;
  final List<ChargeLine> procedures;
  final List<ChargeLine> supplies;
  final List<ChargeLine> medicines;
  final String? planId;
  final String? planName;
  final int planSessions;

  /// What the invoice will come to. The server bills all three lists.
  num get total =>
      [...procedures, ...supplies, ...medicines].fold<num>(0, (sum, line) => sum + line.total);
}

class Procedure {
  Procedure.from(Json json)
      : id = json.text('id'),
        code = json.text('code'),
        name = json.text('name'),
        price = json.number('price'),
        active = json['is_active'] != false && json['isActive'] != false;

  final String id;
  final String code;
  final String name;
  final num price;
  final bool active;
}

class ConsultApi {
  const ConsultApi(this._api);

  final ApiClient _api;

  /// Admits a waiting patient and returns the visit's id. Calling it again for
  /// the same patient returns the visit already open.
  Future<String> start(String queueEntryId) async {
    final json = asJson(await _api.post('/api/visits/start', {'queueEntryId': queueEntryId}));
    return json?.object('visit')?.str('id') ?? '';
  }

  Future<Encounter> encounter(String visitId) async =>
      Encounter.from(asJson(await _api.get('/api/visits/$visitId/encounter')) ?? const {});

  /// Replaces the whole check-up, so every field must be sent.
  Future<void> saveCheckup(String visitId, Map<String, String> values) =>
      _api.post('/api/visits/$visitId/checkup', values);

  /// Replaces the whole record, so every field must be sent.
  Future<void> saveRecord(String visitId, Map<String, String> values) =>
      _api.post('/api/visits/$visitId/record', values);

  Future<void> addProcedure(String visitId, String procedureId, int quantity) =>
      _api.post('/api/visits/$visitId/procedure', {
        'procedureId': procedureId,
        'quantity': quantity,
      });

  Future<void> setProcedureQuantity(String visitId, String lineId, int quantity) =>
      _api.patch('/api/visits/$visitId/procedure/$lineId', {'quantity': quantity});

  Future<void> removeProcedure(String visitId, String lineId) =>
      _api.delete('/api/visits/$visitId/procedure/$lineId');

  Future<void> addComponent(String visitId, String itemId, int quantity) =>
      _api.post('/api/visits/$visitId/components', {
        'inventoryItemId': itemId,
        'quantity': quantity,
      });

  Future<void> removeComponent(String visitId, String componentId) =>
      _api.delete('/api/visits/$visitId/components/$componentId');

  Future<void> addMedicines(
    String visitId,
    List<Json> medications, {
    required bool saveAsPrescription,
    String? diagnosis,
    String? followup,
  }) =>
      _api.post('/api/visits/$visitId/prescription', {
        'medications': medications,
        'saveAsPrescription': saveAsPrescription,
        'diagnosis': ?diagnosis,
        'followup': ?followup,
      });

  Future<void> removeMedicine(String visitId, String medicineId) =>
      _api.delete('/api/visits/$visitId/medicines/$medicineId');

  /// Closes the visit and creates its invoice. Returns the invoice's id.
  ///
  /// The server would bill the visit again if it were finished twice, which can
  /// happen when a reply is lost or the web finished it first. So the patient's
  /// invoices are checked before every attempt.
  Future<String?> finish(
    String visitId, {
    required String patientId,
    required String diagnosis,
    required String complaint,
  }) async {
    final file = asJson(await _api.get('/api/patients/$patientId')) ?? const {};
    for (final invoice in file.rows('invoices')) {
      if (invoice.str('visit_id') == visitId) return invoice.str('id');
    }
    // The visit's own row is what the patient file and the analytics read.
    final summary = {
      if (diagnosis.isNotEmpty) 'diagnosis': diagnosis,
      if (complaint.isNotEmpty) 'complaint': complaint,
    };
    if (summary.isNotEmpty) await _api.patch('/api/visits/$visitId', summary);
    final result = asJson(await _api.post('/api/visits/$visitId/finish'));
    return result?.object('invoice')?.str('id');
  }

  /// The route pages by 50, so this reads until a page comes back short.
  Future<List<Procedure>> procedures({bool activeOnly = true}) async {
    final all = <Procedure>[];
    for (var page = 1;; page++) {
      final rows = asRows(await _api.get('/api/procedures', query: {
        'isActive': activeOnly ? 'true' : null,
        'page': page,
      }));
      all.addAll([for (final row in rows) Procedure.from(row)]);
      if (rows.length < 50) return all;
    }
  }
}

final consultApiProvider = Provider((ref) => ConsultApi(ref.watch(apiProvider)));

final encounterProvider = FutureProvider.autoDispose.family<Encounter, String>((ref, visitId) {
  ref.dependsOn([Topic.visits]);
  return ref.watch(consultApiProvider).encounter(visitId);
});

final proceduresProvider = FutureProvider.autoDispose<List<Procedure>>((ref) {
  ref.dependsOn([Topic.procedures]);
  return ref.watch(consultApiProvider).procedures();
});
