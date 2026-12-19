import 'package:flutter_test/flutter_test.dart';
import 'package:synvera_mobile/core/permissions.dart';
import 'package:synvera_mobile/features/patients/patients_data.dart';
import 'package:synvera_mobile/features/prescriptions/prescriptions_data.dart';

import '../support/fixtures.dart';
import '../support/harness.dart';
import '../support/screen_cases.dart';

List<String> _diagnosis(bool _) => ['Acute irreversible pulpitis of the lower left first molar'];
List<String> _planName(bool _) => ['Full orthodontic treatment with fixed braces, upper and lower'];

void main() {
  setUpAll(loadAppFonts);

  screenTests('Patients', '/patients', shows: patientName);
  screenTests('New patient', '/patients/new');
  screenTests('Patient file', '/patient/p1', shows: patientName);
  screenTests('Edit patient', '/patient/p1/edit', extra: () => Patient.from(patient));
  screenTests('Consult', '/visit/v1?patientId=p1', role: Role.doctor, shows: patientName);
  screenTests('Visit summary', '/visit/v1/summary?patientId=p1', shows: patientName);
  screenTests('Prescriptions tab', '/prescriptions', role: Role.doctor, shows: _diagnosis);
  screenTests('Prescriptions from More', '/more/prescriptions', shows: _diagnosis);
  screenTests('New prescription', '/prescriptions/new', role: Role.doctor);
  screenTests(
    'Edit prescription',
    '/prescriptions/edit',
    role: Role.doctor,
    extra: () => Prescription.from(prescriptions.first),
    shows: (_) => ['Amoxicillin and clavulanic acid 1 g'],
  );
  screenTests('Treatment plans', '/more/plans', shows: _planName);
  screenTests('Treatment plan', '/plan/tp1', shows: _planName);
  screenTests('Follow-ups', '/more/follow-ups', shows: patientName);
}
