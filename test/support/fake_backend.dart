import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// One request the app made.
typedef SentRequest = ({
  String method,
  String path,
  Map<String, dynamic> query,
  Object? body,
  Map<String, dynamic> headers,
  bool followRedirects,
});

/// A reply: a status and a JSON body.
typedef Reply = ({int status, Object? body, Map<String, String> headers});

Reply ok(Object? body) => (status: 200, body: body, headers: const {});

Reply failure(int status, [String? code, Map<String, String> headers = const {}]) =>
    (status: status, body: code == null ? null : {'error': code}, headers: headers);

/// Stands in for the Synvera API. Each route is `METHOD /path`, where a path
/// segment written `:x` matches any value. Requests with no route fail the
/// test, so a screen cannot quietly call something the fixtures do not cover.
class FakeBackend implements HttpClientAdapter {
  FakeBackend([Map<String, Reply Function(SentRequest request)>? routes]) : routes = {...?routes};

  final Map<String, Reply Function(SentRequest request)> routes;
  final List<SentRequest> sent = [];
  final List<String> unmatched = [];

  /// Fails every request, as with no connection.
  bool offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (offline) {
      throw DioException.connectionError(requestOptions: options, reason: 'offline');
    }
    final request = (
      method: options.method,
      path: options.uri.path,
      query: options.uri.queryParameters,
      body: options.data,
      headers: Map.of(options.headers),
      followRedirects: options.followRedirects,
    );
    sent.add(request);
    final handler = _match(options.method, options.uri.path);
    if (handler == null) {
      unmatched.add('${options.method} ${options.uri.path}');
      return _respond(failure(404, 'NOT_FOUND'));
    }
    return _respond(handler(request));
  }

  Reply Function(SentRequest)? _match(String method, String path) {
    final segments = path.split('/');
    for (final MapEntry(:key, :value) in routes.entries) {
      final [routeMethod, routePath] = key.split(' ');
      if (routeMethod != method) continue;
      final pattern = routePath.split('/');
      if (pattern.length != segments.length) continue;
      var matches = true;
      for (var i = 0; i < pattern.length; i++) {
        if (!pattern[i].startsWith(':') && pattern[i] != segments[i]) {
          matches = false;
          break;
        }
      }
      if (matches) return value;
    }
    return null;
  }

  ResponseBody _respond(Reply reply) => ResponseBody.fromString(
        reply.body == null ? '' : jsonEncode(reply.body),
        reply.status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          for (final MapEntry(:key, :value) in reply.headers.entries) key: [value],
        },
      );

  @override
  void close({bool force = false}) {}
}
