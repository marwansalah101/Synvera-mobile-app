import 'package:flutter_test/flutter_test.dart';
import 'package:synvera_mobile/core/permissions.dart';
import 'package:synvera_mobile/core/session/session.dart';
import 'package:synvera_mobile/widgets/states.dart';

import 'fake_backend.dart';
import 'fixtures.dart';
import 'harness.dart';

/// The two phone widths every screen must fit: a small Android phone and a
/// large one.
const phoneWidths = [360.0, 430.0];

/// Opens [location] in Arabic and English at each phone width, checks that it
/// [shows] the fixture data, scrolls to the end, and fails on any overflow,
/// build error, error state or request the fixtures do not answer.
void screenTests(
  String name,
  String location, {
  Role role = Role.manager,
  Object? Function()? extra,
  Set<String>? features,
  List<String> Function(bool arabic)? shows,
  Future<void> Function(WidgetTester tester, bool arabic)? check,
}) {
  for (final arabic in [true, false]) {
    for (final width in phoneWidths) {
      testWidgets('$name (${arabic ? 'ar' : 'en'}, ${width.round()} px)', (tester) async {
        final backend = FakeBackend(clinicRoutes(role: role));
        await pumpApp(
          tester,
          backend: backend,
          session: SignedIn(viewerFor(role, features: features)),
          location: location,
          extra: extra?.call(),
          arabic: arabic,
          width: width,
        );
        for (final text in shows?.call(arabic) ?? const <String>[]) {
          expect(find.textContaining(text, findRichText: true), findsWidgets, reason: 'shows "$text"');
        }
        await scrollThrough(tester);
        expect(backend.unmatched, isEmpty, reason: 'requests with no fixture');
        expect(find.byType(ErrorState), findsNothing, reason: 'the screen shows an error');
        await check?.call(tester, arabic);
      });
    }
  }
}
