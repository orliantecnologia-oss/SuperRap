import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

import 'package:superrap_backend_api/superrap_backend_api.dart';

Map<String, String> _loadEnvFile(String path) {
  final map = <String, String>{};
  final file = File(path);
  if (!file.existsSync()) return map;
  for (final raw in file.readAsLinesSync()) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final idx = line.indexOf('=');
    if (idx <= 0) continue;
    map[line.substring(0, idx).trim()] = line.substring(idx + 1).trim();
  }
  return map;
}

Middleware _corsMiddleware() {
  const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Origin, Content-Type, Authorization, X-Tenant-Id',
  };
  return (Handler inner) {
    return (Request request) async {
      if (request.method == 'OPTIONS') {
        return Response.ok('', headers: corsHeaders);
      }
      final resp = await inner(request);
      return resp.change(headers: corsHeaders);
    };
  };
}

Future<void> main() async {
  final env = {
    ..._loadEnvFile('../.env'),
    ..._loadEnvFile('.env'),
    ...Platform.environment,
  };

  final port = int.tryParse(env['PORT'] ?? '') ?? 8085;
  final apiKey = env['OPENROUTER_API_KEY'] ?? '';
  final baseUrl = env['OPENROUTER_BASE_URL'] ?? 'https://openrouter.ai/api/v1';
  final chatModel = env['OPENROUTER_CHAT_MODEL'] ?? 'google/gemini-3.8-flash';
  final imageModel = env['OPENROUTER_IMAGE_MODEL'] ?? 'google/gemini-nano-banana-2.1';

  final repo = SuperRapRepository(
    initialAiConfig: AiConfig(
      enabled: true,
      baseUrl: baseUrl,
      chatModel: chatModel,
      imageModel: imageModel,
      temperature: 0.25,
      maxTokens: 700,
      systemGuardrails:
          'Nunca inventar preço, estoque ou oferta; sempre exigir confirmação do cliente antes de adicionar ao carrinho.',
      apiKeyConfigured: apiKey.isNotEmpty,
    ),
  );

  final gateway = OpenRouterGateway(defaultApiKey: apiKey);
  final router = buildApiRouter(repo: repo, aiGateway: gateway);

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(_corsMiddleware())
      .addHandler(router.call);

  final server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);
  stdout.writeln('SuperRap Backend API running on http://${server.address.host}:${server.port}');
}
