import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'package:superrap_backend_api/superrap_backend_api.dart';

void main() {
  group('ReplenishmentEngine v1', () {
    const engine = ReplenishmentEngine(minPurchases: 3, confidenceThreshold: 0.65);

    test('ignores products with fewer than 3 historical purchases', () {
      final now = DateTime(2026, 12, 3);
      final candidate = engine.evaluateProduct(
        productId: 'prod_x',
        purchaseDates: [
          now.subtract(const Duration(days: 14)),
          now.subtract(const Duration(days: 7)),
        ],
        now: now,
      );
      expect(candidate, isNull);
    });

    test('computes ~7-day median interval and opens window near due date', () {
      final now = DateTime(2026, 12, 3);
      final candidate = engine.evaluateProduct(
        productId: 'prod_leite',
        purchaseDates: [
          now.subtract(const Duration(days: 28)),
          now.subtract(const Duration(days: 21)),
          now.subtract(const Duration(days: 14)),
          now.subtract(const Duration(days: 7)),
        ],
        now: now,
      );
      expect(candidate, isNotNull);
      expect(candidate!.medianIntervalDays, 7.0);
      expect(candidate.confidenceScore, greaterThanOrEqualTo(0.85));
      expect(candidate.isWindowOpen, isTrue);
    });
  });

  group('Admin & Consumer API Router', () {
    test('allows admin to configure OpenRouter model & temperature', () async {
      final repo = SuperRapRepository(
        initialAiConfig: AiConfig(
          enabled: true,
          baseUrl: 'https://openrouter.ai/api/v1',
          chatModel: 'google/gemini-3.8-flash',
          imageModel: 'google/gemini-nano-banana-2.1',
          temperature: 0.25,
          maxTokens: 700,
          systemGuardrails: 'Regra inicial',
          apiKeyConfigured: true,
        ),
      );
      final router = buildApiRouter(
        repo: repo,
        aiGateway: OpenRouterGateway(defaultApiKey: ''),
      );

      final putReq = Request(
        'PUT',
        Uri.parse('http://localhost/api/v1/admin/ai-config'),
        body: jsonEncode({
          'chatModel': 'google/gemini-3.8-flash',
          'temperature': 0.15,
          'systemGuardrails': 'Estritamente catálogo real',
        }),
      );
      final res = await router(putReq);
      expect(res.statusCode, 200);
      final json = jsonDecode(await res.readAsString()) as Map<String, dynamic>;
      expect(json['temperature'], 0.15);
      expect(json['systemGuardrails'], 'Estritamente catálogo real');
    });

    test('computes SmartRank v2 Basket-DNA recommendations and updates weights', () async {
      final repo = SuperRapRepository(
        initialAiConfig: AiConfig(
          enabled: true,
          baseUrl: 'https://openrouter.ai/api/v1',
          chatModel: 'google/gemini-3.8-flash',
          imageModel: 'google/gemini-2.5-flash-image',
          temperature: 0.25,
          maxTokens: 700,
          systemGuardrails: 'Estrito',
          apiKeyConfigured: false,
        ),
      );
      final router = buildApiRouter(
        repo: repo,
        aiGateway: OpenRouterGateway(defaultApiKey: ''),
      );

      final smartRes = await router(
        Request(
          'GET',
          Uri.parse('http://localhost/api/v1/recommendations/smart?cartIds=prod_macarrao'),
        ),
      );
      expect(smartRes.statusCode, 200);
      final smartJson = jsonDecode(await smartRes.readAsString()) as Map<String, dynamic>;
      final recs = smartJson['recommendations'] as List<dynamic>;
      expect(recs, isNotEmpty);
      expect(
        recs.any((r) => (r as Map<String, dynamic>)['productId'] == 'prod_molho_tomate'),
        isTrue,
      );

      final updateRes = await router(
        Request(
          'PUT',
          Uri.parse('http://localhost/api/v1/admin/algorithm-config'),
          body: jsonEncode({
            'urgencyWeight': 0.45,
            'basketAffinityWeight': 0.30,
            'priceArbitrageWeight': 0.15,
            'contextWeight': 0.10,
          }),
        ),
      );
      expect(updateRes.statusCode, 200);
      final updated = jsonDecode(await updateRes.readAsString()) as Map<String, dynamic>;
      expect((updated['weights'] as Map<String, dynamic>)['urgencyWeight'], 0.45);
    });

    test('configures promo banners up to 5 slides and enforces limit', () async {
      final repo = SuperRapRepository(
        initialAiConfig: AiConfig(
          enabled: true,
          baseUrl: 'https://openrouter.ai/api/v1',
          chatModel: 'google/gemini-3.8-flash',
          imageModel: 'google/gemini-2.5-flash-image',
          temperature: 0.25,
          maxTokens: 700,
          systemGuardrails: 'Estrito',
          apiKeyConfigured: false,
        ),
      );
      final router = buildApiRouter(
        repo: repo,
        aiGateway: OpenRouterGateway(defaultApiKey: ''),
      );

      final tooMany = List.generate(
        6,
        (i) => {
          'title': 'Slide ${i + 1}',
          'imageUrl': 'assets/images/editorial/offers_banner_01.jpg',
        },
      );
      final rejectedRes = await router(
        Request(
          'PUT',
          Uri.parse('http://localhost/api/v1/admin/banners/offers'),
          body: jsonEncode({'slides': tooMany}),
        ),
      );
      expect(rejectedRes.statusCode, 422);

      final fiveSlides = tooMany.take(5).toList();
      final okRes = await router(
        Request(
          'PUT',
          Uri.parse('http://localhost/api/v1/admin/banners/offers'),
          body: jsonEncode({'slides': fiveSlides}),
        ),
      );
      expect(okRes.statusCode, 200);
      final saved = jsonDecode(await okRes.readAsString()) as Map<String, dynamic>;
      expect((saved['slides'] as List).length, 5);

      final onbRes = await router(
        Request(
          'PUT',
          Uri.parse('http://localhost/api/v1/admin/banners/onboarding'),
          body: jsonEncode({'slides': fiveSlides}),
        ),
      );
      expect(onbRes.statusCode, 200);

      final catRes = await router(
        Request(
          'PUT',
          Uri.parse('http://localhost/api/v1/admin/categories'),
          body: jsonEncode({
            'categories': [
              {
                'id': 'hortifruti',
                'name': 'Hortifruti Premium',
                'image': 'assets/images/categories/cat_hortifruti.jpg',
                'subtitle': 'Colheita orgânica do dia',
              },
            ],
          }),
        ),
      );
      expect(catRes.statusCode, 200);
    });
  });
}
