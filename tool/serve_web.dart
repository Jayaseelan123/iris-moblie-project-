// Serves the built web app on this PC and forwards /api/ to the backend, the
// same job web_dev_config.yaml does for `flutter run`, using far less memory.
//
//   flutter build web
//   dart tool/serve_web.dart            (then open http://localhost:8080)
//
// For local use only: it listens on the loopback address.
import 'dart:io';

const backend = 'https://hire-iris-ai.vercel.app'; // ApiConfig.baseUrl

const types = {
  'html': 'text/html; charset=utf-8',
  'js': 'text/javascript; charset=utf-8',
  'mjs': 'text/javascript; charset=utf-8',
  'json': 'application/json; charset=utf-8',
  'css': 'text/css; charset=utf-8',
  'wasm': 'application/wasm',
  'png': 'image/png',
  'ico': 'image/x-icon',
  'ttf': 'font/ttf',
  'otf': 'font/otf',
};

// Headers that describe one connection and must not be copied to another.
const hopByHop = {'host', 'connection', 'transfer-encoding', 'content-length', 'keep-alive'};

Future<void> main(List<String> args) async {
  final port = args.isEmpty ? 8080 : int.parse(args.first);
  final root = Directory('build/web').absolute;
  if (!File('${root.path}/index.html').existsSync()) {
    stderr.writeln('build/web is missing. Run `flutter build web` first, '
        'from the Zone folder.');
    exit(1);
  }
  final client = HttpClient()..autoUncompress = false;
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln('Open http://localhost:$port  (Ctrl+C to stop)');

  await for (final request in server) {
    final path = request.uri.path;
    (path.startsWith('/api/')
            ? forward(client, request)
            : serveFile(root, request))
        .catchError((Object e) async {
      stderr.writeln('${request.method} $path failed: $e');
      try {
        request.response.statusCode = HttpStatus.badGateway;
        await request.response.close();
      } catch (_) {}
    });
  }
}

Future<void> forward(HttpClient client, HttpRequest request) async {
  final target = Uri.parse(backend).replace(
    path: request.uri.path,
    query: request.uri.hasQuery ? request.uri.query : null,
  );
  final outgoing = await client.openUrl(request.method, target);
  outgoing.followRedirects = false;
  request.headers.forEach((name, values) {
    if (!hopByHop.contains(name)) outgoing.headers.set(name, values.join(', '));
  });
  outgoing.contentLength = request.contentLength;
  await outgoing.addStream(request);
  final reply = await outgoing.close();

  request.response.statusCode = reply.statusCode;
  reply.headers.forEach((name, values) {
    if (hopByHop.contains(name)) return;
    request.response.headers.removeAll(name);
    for (final value in values) {
      request.response.headers.add(name, value);
    }
  });
  stdout.writeln('${request.method} ${target.path} -> ${reply.statusCode}');
  await reply.pipe(request.response);
}

Future<void> serveFile(Directory root, HttpRequest request) async {
  // pathSegments are decoded; refuse anything that could leave the folder.
  final parts = request.uri.pathSegments.where((s) => s.isNotEmpty).toList();
  final unsafe = parts.any((s) => s == '..' || s.contains('/') || s.contains(r'\') || s.contains(':'));
  var file = File('${root.path}/${parts.join('/')}');
  if (unsafe || !file.existsSync()) {
    // app routes such as /login load the app itself
    if (unsafe || (parts.isNotEmpty && parts.last.contains('.'))) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    file = File('${root.path}/index.html');
  }
  final extension = file.path.split('.').last.toLowerCase();
  request.response.headers
    ..set(HttpHeaders.contentTypeHeader, types[extension] ?? 'application/octet-stream')
    ..set(HttpHeaders.cacheControlHeader, 'no-cache');
  await file.openRead().pipe(request.response);
}
