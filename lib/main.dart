import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/router.dart';
import 'core/session/locale.dart';
import 'core/storage.dart';
import 'core/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The language is read before the first frame, so the app never flashes in
  // the other one.
  final language = await const SecureStore().read(LocaleController.storageKey);
  runApp(
    ProviderScope(
      // A failed request is shown with a retry button; it is never repeated
      // behind the viewer's back.
      retry: (_, _) => null,
      overrides: [initialLocaleProvider.overrideWithValue(LocaleController.fromCode(language))],
      child: const SynveraApp(),
    ),
  );
}

class SynveraApp extends ConsumerWidget {
  const SynveraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    return MaterialApp.router(
      title: 'Synvera',
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      locale: locale,
      supportedLocales: const [arabicLocale, englishLocale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildTheme(arabic: locale.languageCode == 'ar'),
    );
  }
}
