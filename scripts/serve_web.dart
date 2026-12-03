import 'dart:io';

Future<void> _serveDirectory({
  required String rootPath,
  required int port,
  required String label,
}) async {
  final root = Directory(rootPath).absolute;
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln('[$label] Serving ${root.path} at http://127.0.0.1:$port');

  const mimeTypes = <String, String>{
    '.html': 'text/html; charset=utf-8',
    '.js': 'application/javascript; charset=utf-8',
    '.mjs': 'application/javascript; charset=utf-8',
    '.wasm': 'application/wasm',
    '.css': 'text/css; charset=utf-8',
    '.json': 'application/json; charset=utf-8',
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.svg': 'image/svg+xml',
    '.ttf': 'font/ttf',
    '.otf': 'font/otf',
    '.woff': 'font/woff',
    '.woff2': 'font/woff2',
    '.ico': 'image/x-icon',
  };

  await for (final request in server) {
    try {
      var relPath = request.uri.path;
      if (relPath == '/' || relPath.isEmpty) {
        relPath = '/index.html';
      }
      final safeSegments = Uri(path: relPath)
          .pathSegments
          .where((s) => s.isNotEmpty && s != '..' && s != '.');
      final candidate = File(
        '${root.path}${Platform.pathSeparator}${safeSegments.join(Platform.pathSeparator)}',
      );

      final targetFile = candidate.existsSync()
          ? candidate
          : File('${root.path}${Platform.pathSeparator}index.html');

      if (!targetFile.existsSync()) {
        request.response
          ..statusCode = HttpStatus.notFound
          ..write('Not found')
          ..close();
        continue;
      }

      final lower = targetFile.path.toLowerCase();
      String contentType = 'application/octet-stream';
      for (final entry in mimeTypes.entries) {
        if (lower.endsWith(entry.key)) {
          contentType = entry.value;
          break;
        }
      }

      request.response.headers.set('Content-Type', contentType);
      request.response.headers.set('Cache-Control', 'no-cache');
      await targetFile.openRead().pipe(request.response);
    } catch (_) {
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {}
    }
  }
}

Future<void> main(List<String> args) async {
  final projectRoot = Directory.current.path.endsWith('scripts')
      ? Directory.current.parent.path
      : Directory.current.path;

  final adminWebDir =
      '$projectRoot\\03_PAINEL_ADMIN_BACKEND\\admin_web\\build\\web';
  final consumerWebDir = '$projectRoot\\01_APLICATIVO_CLIENTE\\build\\web';

  await Future.wait([
    _serveDirectory(
      rootPath: adminWebDir,
      port: 8086,
      label: 'Painel Admin Web',
    ),
    if (Directory(consumerWebDir).existsSync())
      _serveDirectory(
        rootPath: consumerWebDir,
        port: 8087,
        label: 'App Consumidor Web',
      ),
  ]);
}
