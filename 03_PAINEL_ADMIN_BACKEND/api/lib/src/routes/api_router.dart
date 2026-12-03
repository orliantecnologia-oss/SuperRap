import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../ai/openrouter_gateway.dart';
import '../core/problem_details.dart';
import '../store/superrap_repository.dart';

Router buildApiRouter({
  required SuperRapRepository repo,
  required OpenRouterGateway aiGateway,
}) {
  final router = Router();

  router.get('/health', (Request req) {
    return jsonOk({
      'status': 'ok',
      'service': 'superrap-backend-api',
      'version': '3.0.0',
      'aiEnabled': repo.aiConfig.enabled,
      'chatModel': repo.aiConfig.chatModel,
    });
  });

  // --------------------------------------------------------------------------
  // CONSUMER ENDPOINTS
  // --------------------------------------------------------------------------
  router.get('/api/v1/bootstrap', (Request req) {
    final storeId = req.url.queryParameters['storeId'] ??
        (repo.userProfile['preferredStoreId'] as String);
    final personalization =
        (repo.lgpdConsents['personalizationEnabled'] as bool?) ?? false;
    return jsonOk({
      'tenant': repo.tenant,
      'user': repo.userProfile,
      'consents': repo.lgpdConsents,
      'stores': repo.stores,
      'categories': repo.categories,
      'catalog': repo.catalogForStore(storeId),
      'replenishments': repo.computeReplenishments(respectConsent: personalization),
      'lists': repo.shoppingLists,
      'scheduledRoutines': repo.scheduledRoutines,
      'orders': repo.orders,
      'banners': repo.promoBanners,
      'bannerSpecs': repo.bannerSpecs,
    });
  });

  router.get('/api/v1/banners', (Request req) {
    return jsonOk({
      'banners': repo.promoBanners,
      'categories': repo.categories,
      'specs': repo.bannerSpecs,
    });
  });

  router.post('/api/v1/replenishment/<productId>/feedback', (Request req, String productId) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, Object?>;
    final action = body['action'] as String?;
    if (action == null || !['still_have', 'postponed', 'muted', 'active'].contains(action)) {
      return problemDetails(
        status: 400,
        title: 'Invalid replenishment action',
        detail: 'Use action in [still_have, postponed, muted, active].',
      );
    }
    final days = (body['postponeDays'] as num?)?.toInt() ?? 5;
    repo.replenishmentFeedback[productId] = {
      'status': action,
      if (action == 'postponed')
        'postponedUntil': DateTime.now().add(Duration(days: days)).toIso8601String(),
    };
    repo.auditLogs.insert(0, {
      'timestamp': DateTime.now().toIso8601String(),
      'actor': 'customer',
      'action': 'REPLENISHMENT_FEEDBACK_$action',
      'detail': 'Produto $productId atualizado para $action.',
    });
    return jsonOk({'ok': true, 'productId': productId, 'status': action});
  });

  router.put('/api/v1/privacy/consents', (Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, Object?>;
    for (final entry in body.entries) {
      if (repo.lgpdConsents.containsKey(entry.key)) {
        repo.lgpdConsents[entry.key] = entry.value;
      }
    }
    repo.auditLogs.insert(0, {
      'timestamp': DateTime.now().toIso8601String(),
      'actor': 'customer',
      'action': 'LGPD_CONSENT_UPDATED',
      'detail': 'Preferências de privacidade e notificações atualizadas.',
    });
    return jsonOk({'consents': repo.lgpdConsents});
  });

  router.post('/api/v1/orders', (Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, Object?>;
    final storeId = (body['storeId'] as String?) ?? 'store_centro';
    final items = (body['items'] as List<Object?>? ?? const []);
    if (items.isEmpty) {
      return problemDetails(
        status: 422,
        title: 'Empty order',
        detail: 'Não é possível confirmar um pedido sem itens.',
      );
    }
    final orderNum = '#SR-${48300 + repo.orders.length}';
    final order = <String, Object?>{
      'id': 'ord_${DateTime.now().millisecondsSinceEpoch}',
      'orderNumber': orderNum,
      'storeId': storeId,
      'channel': 'app',
      'fulfillmentType': body['fulfillmentType'] ?? 'pickup',
      'scheduledWindow': body['scheduledWindow'] ?? 'Hoje, 17h00 – 18h00',
      'substitutionPolicy': body['substitutionPolicy'] ?? 'ask_case_by_case',
      'paymentMethod': body['paymentMethod'] ?? 'pix',
      'status': 'payment_approved',
      'createdAt': DateTime.now().toIso8601String(),
      'totalAmount': body['totalAmount'] ?? 0.0,
      'items': items,
    };
    repo.orders.insert(0, order);
    return jsonOk(order, status: 201);
  });

  router.post('/api/v1/orders/<orderId>/substitution-decision', (Request req, String orderId) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, Object?>;
    final decision = body['decision'] as String?;
    final orderIdx = repo.orders.indexWhere((o) => o['id'] == orderId);
    if (orderIdx < 0) {
      return problemDetails(status: 404, title: 'Order not found', detail: 'Pedido $orderId não encontrado.');
    }
    final order = repo.orders[orderIdx];
    order['status'] = 'picking';
    final sub = order['substitutionAlert'] as Map<String, Object?>?;
    if (sub != null) {
      sub['decision'] = decision ?? 'removed';
    }
    return jsonOk({'ok': true, 'order': order});
  });

  // --------------------------------------------------------------------------
  // LIVE OPENROUTER AI GATEWAY (Usado pelo App e testado pelo Painel Admin)
  // --------------------------------------------------------------------------
  router.post('/api/v1/ai/assistant', (Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, Object?>;
    final prompt = (body['prompt'] as String?)?.trim() ?? '';
    final storeId = (body['storeId'] as String?) ??
        (repo.userProfile['preferredStoreId'] as String);
    if (prompt.isEmpty) {
      return problemDetails(
        status: 400,
        title: 'Prompt vazio',
        detail: 'Informe uma pergunta ou pedido para o Assistente SuperRap.',
      );
    }

    final store = repo.stores.firstWhere(
      (s) => s['id'] == storeId,
      orElse: () => repo.stores.first,
    );
    final catalog = repo.catalogForStore(storeId);
    final personalization = (repo.lgpdConsents['personalizationEnabled'] as bool?) ?? true;
    final replenishments = repo.computeReplenishments(respectConsent: personalization);
    final smartSignals = repo.computeSmartRecommendations(
      storeId: storeId,
      respectConsent: personalization,
      limit: 6,
    );
    final cartSummary = (body['cartSummary'] as List<Object?>? ?? const [])
        .whereType<String>()
        .toList();
    final restrictions = (repo.userProfile['dietaryRestrictions'] as List<Object?>? ?? const [])
        .whereType<String>()
        .toList();

    final reply = await aiGateway.askAssistant(
      config: repo.aiConfig,
      userPrompt: prompt,
      storeName: store['name'] as String,
      catalogSnapshot: catalog,
      replenishmentSnapshot: replenishments,
      restrictions: restrictions,
      smartRecommendationsSnapshot: smartSignals,
      cartSummary: cartSummary,
    );

    repo.auditLogs.insert(0, {
      'timestamp': DateTime.now().toIso8601String(),
      'actor': 'ai_assistant',
      'action': 'AI_ASSISTANT_QUERY',
      'detail': 'Model=${reply.modelUsed} | Live=${reply.usedLiveOpenRouter} | Suggested=${reply.suggestedProductIds.length}',
    });

    return jsonOk(reply.toJson());
  });

  // --------------------------------------------------------------------------
  // ADMIN PANEL ENDPOINTS (Painel da Rede & Configuracao OpenRouter)
  // --------------------------------------------------------------------------
  router.get('/api/v1/admin/overview', (Request req) {
    final catalog = repo.catalogForStore('store_centro');
    final missingPhotos = catalog.where((p) => (p['image'] as String?)?.isEmpty ?? true).length;
    final missingEan = catalog.where((p) => (p['ean'] as String?)?.isEmpty ?? true).length;
    final lowStock = catalog.where((p) => ((p['stockQty'] as num?) ?? 0) < 15).length;

    return jsonOk({
      'kpis': {
        'appRevenue30d': 184620.40,
        'ordersCount30d': 1428,
        'avgTicket': 129.28,
        'activeCustomers': 892,
        'repurchaseLiftVsControl': '+18.4%',
        'controlGroupFrequency': 2.1,
        'treatmentGroupFrequency': 2.49,
        'reactivatedCustomers30d': 114,
      },
      'catalogHealth': {
        'totalSkus': catalog.length,
        'missingPhotos': missingPhotos,
        'missingEan': missingEan,
        'lowStockAlerts': lowStock,
        'qualityScorePct': 97.5,
      },
      'campaigns': repo.campaigns,
      'orders': repo.orders,
      'stores': repo.stores,
      'aiConfig': repo.aiConfig.toPublicJson(),
      'smartWeights': repo.smartRankWeights,
      'smartTelemetry': repo.smartTelemetry,
      'affinityPairs': repo.computeTopAffinityPairs(),
      'banners': repo.promoBanners,
      'categories': repo.categories,
      'bannerSpecs': repo.bannerSpecs,
      'auditLogs': repo.auditLogs.take(25).toList(),
    });
  });

  router.get('/api/v1/admin/banners', (Request req) {
    return jsonOk({
      'banners': repo.promoBanners,
      'categories': repo.categories,
      'specs': repo.bannerSpecs,
    });
  });

  router.put('/api/v1/admin/categories', (Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, Object?>;
    final rawCats = body['categories'];
    if (rawCats is! List || rawCats.isEmpty) {
      return problemDetails(
        status: 400,
        title: 'Categorias inválidas',
        detail: 'Informe uma lista "categories" não vazia.',
      );
    }

    final updated = <Map<String, Object?>>[];
    for (var i = 0; i < rawCats.length; i++) {
      final c = rawCats[i];
      if (c is! Map<String, Object?>) continue;
      final id = (c['id'] as String? ?? '').trim();
      final name = (c['name'] as String? ?? '').trim();
      final image = (c['image'] as String? ?? '').trim();
      if (id.isEmpty || name.isEmpty || image.isEmpty) continue;
      updated.add({
        'id': id,
        'name': name,
        'image': image,
        'subtitle': (c['subtitle'] as String? ?? '').trim(),
        'sortOrder': (c['sortOrder'] as num?)?.toInt() ?? (i + 1),
      });
    }

    if (updated.isEmpty) {
      return problemDetails(
        status: 422,
        title: 'Nenhuma categoria válida',
        detail: 'Cada categoria deve possuir id, nome e imagem.',
      );
    }

    repo.categories
      ..clear()
      ..addAll(updated);
    repo.auditLogs.insert(0, {
      'timestamp': DateTime.now().toIso8601String(),
      'actor': 'staff',
      'action': 'ADMIN_CATEGORIES_UPDATED',
      'detail': '${updated.length} categorias e fotos de vitrine atualizadas.',
    });

    return jsonOk({
      'categories': repo.categories,
      'specs': repo.bannerSpecs['categories'],
    });
  });

  router.put('/api/v1/admin/banners/<slot>', (Request req, String slot) async {
    if (slot != 'onboarding' && slot != 'home' && slot != 'offers') {
      return problemDetails(
        status: 400,
        title: 'Slot inválido',
        detail: 'Use slot "onboarding", "home" ou "offers".',
      );
    }
    final body = jsonDecode(await req.readAsString()) as Map<String, Object?>;
    final rawSlides = body['slides'];
    if (rawSlides is! List) {
      return problemDetails(
        status: 400,
        title: 'Slides inválidos',
        detail: 'Informe uma lista "slides" com até 5 banners.',
      );
    }
    if (rawSlides.isEmpty || rawSlides.length > 5) {
      return problemDetails(
        status: 422,
        title: 'Quantidade de slides inválida',
        detail: 'Cada banner aceita entre 1 e 5 slides.',
      );
    }

    final normalized = <Map<String, Object?>>[];
    for (var i = 0; i < rawSlides.length; i++) {
      final item = rawSlides[i];
      if (item is! Map<String, Object?>) continue;
      final title = (item['title'] as String? ?? '').trim();
      final img = (item['imageUrl'] as String? ?? '').trim();
      if (title.isEmpty || img.isEmpty) continue;
      normalized.add({
        'id': (item['id'] as String?) ?? '${slot}_slide_${i + 1}',
        'slot': slot,
        'badge': (item['badge'] as String? ?? 'Destaque da loja').trim(),
        'title': title,
        'subtitle': (item['subtitle'] as String? ?? '').trim(),
        'ctaLabel': (item['ctaLabel'] as String? ?? 'Conferir').trim(),
        'routeTarget': (item['routeTarget'] as String? ?? '/offers').trim(),
        'imageUrl': img,
        'transitionEffect':
            (item['transitionEffect'] as String? ?? 'parallax_slide').trim(),
        'accentHex': (item['accentHex'] as String? ?? '#C2410C').trim(),
        'active': item['active'] as bool? ?? true,
      });
    }

    if (normalized.isEmpty) {
      return problemDetails(
        status: 422,
        title: 'Nenhum slide válido',
        detail: 'Cada slide precisa ter título e imagem configurada.',
      );
    }

    repo.promoBanners[slot] = normalized;
    repo.auditLogs.insert(0, {
      'timestamp': DateTime.now().toIso8601String(),
      'actor': 'staff',
      'action': 'ADMIN_BANNERS_UPDATED_$slot',
      'detail': '${normalized.length} slides publicados no banner "$slot".',
    });

    return jsonOk({
      'slot': slot,
      'slides': normalized,
      'specs': repo.bannerSpecs[slot],
    });
  });

  router.get('/api/v1/recommendations/smart', (Request req) {
    final storeId = req.url.queryParameters['storeId'] ??
        (repo.userProfile['preferredStoreId'] as String);
    final cartRaw = req.url.queryParameters['cartIds'] ?? '';
    final cartIds = cartRaw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    final personalization =
        (repo.lgpdConsents['personalizationEnabled'] as bool?) ?? true;
    return jsonOk({
      'storeId': storeId,
      'weights': repo.smartRankWeights,
      'recommendations': repo.computeSmartRecommendations(
        storeId: storeId,
        cartProductIds: cartIds,
        respectConsent: personalization,
      ),
      'affinityPairs': repo.computeTopAffinityPairs(),
    });
  });

  router.get('/api/v1/admin/algorithm-config', (Request req) {
    return jsonOk({
      'weights': repo.smartRankWeights,
      'telemetry': repo.smartTelemetry,
      'affinityPairs': repo.computeTopAffinityPairs(),
    });
  });

  router.put('/api/v1/admin/algorithm-config', (Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, Object?>;
    final keys = [
      'urgencyWeight',
      'basketAffinityWeight',
      'priceArbitrageWeight',
      'contextWeight',
    ];
    for (final k in keys) {
      if (body[k] is num) {
        repo.smartRankWeights[k] =
            (body[k] as num).toDouble().clamp(0.05, 0.85);
      }
    }
    repo.auditLogs.insert(0, {
      'timestamp': DateTime.now().toIso8601String(),
      'actor': 'staff',
      'action': 'ADMIN_SMARTRANK_WEIGHTS_UPDATED',
      'detail':
          'Urg=${repo.smartRankWeights['urgencyWeight']?.toStringAsFixed(2)}, Afin=${repo.smartRankWeights['basketAffinityWeight']?.toStringAsFixed(2)}, Preço=${repo.smartRankWeights['priceArbitrageWeight']?.toStringAsFixed(2)}',
    });
    return jsonOk({
      'weights': repo.smartRankWeights,
      'telemetry': repo.smartTelemetry,
      'affinityPairs': repo.computeTopAffinityPairs(),
    });
  });

  router.get('/api/v1/admin/ai-config', (Request req) {
    return jsonOk(repo.aiConfig.toPublicJson());
  });

  router.put('/api/v1/admin/ai-config', (Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, Object?>;
    if (body['enabled'] is bool) repo.aiConfig.enabled = body['enabled'] as bool;
    if (body['baseUrl'] is String && (body['baseUrl'] as String).trim().isNotEmpty) {
      repo.aiConfig.baseUrl = (body['baseUrl'] as String).trim();
    }
    if (body['chatModel'] is String && (body['chatModel'] as String).trim().isNotEmpty) {
      repo.aiConfig.chatModel = (body['chatModel'] as String).trim();
    }
    if (body['imageModel'] is String && (body['imageModel'] as String).trim().isNotEmpty) {
      repo.aiConfig.imageModel = (body['imageModel'] as String).trim();
    }
    if (body['temperature'] is num) {
      repo.aiConfig.temperature = (body['temperature'] as num).toDouble().clamp(0.0, 1.0);
    }
    if (body['maxTokens'] is num) {
      repo.aiConfig.maxTokens = (body['maxTokens'] as num).toInt().clamp(150, 2048);
    }
    if (body['systemGuardrails'] is String) {
      repo.aiConfig.systemGuardrails = (body['systemGuardrails'] as String).trim();
    }
    if (body['apiKey'] is String && (body['apiKey'] as String).trim().isNotEmpty) {
      repo.aiConfig.apiKeyOverride = (body['apiKey'] as String).trim();
    }
    repo.auditLogs.insert(0, {
      'timestamp': DateTime.now().toIso8601String(),
      'actor': 'staff',
      'action': 'ADMIN_OPENROUTER_CONFIG_UPDATED',
      'detail': 'Modelo=${repo.aiConfig.chatModel}, Temp=${repo.aiConfig.temperature}, Enabled=${repo.aiConfig.enabled}',
    });
    return jsonOk(repo.aiConfig.toPublicJson());
  });

  router.post('/api/v1/admin/orders/<orderId>/mark-rupture', (Request req, String orderId) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, Object?>;
    final idx = repo.orders.indexWhere((o) => o['id'] == orderId);
    if (idx < 0) {
      return problemDetails(status: 404, title: 'Order not found', detail: 'Pedido não encontrado.');
    }
    final order = repo.orders[idx];
    order['status'] = 'awaiting_substitution_approval';
    order['substitutionAlert'] = {
      'originalProductId': body['originalProductId'] ?? 'prod_azeite',
      'suggestedProductId': body['suggestedProductId'] ?? 'prod_arroz_b',
      'alternativeIds': ['prod_arroz_b', 'prod_suco_laranja'],
      'expiresAt': DateTime.now().add(const Duration(minutes: 10)).toIso8601String(),
      'decision': 'pending',
    };
    return jsonOk({'ok': true, 'order': order});
  });

  return router;
}
