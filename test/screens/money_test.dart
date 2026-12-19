import 'package:flutter_test/flutter_test.dart';
import 'package:synvera_mobile/core/permissions.dart';

import '../support/fixtures.dart';
import '../support/harness.dart';
import '../support/screen_cases.dart';

List<String> _lidocaine(bool arabic) =>
    [arabic ? 'خراطيش ليدوكايين ٢٪ مع الأدرينالين' : 'Lidocaine 2% with adrenaline cartridges'];

void main() {
  setUpAll(loadAppFonts);

  screenTests('Billing', '/billing', shows: patientName);
  screenTests('Billing for reception', '/billing', role: Role.receptionist, shows: patientName);
  screenTests('Invoice', '/invoice/inv1', shows: (_) => ['INV-2026-000231', '1,250']);
  screenTests('New invoice', '/invoices/new');
  screenTests('Expenses', '/expenses', shows: (_) => ['Clinic rent']);
  screenTests('Inventory', '/inventory', shows: _lidocaine);
  screenTests('Inventory for a doctor', '/inventory', role: Role.doctor, shows: _lidocaine);
  screenTests('Stock item', '/inventory/item/i1', shows: _lidocaine);
  screenTests('Stock with doctors', '/inventory/doctors', shows: _lidocaine);
  screenTests('Stock history', '/inventory/history', shows: _lidocaine);
}
