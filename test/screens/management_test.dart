import 'package:flutter_test/flutter_test.dart';
import 'package:synvera_mobile/core/permissions.dart';
import 'package:synvera_mobile/features/team/team_data.dart';

import '../support/fixtures.dart';
import '../support/harness.dart';
import '../support/screen_cases.dart';

List<String> _doctor(bool arabic) => [arabic ? 'د. عبد الرحمن الشربيني' : 'Dr. Abdelrahman El-Sherbiny'];

void main() {
  setUpAll(loadAppFonts);

  screenTests('Analytics', '/more/analytics', shows: (_) => ['184,350']);
  screenTests('Analytics for a doctor', '/more/analytics', role: Role.doctor);
  screenTests('Team', '/more/team', shows: _doctor);
  screenTests(
    'Team member',
    '/more/team/u2',
    extra: () => Member.from(members[1]),
    shows: (_) => ['Family wedding in Alexandria'],
  );
  screenTests('My time off', '/more/time-off', role: Role.doctor, shows: (_) => ['Family wedding']);
  screenTests('Clinic settings', '/more/settings', shows: (_) => ['14 Mohamed Mazhar Street, Zamalek, Cairo']);
  screenTests('Procedures and prices', '/more/procedures', shows: (_) => ['Periapical X-ray']);
  screenTests('WhatsApp inbox', '/more/whatsapp', shows: patientName);
  screenTests('Synvera AI', '/more/assistant', shows: (_) => ['How many patients did we see this week?']);
  screenTests('Audit log', '/more/audit', shows: (_) => ['Refunded 500 EGP on INV-2026-000233']);
  screenTests(
    'More with a basic plan',
    '/more',
    features: const {},
    check: (tester, arabic) async {
      expect(find.text(arabic ? 'خارج الباقة' : 'Not in plan'), findsNWidgets(3));
    },
  );
}
