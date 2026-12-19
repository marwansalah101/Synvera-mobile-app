import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session.dart';

const arabicLocale = Locale('ar', 'EG');
const englishLocale = Locale('en');

/// The language chosen before the app starts, read in `main`.
final initialLocaleProvider = Provider<Locale>((ref) => arabicLocale);

final localeProvider = NotifierProvider<LocaleController, Locale>(LocaleController.new);

class LocaleController extends Notifier<Locale> {
  static const storageKey = 'language';

  static Locale fromCode(String? code) => code == 'en' ? englishLocale : arabicLocale;

  @override
  Locale build() => ref.watch(initialLocaleProvider);

  void toggle() {
    state = state.languageCode == 'ar' ? englishLocale : arabicLocale;
    unawaited(ref.read(storeProvider).write(storageKey, state.languageCode));
  }
}
