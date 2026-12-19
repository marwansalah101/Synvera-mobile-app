// Serves the web build and passes /api requests to the Synvera API, so the
// browser sees one address. The API sends no cross-origin headers, so the web
// build cannot call it directly.
//
//   flutter build web --dart-define=API_BASE_URL=same-origin
//   dart run tool/web_proxy.dart [port]
//
// API_UPSTREAM picks the API, https://app.synvera.app by default.
import 'dart:io';

Future<void> main(List<String> args) async {
  final port = args.isEmpty ? 8080 : int.parse(args.first);
  final upstream = Uri.parse(Platform.environment['API_UPSTREAM'] ?? 'https://app.synvera.app');
  final root = Directory('build/web');
  if (!root.existsSync()) {
    stderr.writeln('No build/web. Run: flutter build web --dart-define=API_BASE_URL=same-origin');
    exitCode = 1;
    return;
  }
  final client = HttpClient()..autoUncompress = true;
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln('Synvera web on http://localhost:$port, API from $upstream');

  await for (final request in server) {
    try {
      if (request.uri.path.startsWith('/api/')) {
        await _forward(client, upstream, request);
      } else {
        await _serve(root, request);
      }
    } on Object catch (error) {
      stderr.writeln('${request.method} ${request.uri}: $error');
      request.response.statusCode = HttpStatus.badGateway;
      await request.response.close();
    }
  }
}

Future<void> _forward(HttpClient client, Uri upstream, HttpRequest request) async {
  final target = upstream.replace(path: request.uri.path, query: request.uri.query);
  final outgoing = await client.openUrl(request.method, target);
  outgoing.followRedirects = false;
  request.headers.forEach((name, values) {
    if (const {'host', 'origin', 'referer', 'accept-encoding', 'content-length'}.contains(name)) return;
    for (final value in values) {
      outgoing.headers.add(name, value);
    }
  });
  // The API checks that writes come from its own site.
  outgoing.headers
    ..set('origin', upstream.origin)
    ..set('referer', '${upstream.origin}/');
  await outgoing.addStream(request);
  final incoming = await outgoing.close();

  final response = request.response..statusCode = incoming.statusCode;
  incoming.headers.forEach((name, values) {
    if (const {'content-encoding', 'transfer-encoding', 'content-length', 'connection'}.contains(name)) {
      return;
    }
    for (final value in values) {
      // Cookies are set for this address instead of the API's domain.
      response.headers.add(
        name,
        name == 'set-cookie' ? value.replaceAll(RegExp(r';\s*Domain=[^;]*', caseSensitive: false), '') : value,
      );
    }
  });
  await response.addStream(incoming);
  await response.close();
}

Future<void> _serve(Directory root, HttpRequest request) async {
  final path = request.uri.path == '/' ? '/index.html' : Uri.decodeComponent(request.uri.path);
  var file = File('${root.path}${path.contains('..') ? '/index.html' : path}');
  // The app handles its own routes.
  if (!file.existsSync()) file = File('${root.path}/index.html');
  final response = request.response
    ..headers.contentType = _types[file.path.split('.').last] ?? ContentType.binary
    ..headers.set('cache-control', 'no-store');
  await response.addStream(file.openRead());
  await response.close();
}

final _types = {
  'html': ContentType.html,
  'js': ContentType('text', 'javascript', charset: 'utf-8'),
  'mjs': ContentType('text', 'javascript', charset: 'utf-8'),
  'json': ContentType.json,
  'css': ContentType('text', 'css', charset: 'utf-8'),
  'png': ContentType('image', 'png'),
  'svg': ContentType('image', 'svg+xml'),
  'ico': ContentType('image', 'x-icon'),
  'wasm': ContentType('application', 'wasm'),
  'ttf': ContentType('font', 'ttf'),
  'otf': ContentType('font', 'otf'),
  'bin': ContentType.binary,
};
