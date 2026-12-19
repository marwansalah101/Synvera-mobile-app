import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:synvera_mobile/core/permissions.dart';
import 'package:synvera_mobile/core/session/session.dart';
import 'package:synvera_mobile/widgets/basics.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';
import '../support/harness.dart';
import '../support/screen_cases.dart';

/// The API for a doctor whose sign-in works once the password is right.
FakeBackend _clinic({String password = 'right password'}) {
  var signedIn = false;
  return FakeBackend({
    ...clinicRoutes(role: Role.doctor),
    'GET /api/auth/me': (_) => signedIn
        ? ok({'id': 'u2', 'clinic_id': 'c1', 'role': 'doctor', 'name': 'Dr. Abdelrahman El-Sherbiny'})
        : failure(401, 'AUTH_REQUIRED'),
    'POST /api/auth/sign-in': (request) {
      if ((request.body! as Map)['password'] != password) return failure(401, 'INVALID_CREDENTIALS');
      signedIn = true;
      return ok({
        'user': {'id': 'u2', 'role': 'doctor'},
      });
    },
  });
}

Future<void> _signIn(WidgetTester tester, String password) async {
  await tester.enterText(find.byType(TextField).at(0), 'doctor@example.com');
  await tester.enterText(find.byType(TextField).at(1), password);
  await tester.tap(find.byType(AppButton).first);
  await settle(tester);
}

void main() {
  setUpAll(loadAppFonts);

  final states = <String, (SessionState, String)>{
    'Sign in': (const SignedOut(), '/sign-in'),
    'Sign in after the session ended': (const SignedOut(expired: true), '/sign-in'),
    'Forgot password': (const SignedOut(), '/forgot-password'),
    'Subscription inactive': (const SessionBlocked(BlockReason.subscriptionInactive), '/halt'),
    'Clinic not set up': (const SessionBlocked(BlockReason.setupIncomplete), '/halt'),
    'Not clinic staff': (const SessionBlocked(BlockReason.notClinicStaff), '/halt'),
    'No connection': (const SessionUnreachable(), '/halt'),
  };
  for (final MapEntry(key: name, value: (session, location)) in states.entries) {
    for (final arabic in [true, false]) {
      for (final width in phoneWidths) {
        testWidgets('$name (${arabic ? 'ar' : 'en'}, ${width.round()} px)', (tester) async {
          final container = await pumpApp(
            tester,
            backend: FakeBackend(),
            session: session,
            location: location,
            arabic: arabic,
            width: width,
          );
          expect(currentLocation(container), location);
          await scrollThrough(tester);
        });
      }
    }
  }

  testWidgets('signing in opens the home screen', (tester) async {
    final backend = _clinic();
    final container = await pumpApp(tester, backend: backend, arabic: false);
    expect(currentLocation(container), '/sign-in');

    await _signIn(tester, 'right password');

    expect(currentLocation(container), '/home');
    expect(container.read(sessionProvider), isA<SignedIn>());
    expect(backend.sent.any((request) => request.path == '/api/dashboard'), isTrue);
    expect(backend.unmatched, isEmpty);
  });

  testWidgets('a wrong password says so and stays on sign in', (tester) async {
    final container = await pumpApp(tester, backend: _clinic(), arabic: false);

    await _signIn(tester, 'wrong password');

    expect(currentLocation(container), '/sign-in');
    expect(find.text('The email or password is wrong. Check both and try again.'), findsOneWidget);
  });

  testWidgets('an ended session returns to sign in with a note', (tester) async {
    final backend = _clinic();
    // Signing in works, then the server ends the session on the next request.
    backend.routes['GET /api/dashboard'] = (_) => failure(401, 'AUTH_REQUIRED');
    final container = await pumpApp(tester, backend: backend, arabic: false);

    await _signIn(tester, 'right password');

    expect(currentLocation(container), '/sign-in');
    expect(container.read(sessionProvider), isA<SignedOut>());
    expect(find.text('Your session ended. Sign in again.'), findsOneWidget);
  });
}
