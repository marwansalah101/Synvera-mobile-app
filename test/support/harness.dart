import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:synvera_mobile/app/router.dart';
import 'package:synvera_mobile/core/api/api_client.dart';
import 'package:synvera_mobile/core/session/locale.dart';
import 'package:synvera_mobile/core/session/session.dart';
import 'package:synvera_mobile/core/storage.dart';
import 'package:synvera_mobile/main.dart';

import 'fake_backend.dart';

/// The real fonts, so text is measured as on a phone. The test font draws
/// every letter as a wide square and would report overflows that never happen.
Future<void> loadAppFonts() async {
  const families = {
    'DMSans': ['DMSans_400Regular', 'DMSans_500Medium', 'DMSans_600SemiBold', 'DMSans_700Bold'],
    'NotoSansArabic': [
      'NotoSansArabic_400Regular',
      'NotoSansArabic_500Medium',
      'NotoSansArabic_600SemiBold',
      'NotoSansArabic_700Bold',
    ],
    'Phosphor': ['Phosphor'],
    'PhosphorFill': ['Phosphor-Fill'],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
    }
    await loader.load();
  }
}

/// A session that starts in a given state and never calls the server.
class FixedSession extends SessionController {
  FixedSession(this.initial);

  final SessionState initial;

  @override
  SessionState build() => initial;
}

/// Starts the whole app on [location] with [backend] standing in for the API.
/// Without a [session], the real session controller runs against [backend].
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  required FakeBackend backend,
  SessionState? session,
  String location = '/home',
  Object? extra,
  bool arabic = true,
  double width = 360,
  double height = 800,
  double pixelRatio = 1,
}) async {
  tester.view.physicalSize = Size(width, height) * pixelRatio;
  tester.view.devicePixelRatio = pixelRatio;
  addTearDown(tester.view.reset);

  final api = ApiClient(baseUrl: 'https://clinic.test', adapter: backend)
    ..clinicId = session is SignedIn ? session.viewer.clinicId : null;
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      storeProvider.overrideWithValue(MemoryStore()),
      apiProvider.overrideWithValue(api),
      if (session != null) sessionProvider.overrideWith(() => FixedSession(session)),
      initialLocaleProvider.overrideWithValue(arabic ? arabicLocale : englishLocale),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const SynveraApp()));
  final router = container.read(routerProvider);
  router.go(location, extra: extra);
  await settle(tester);
  return container;
}

/// Lets requests answer and the screen draw, without waiting on endless
/// animations such as a spinner.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Scrolls the screen's main list to the end, a page at a time, so every row
/// is built and measured.
Future<void> scrollThrough(WidgetTester tester) async {
  final lists = find.byWidgetPredicate(
    (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
  );
  if (lists.evaluate().isEmpty) return;
  final list = lists.first;
  for (var i = 0; i < 12; i++) {
    final state = tester.state<ScrollableState>(list);
    final position = state.position;
    if (position.pixels >= position.maxScrollExtent) break;
    position.jumpTo((position.pixels + 500).clamp(0, position.maxScrollExtent));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

String currentLocation(ProviderContainer container) =>
    container.read(routerProvider).routerDelegate.currentConfiguration.uri.toString();
