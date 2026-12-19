import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';

import '../storage.dart';

/// Sends stored cookies and keeps the ones the server sets.
class CookieInterceptor extends Interceptor {
  CookieInterceptor(this.jar);

  final CookieJar jar;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final cookies = await jar.loadForRequest(options.uri);
    if (cookies.isNotEmpty) {
      options.headers['Cookie'] = [for (final c in cookies) '${c.name}=${c.value}'].join('; ');
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) async {
    final values = response.headers['set-cookie'] ?? const <String>[];
    final cookies = <Cookie>[];
    for (final value in values) {
      try {
        cookies.add(Cookie.fromSetCookieValue(value));
      } on FormatException {
        // A cookie this client cannot read is never the session cookie.
      }
    }
    if (cookies.isNotEmpty) await jar.saveFromResponse(response.requestOptions.uri, cookies);
    handler.next(response);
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
