import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';

import '../storage.dart';

/// Sends stored cookies and keeps the ones the server sets.
class CookieInterceptor extends Interceptor {
  CookieInterceptor(this.jar, this.apiOrigin);

  final CookieJar jar;
  final String apiOrigin;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final uri = options.uri;
    // The native app sends credentials only to its configured HTTPS API.
    if (uri.scheme != 'https' || uri.origin != apiOrigin) {
      handler.reject(DioException(requestOptions: options, error: 'Invalid API origin'));
      return;
    }
    try {
      final now = DateTime.now();
      final cookies = await jar.loadForRequest(uri);
      final valid = cookies.where((cookie) =>
          (cookie.maxAge == null || cookie.maxAge! > 0) &&
          (cookie.expires == null || cookie.expires!.isAfter(now)));
      if (valid.isNotEmpty) {
        options.headers['Cookie'] = [for (final c in valid) '${c.name}=${c.value}'].join('; ');
      }
      handler.next(options);
    } on Object catch (error) {
      handler.reject(DioException(requestOptions: options, error: error));
    }
  }

  @override
  Future<void> onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) async {
    final values = response.headers['set-cookie'] ?? const <String>[];
    final cookies = <Cookie>[];
    for (final value in values) {
      try {
        final cookie = Cookie.fromSetCookieValue(value);
        final maxAge = cookie.maxAge;
        if (maxAge != null && maxAge > 0) {
          // Persist an absolute expiry so it can also be checked after a restart.
          cookie.expires = DateTime.now().add(Duration(seconds: maxAge));
        }
        cookies.add(cookie);
      } on FormatException {
        // A cookie this client cannot read is never the session cookie.
      }
    }
    try {
      if (cookies.isNotEmpty) await jar.saveFromResponse(response.requestOptions.uri, cookies);
      handler.next(response);
    } on Object catch (error) {
      handler.reject(DioException(requestOptions: response.requestOptions, error: error));
    }
  }
}

/// Keeps cookies in the device's encrypted storage.
class EncryptedCookieStorage implements Storage {
  EncryptedCookieStorage(this._store);

  static const _prefix = 'cookies.';
  final KeyValueStore _store;

  @override
  Future<void> init(bool persistSession, bool ignoreExpires) async {}

  @override
  Future<String?> read(String key) => _store.read('$_prefix$key');

  @override
  Future<void> write(String key, String value) => _store.write('$_prefix$key', value);

  @override
  Future<void> delete(String key) => _store.delete('$_prefix$key');

  @override
  Future<void> deleteAll(List<String> keys) async {
    for (final key in keys) {
      await delete(key);
    }
  }
}
