import 'dart:async';
import 'dart:typed_data';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';

import '../json.dart';
import 'api_exception.dart';
import 'cookies.dart';

/// Talks to the Synvera web API the way a signed-in browser does: the session
/// lives in cookies that the server issues and refreshes.
class ApiClient {
  ApiClient({
    required String baseUrl,
    this.cookies,
    HttpClientAdapter? adapter,
    this._now = DateTime.now,
  }) : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 40),
          headers: {'Accept': 'application/json'},
          // Native requests must never carry cookies through an unchecked redirect.
          followRedirects: cookies == null,
          // Status codes are mapped to [ApiException] here, not by Dio.
          validateStatus: (_) => true,
        )) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
    final jar = cookies;
    if (jar != null) _dio.interceptors.add(CookieInterceptor(jar, Uri.parse(baseUrl).origin));
  }

  /// Null in a browser, which keeps the cookies itself.
  final CookieJar? cookies;
  final Dio _dio;
  final DateTime Function() _now;

  /// Added to every call once someone is signed in.
  String? clinicId;

  /// Told about failures that end or block the whole session.
  void Function(ApiException error)? onSessionError;

  Future<dynamic> get(String path, {Map<String, Object?> query = const {}}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, [Object? body]) =>
      _send('POST', path, body: body ?? const <String, dynamic>{});

  Future<dynamic> patch(String path, [Object? body]) =>
      _send('PATCH', path, body: body ?? const <String, dynamic>{});

  Future<dynamic> delete(String path) => _send('DELETE', path);

  /// Sends one part of a file upload.
  Future<dynamic> putBytes(String path, Uint8List bytes, Map<String, Object?> query) =>
      _send('PUT', path, body: bytes, query: query, contentType: 'application/octet-stream');

  Future<Uint8List> download(String path) async {
    final response = await _request<List<int>>('GET', path, responseType: ResponseType.bytes);
    final bytes = Uint8List.fromList(response.data ?? const []);
    _throwIfFailed(response.statusCode ?? 0, null, response.headers);
    return bytes;
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, Object?> query = const {},
    String? contentType,
  }) async {
    final response = await _request<dynamic>(
      method,
      path,
      body: body,
      query: query,
      contentType: contentType,
    );
    _throwIfFailed(response.statusCode ?? 0, response.data, response.headers);
    return response.data;
  }

  Future<Response<T>> _request<T>(
    String method,
    String path, {
    Object? body,
    Map<String, Object?> query = const {},
    String? contentType,
    ResponseType responseType = ResponseType.json,
  }) async {
    final release = await _waitForSessionRefresh();
    var answered = false;
    try {
      final response = await _dio.request<T>(
        path,
        data: body,
        queryParameters: {
          'clinicId': ?clinicId,
          for (final entry in query.entries)
            if (entry.value != null && entry.value != '') entry.key: entry.value,
        },
        options: Options(
          method: method,
          responseType: responseType,
          contentType: contentType,
        ),
      );
      answered = true;
      return response;
    } on DioException catch (_) {
      throw const ApiException(ApiException.network);
    } finally {
      release(answered);
    }
  }

  // ---------------------------------------------------------------------------
  // Session refresh
  // ---------------------------------------------------------------------------

  static const _idleLimit = Duration(minutes: 4);
  DateTime? _lastResponse;
  Completer<void>? _refreshing;

  /// The server swaps an expired access token for a new one while answering.
  /// If several calls arrive together after a pause they would all try to use
  /// the same one-time refresh token, so the first call goes alone.
  Future<void Function(bool answered)> _waitForSessionRefresh() async {
    while (_refreshing != null) {
      await _refreshing!.future;
    }
    final last = _lastResponse;
    final idle = last == null || _now().difference(last) > _idleLimit;
    if (!idle) {
      return (answered) {
        if (answered) _lastResponse = _now();
      };
    }

    final gate = _refreshing = Completer<void>();
    return (answered) {
      if (answered) _lastResponse = _now();
      _refreshing = null;
      gate.complete();
    };
  }

  // ---------------------------------------------------------------------------
  // Errors
  // ---------------------------------------------------------------------------

  void _throwIfFailed(int status, Object? data, Headers headers) {
    if (status >= 200 && status < 300) return;
    final body = asJson(data);
    final seconds = int.tryParse(headers.value('retry-after') ?? '');
    final issues = body?.object('issues') ?? const <String, dynamic>{};
    final error = ApiException(
      body?.str('error') ?? _fallbackCode(status),
      status: status,
      retryAfter: seconds == null ? null : Duration(seconds: seconds),
      issues: {
        for (final key in issues.keys) key: issues.strings(key),
      },
    );
    if (error.isSignedOut || error.isSubscriptionInactive) onSessionError?.call(error);
    throw error;
  }

  static String _fallbackCode(int status) => switch (status) {
        401 => 'AUTH_REQUIRED',
        402 => 'SUBSCRIPTION_INACTIVE',
        403 => 'FORBIDDEN',
        404 => 'NOT_FOUND',
        409 => 'CONFLICT',
        413 => 'FILE_TOO_LARGE',
        429 => 'RATE_LIMITED',
        _ => 'INTERNAL_ERROR',
      };
}
