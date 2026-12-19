import 'package:flutter_test/flutter_test.dart';
import 'package:synvera_mobile/core/permissions.dart';
import 'package:synvera_mobile/features/schedule/schedule_data.dart';

import '../support/fixtures.dart';
import '../support/harness.dart';
import '../support/screen_cases.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final role in Role.values) {
    screenTests('Home for ${role.name}', '/home', role: role, shows: patientName);
    screenTests(
      'More for ${role.name}',
      '/more',
      role: role,
      shows: (arabic) => [arabic ? viewerFor(role).nameAr! : viewerFor(role).name!],
    );
  }
  screenTests('Schedule', '/schedule', shows: patientName);
  screenTests('Queue', '/queue', shows: patientName);
  screenTests('Online booking requests', '/requests', shows: patientName);
  screenTests('Book', '/book');
  screenTests('Walk-in', '/walk-in', role: Role.receptionist);
  screenTests(
    'Reschedule',
    '/reschedule',
    extra: () => Appointment.from(appointment('a1')),
    shows: patientName,
  );
  screenTests(
    'Notifications',
    '/notifications',
    shows: (_) => ['Lidocaine 2% with adrenaline cartridges is running low'],
  );
}
