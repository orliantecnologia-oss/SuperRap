import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/domain/app_models.dart';
import '../intelligence/smart_recommendation_engine.dart';
import '../utils/formatters.dart';

@immutable
class AiAssistantMessage {
  const AiAssistantMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.createdAt,
    this.suggestedProducts = const [],
    this.modelUsed,
    this.usedLiveOpenRouter = false,
    this.disclaimer,
  });

  final String id;
  final bool isUser;
  final String text;
  final DateTime createdAt;
  final List<GroceryProduct> suggestedProducts;
  final String? modelUsed;
  final bool usedLiveOpenRouter;
  final String? disclaimer;
}

@immutable
class AiAdminConnectionConfig {
  const AiAdminConnectionConfig({
    this.enabled = true,
    this.baseUrl = 'https://openrouter.ai/api/v1',
    this.chatModel = 'google/gemini-3.8-flash',
    this.temperature = 0.25,
    this.systemGuardrails =
        'Nunca inventar preço, estoque ou oferta; exigir confirmação expressa do cliente.',
    this.backendApiUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8085',
    ),
  });

  final bool enabled;
  final String baseUrl;
  final String chatModel;
  final double temperature;
  final String systemGuardrails;
  final String backendApiUrl;

  AiAdminConnectionConfig copyWith({
    bool? enabled,
    String? baseUrl,
    String? chatModel,
    double? temperature,
    String? systemGuardrails,
    String? backendApiUrl,
  }) {
    return AiAdminConnectionConfig(
      enabled: enabled ?? this.enabled,
      baseUrl: baseUrl ?? this.baseUrl,
      chatModel: chatModel ?? this.chatModel,
      temperature: temperature ?? this.temperature,
      systemGuardrails: systemGuardrails ?? this.systemGuardrails,
      backendApiUrl: backendApiUrl ?? this.backendApiUrl,
    );
  }
}

/// Connects SuperRap Smart Market AI Assistant to OpenRouter either via the
/// Modular Backend Proxy (preferred in production) or directly with a key
/// configured at build-time (`--dart-define`) or stored in FlutterSecureStorage.
class OpenRouterAiService {
  OpenRouterAiService({
    Dio? dio,
    FlutterSecureStorage? secureStorage,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 25),
              ),
            ),
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final Dio _dio;
  final FlutterSecureStorage _secureStorage;

  static const _storageKeyName = 'superrap_openrouter_api_key';
  static const _compileTimeKey = String.fromEnvironment('OPENROUTER_API_KEY');
  static const _compileTimeModel = String.fromEnvironment(
    'OPENROUTER_CHAT_MODEL',
    defaultValue: 'google/gemini-3.8-flash',
  );

  Future<String?> readConfiguredKey() async {
    try {
      final stored = await _secureStorage.read(key: _storageKeyName);
      if (stored != null && stored.trim().isNotEmpty) {
        return stored.trim();
      }
    } catch (_) {
      // Web/test fallback when secure storage unavailable
    }
    if (_compileTimeKey.trim().isNotEmpty) {
      return _compileTimeKey.trim();
    }
    return null;
  }

  Future<void> saveKey(String apiKey) async {
    try {
      final trimmed = apiKey.trim();
      if (trimmed.isEmpty) {
        await _secureStorage.delete(key: _storageKeyName);
      } else {
        await _secureStorage.write(key: _storageKeyName, value: trimmed);
      }
    } catch (_) {}
  }

  /// Syncs Admin Panel AI configuration (chatModel, temperature, enabled, guardrails)
  /// when the backend server is reachable.
  Future<AiAdminConnectionConfig> syncAdminConfig(
    AiAdminConnectionConfig current,
  ) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        '${current.backendApiUrl}/api/v1/admin/ai-config',
      );
      final data = resp.data;
      if (data != null) {
        return current.copyWith(
          enabled: data['enabled'] as bool? ?? current.enabled,
          baseUrl: data['baseUrl'] as String? ?? current.baseUrl,
          chatModel: data['chatModel'] as String? ?? current.chatModel,
          temperature: (data['temperature'] as num?)?.toDouble() ?? current.temperature,
          systemGuardrails:
              data['systemGuardrails'] as String? ?? current.systemGuardrails,
        );
      }
    } catch (_) {}
    return current;
  }

  /// Syncs Admin-configured SmartRank v2 weights when the backend server is reachable.
  Future<SmartRankWeights> syncSmartRankWeights(
    SmartRankWeights current,
    String backendApiUrl,
  ) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        '$backendApiUrl/api/v1/admin/algorithm-config',
      );
      final weights = resp.data?['weights'] as Map<String, dynamic>?;
      if (weights != null) {
        return SmartRankWeights(
          urgencyWeight:
              (weights['urgencyWeight'] as num?)?.toDouble() ??
              current.urgencyWeight,
          basketAffinityWeight:
              (weights['basketAffinityWeight'] as num?)?.toDouble() ??
              current.basketAffinityWeight,
          priceArbitrageWeight:
              (weights['priceArbitrageWeight'] as num?)?.toDouble() ??
              current.priceArbitrageWeight,
          contextWeight:
              (weights['contextWeight'] as num?)?.toDouble() ??
              current.contextWeight,
        );
      }
    } catch (_) {}
    return current;
  }

  /// Syncs Admin-configured slide banners (`onboarding`, `home`, `offers` slots)
  /// and customizable store categories from backend.
  Future<
      ({
        List<AppBannerSlide> onboarding,
        List<AppBannerSlide> home,
        List<AppBannerSlide> offers,
        List<ProductCategory> categories,
      })?> syncPromoBanners(String backendApiUrl) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        '$backendApiUrl/api/v1/banners',
      );
      final banners = resp.data?['banners'] as Map<String, dynamic>?;
      final catsRaw = (resp.data?['categories'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ProductCategory.fromJson)
          .where((c) => c.id.isNotEmpty && c.name.isNotEmpty)
          .toList();
      if (banners != null) {
        final onboardingRaw =
            (banners['onboarding'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>()
                .map(AppBannerSlide.fromJson)
                .toList();
        final homeRaw = (banners['home'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(AppBannerSlide.fromJson)
            .toList();
        final offersRaw = (banners['offers'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(AppBannerSlide.fromJson)
            .toList();
        return (
          onboarding: onboardingRaw,
          home: homeRaw,
          offers: offersRaw,
          categories: catsRaw,
        );
      }
    } catch (_) {}
    return null;
  }

  Future<AiAssistantMessage> ask({
    required String prompt,
    required StoreLocation store,
    required List<GroceryProduct> catalog,
    required List<ReplenishmentSuggestion> replenishments,
    required AiAdminConnectionConfig adminConfig,
    required List<String> restrictions,
    List<SmartRecommendation> smartRecommendations = const [],
    List<SmartMissionBundle> missions = const [],
    List<String> cartSummary = const [],
  }) async {
    if (!adminConfig.enabled) {
      return AiAssistantMessage(
        id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
        isUser: false,
        text:
            'O assistente conversacional foi pausado nas configurações da rede. Você ainda pode usar "Sua próxima compra" e "Minhas listas".',
        createdAt: DateTime.now(),
      );
    }

    // 1. Try Backend AI Gateway first (keeps server secret off device in prod)
    try {
      final backendResp = await _dio.post<Map<String, dynamic>>(
        '${adminConfig.backendApiUrl}/api/v1/ai/assistant',
        data: {
          'prompt': prompt,
          'storeId': store.id,
          'cartSummary': cartSummary,
          'smartSignals': smartRecommendations
              .take(5)
              .map(
                (r) => {
                  'productId': r.product.id,
                  'score': r.score,
                  'signal': r.primarySignal,
                  'reason': r.reasonBadge,
                },
              )
              .toList(),
        },
      );
      final data = backendResp.data;
      if (data != null && (data['reply'] as String?)?.isNotEmpty == true) {
        final ids = (data['suggestedProductIds'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toSet();
        final suggested = catalog.where((p) => ids.contains(p.id)).toList();
        return AiAssistantMessage(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
          isUser: false,
          text: data['reply'] as String,
          createdAt: DateTime.now(),
          suggestedProducts: suggested,
          modelUsed: data['modelUsed'] as String?,
          usedLiveOpenRouter: data['usedLiveOpenRouter'] as bool? ?? false,
          disclaimer: data['disclaimer'] as String?,
        );
      }
    } catch (_) {
      // Backend offline — fall through to direct OpenRouter if dev/user key exists
    }

    // 2. Direct OpenRouter inference (when --dart-define or secure storage key exists)
    final apiKey = await readConfiguredKey();
    if (apiKey != null && apiKey.isNotEmpty) {
      final model = adminConfig.chatModel.isNotEmpty
          ? adminConfig.chatModel
          : _compileTimeModel;
      final catalogJson = catalog
          .where((p) => p.isAvailable)
          .map(
            (p) => {
              'id': p.id,
              'name': '${p.name} ${p.sizeLabel}',
              'brand': p.brand,
              'price': p.price,
              'promoPrice': p.promoPrice,
              'stockQty': p.stockQty,
              'unitPrice': Formatters.unitPrice(
                p.effectivePrice,
                p.unitQuantity,
                p.unitMeasure,
              ),
              'equivalenceGroupId': p.equivalenceGroupId,
            },
          )
          .toList();

      final repJson = replenishments
          .map(
            (r) => {
              'productId': r.product.id,
              'name': r.product.name,
              'medianDays': r.medianIntervalDays,
              'confidence': r.confidenceScore,
              'reason': r.reasonText,
            },
          )
          .toList();

      final smartJson = smartRecommendations
          .take(6)
          .map(
            (r) => {
              'productId': r.product.id,
              'name': r.product.name,
              'smartScore': r.score,
              'primarySignal': r.primarySignal,
              'reason': '${r.reasonBadge}: ${r.detailedReason}',
              if (r.estimatedDaysRemaining != null)
                'estimatedDaysRemaining': r.estimatedDaysRemaining,
            },
          )
          .toList();

      final missionJson = missions
          .map(
            (m) => {
              'title': m.title,
              'productIds': m.products.map((p) => p.id).toList(),
              'totalEstimate': m.totalPrice,
              'savings': m.totalSavings,
            },
          )
          .toList();

      final systemPrompt = '''
Você é o Assistente Pessoal de Compras com SmartRank v2 do SuperRap Smart Market na loja "${store.name}".
Regras obrigatórias:
- NUNCA invente preço, estoque, unidade ou promoção fora do JSON abaixo.
- NUNCA afirme que já adicionou itens ao carrinho; o cliente revisa e toca em "Adicionar".
- Diga "pode estar na hora de repor" / "ritmo estimado" e indique valores totais como estimativa.
- Explique por que está sugerindo cada item (afinidade na cesta, ritmo da despensa ou economia).
- Restrições informadas: ${restrictions.isEmpty ? 'nenhuma' : restrictions.join(', ')}.
- Sacola atual do cliente: ${cartSummary.isEmpty ? 'vazia no momento' : cartSummary.join(', ')}.
- Guardrail da rede: ${adminConfig.systemGuardrails}
Responda estritamente em JSON válido: {"reply":"texto claro em PT-BR","suggestedProductIds":["id1","id2"]}

CATÁLOGO VERIFICADO DA LOJA:
${jsonEncode(catalogJson)}

JANELA DE REPOSIÇÃO DO CLIENTE:
${jsonEncode(repJson)}

SINAIS SMARTRANK v2 E BASKET-DNA:
${jsonEncode(smartJson)}

MISSÕES DE COMPRA SUGERIDAS NA LOJA:
${jsonEncode(missionJson)}
''';

      try {
        final resp = await _dio.post<Map<String, dynamic>>(
          '${adminConfig.baseUrl}/chat/completions',
          options: Options(
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
              'HTTP-Referer': 'https://superrap.smartmarket.app',
              'X-Title': 'SuperRap Smart Market',
            },
          ),
          data: {
            'model': model,
            'temperature': adminConfig.temperature,
            'max_tokens': 950,
            'reasoning': const {'effort': 'low'},
            'response_format': const {'type': 'json_object'},
            'messages': [
              {'role': 'system', 'content': systemPrompt},
              {'role': 'user', 'content': prompt},
            ],
          },
        );
        final choices = resp.data?['choices'] as List<dynamic>? ?? const [];
        if (choices.isNotEmpty) {
          final first = choices.first as Map<String, dynamic>;
          final message = first['message'] as Map<String, dynamic>?;
          final raw = (message?['content'] as String? ?? '').trim();
          final parsed = _parseReply(raw, catalog);
          return AiAssistantMessage(
            id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
            isUser: false,
            text: parsed.$1,
            createdAt: DateTime.now(),
            suggestedProducts: parsed.$2,
            modelUsed: (resp.data?['model'] as String?) ?? model,
            usedLiveOpenRouter: true,
            disclaimer:
                'Preços e disponibilidade conferidos na loja ${store.name}. Nenhuma cobrança ou inclusão sem sua confirmação.',
          );
        }
      } catch (_) {
        // Safe deterministic fallback below
      }
    }

    // 3. Deterministic offline fallback grounded strictly on real local catalog
    return _deterministicFallback(
      prompt: prompt,
      store: store,
      catalog: catalog,
      replenishments: replenishments,
      smartRecommendations: smartRecommendations,
      missions: missions,
    );
  }

  (String, List<GroceryProduct>) _parseReply(
    String raw,
    List<GroceryProduct> catalog,
  ) {
    final map = {for (final p in catalog) p.id: p};
    final cleaned = raw
        .replaceAll(RegExp(r'^```(?:json)?\s*', multiLine: true), '')
        .replaceAll(RegExp(r'\s*```$', multiLine: true), '')
        .trim();
    final match = RegExp(r'\{[\s\S]*\}').firstMatch(cleaned);
    if (match != null) {
      try {
        final decoded = jsonDecode(match.group(0)!) as Map<String, dynamic>;
        final reply = (decoded['reply'] as String?)?.trim() ?? cleaned;
        final ids = (decoded['suggestedProductIds'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .map((id) => map[id])
            .whereType<GroceryProduct>()
            .toList();
        return (reply, ids);
      } catch (_) {}
    }
    final partialReply = RegExp(
      r'"reply"\s*:\s*"((?:[^"\\]|\\.)*)(?:"|$)',
      dotAll: true,
    ).firstMatch(cleaned);
    final displayText = partialReply != null
        ? partialReply
              .group(1)!
              .replaceAll(r'\n', '\n')
              .replaceAll(r'\"', '"')
              .trim()
        : cleaned;
    final byId = map.keys
        .where((id) => cleaned.contains(id))
        .map((id) => map[id])
        .whereType<GroceryProduct>()
        .take(4)
        .toList();
    final mentioned = byId.isNotEmpty
        ? byId
        : catalog
              .where(
                (p) => displayText.toLowerCase().contains(p.name.toLowerCase()),
              )
              .take(4)
              .toList();
    return (displayText, mentioned);
  }

  AiAssistantMessage _deterministicFallback({
    required String prompt,
    required StoreLocation store,
    required List<GroceryProduct> catalog,
    required List<ReplenishmentSuggestion> replenishments,
    List<SmartRecommendation> smartRecommendations = const [],
    List<SmartMissionBundle> missions = const [],
  }) {
    final lower = prompt.toLowerCase();
    if (lower.contains('massa') ||
        lower.contains('almoço') ||
        lower.contains('almoco') ||
        lower.contains('jantar')) {
      final pastaMission = missions
          .where((m) => m.id == 'mission_massa' || m.id == 'mission_saudavel')
          .firstOrNull;
      if (pastaMission != null) {
        return AiAssistantMessage(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
          isUser: false,
          text:
              'Pelo seu histórico na loja ${store.name}, montei "${pastaMission.title}": ${pastaMission.subtitle}. Total estimado de ${Formatters.currency(pastaMission.totalPrice)} (economia de ${Formatters.currency(pastaMission.totalSavings)} em ofertas). Revise e adicione só o que precisar.',
          createdAt: DateTime.now(),
          suggestedProducts: pastaMission.products,
          modelUsed: 'superrap-smartrank-v2-local',
          usedLiveOpenRouter: false,
          disclaimer:
              'Sugestão com estoque e preços verificados na loja ${store.name}.',
        );
      }
    }

    if (lower.contains('acabar') ||
        lower.contains('ritmo') ||
        lower.contains('despensa') ||
        lower.contains('repor')) {
      final topUrgent = smartRecommendations
          .where((r) => r.primarySignal == 'urgencia' || (r.estimatedDaysRemaining ?? 99) <= 2)
          .map((r) => r.product)
          .take(4)
          .toList();
      final items = topUrgent.isNotEmpty
          ? topUrgent
          : replenishments.map((r) => r.product).take(4).toList();
      final est = items.fold(0.0, (s, p) => s + p.effectivePrice);
      return AiAssistantMessage(
        id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
        isUser: false,
        text:
            'Pelo ritmo estimado das suas últimas compras, ${items.length} itens podem estar perto da hora de repor (estimativa ${Formatters.currency(est)}). Confira abaixo e confirme o que quiser levar.',
        createdAt: DateTime.now(),
        suggestedProducts: items,
        modelUsed: 'superrap-smartrank-v2-local',
        usedLiveOpenRouter: false,
        disclaimer:
            'Estimativa baseada nos seus pedidos anteriores em ${store.name}.',
      );
    }

    if (lower.contains('econom') || lower.contains('barat') || lower.contains('troca')) {
      final savings = catalog
          .where((p) => p.hasActiveOffer || p.id == 'prod_arroz_b')
          .take(4)
          .toList();
      final total = savings.fold(0.0, (s, p) => s + p.effectivePrice);
      return AiAssistantMessage(
        id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
        isUser: false,
        text:
            'Encontrei ${savings.length} opções para economizar na loja ${store.name}, somando valor estimado de ${Formatters.currency(total)}. Você pode revisar e adicionar apenas o que precisar.',
        createdAt: DateTime.now(),
        suggestedProducts: savings,
        modelUsed: 'superrap-smartrank-v2-local',
        usedLiveOpenRouter: false,
        disclaimer:
            'Preços e estoque conferidos na loja ${store.name}.',
      );
    }

    final items = smartRecommendations.isNotEmpty
        ? smartRecommendations.map((r) => r.product).take(4).toList()
        : (replenishments.isNotEmpty
              ? replenishments.map((r) => r.product).take(4).toList()
              : catalog.where((p) => p.isHabitual && p.isAvailable).take(4).toList());
    final est = items.fold(0.0, (s, p) => s + p.effectivePrice);
    return AiAssistantMessage(
      id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      text:
          'Na loja ${store.name}, separei ${items.length} sugestões combinando seu ritmo de compra, preferências e ofertas ativas (estimativa ${Formatters.currency(est)}). Revise cada item antes de adicionar.',
      createdAt: DateTime.now(),
      suggestedProducts: items,
      modelUsed: 'superrap-smartrank-v2-local',
      usedLiveOpenRouter: false,
      disclaimer:
          'Sugestões transparentes com estoque verificado em ${store.name}.',
    );
  }
}
