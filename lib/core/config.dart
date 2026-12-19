import 'package:flutter/foundation.dart';

/// Build-time configuration. The app holds no keys: it talks only to the
/// Synvera web API, which owns every credential.
abstract final class AppConfig {
  static const _apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://app.synvera.app',
  );

  /// `same-origin` is for a web build served behind a proxy of the API.
  static String get apiBaseUrl =>
      kIsWeb && _apiBaseUrl == 'same-origin' ? Uri.base.origin : _apiBaseUrl;

  static const supportEmail = 'support@synvera.app';
}
