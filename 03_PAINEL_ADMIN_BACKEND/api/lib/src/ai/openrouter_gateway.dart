import 'dart:convert';
import 'package:http/http.dart' as http;

class AiConfig {
  AiConfig({
    required this.enabled,
    required this.baseUrl,
    required this.chatModel,
    required this.imageModel,
    required this.temperature,
    required this.maxTokens,
    required this.systemGuardrails,
    required this.apiKeyConfigured,
    this.apiKeyOverride,
  });

  bool enabled;
  String baseUrl;
  String chatModel;
  String imageModel;
  double temperature;
  int maxTokens;
  String systemGuardrails;
  bool apiKeyConfigured;
  String? apiKeyOverride;

  Map<String, Object?> toPublicJson() => {
        'enabled': enabled,
        'baseUrl': baseUrl,
        'chatModel': chatModel,
        'imageModel': imageModel,
        'temperature': temperature,
        'maxTokens': maxTokens,
        'systemGuardrails': systemGuardrails,
        'apiKeyConfigured': apiKeyConfigured || (apiKeyOverride?.isNotEmpty ?? false),
      };
}

class AiAssistantReply {
  const AiAssistantReply({
    required this.reply,
    required this.suggestedProductIds,
    required this.modelUsed,
    required this.usedLiveOpenRouter,
    this.disclaimer = 'Preços e estoque conferidos na loja selecionada. Nenhum item foi adicionado sem sua confirmação.',
  });

  final String reply;
  final List<String> suggestedProductIds;
  final String modelUsed;
  final bool usedLiveOpenRouter;
  final String disclaimer;

  Map<String, Object?> toJson() => {
        'reply': reply,
        'suggestedProductIds': suggestedProductIds,
        'modelUsed': modelUsed,
        'usedLiveOpenRouter': usedLiveOpenRouter,
        'disclaimer': disclaimer,
      };
}

class OpenRouterGateway {
  OpenRouterGateway({
    required String defaultApiKey,
    http.Client? httpClient,
  })  : _defaultApiKey = defaultApiKey,
        _http = httpClient ?? http.Client();

  final String _defaultApiKey;
  final http.Client _http;

  Future<AiAssistantReply> askAssistant({
    required AiConfig config,
    required String userPrompt,
    required String storeName,
    required List<Map<String, Object?>> catalogSnapshot,
    required List<Map<String, Object?>> replenishmentSnapshot,
    required List<String> restrictions,
    List<Map<String, Object?>> smartRecommendationsSnapshot = const [],
    List<String> cartSummary = const [],
  }) async {
    if (!config.enabled) {
      return const AiAssistantReply(
        reply: 'O Assistente de IA está temporariamente pausado pelo painel da rede.',
        suggestedProductIds: [],
        modelUsed: 'disabled',
        usedLiveOpenRouter: false,
      );
    }

    final effectiveKey = (config.apiKeyOverride != null && config.apiKeyOverride!.trim().isNotEmpty)
        ? config.apiKeyOverride!.trim()
        : _defaultApiKey.trim();

    if (effectiveKey.isEmpty) {
      return _deterministicFallback(
        userPrompt: userPrompt,
        catalogSnapshot: catalogSnapshot,
        replenishmentSnapshot: replenishmentSnapshot,
      );
    }

    final systemPrompt = '''
Você é o Assistente Pessoal de Compras com SmartRank v2 do SuperRap Smart Market para a loja "$storeName".
DIRETRIZES OBRIGATÓRIAS DE SEGURANÇA E VERACIDADE (Documento Mestre v3.0):
1. NUNCA invente preços, estoques, descontos ou produtos que não estejam no JSON de catálogo abaixo.
2. NUNCA diga que adicionou algo ao carrinho automaticamente — apenas sugira itens para o cliente revisar e confirmar.
3. Use linguagem honesta: diga "pode estar na hora de repor" e sinalize valores totais como estimativa.
4. Explique o motivo (ritmo da despensa, afinidade Basket-DNA na cesta ou economia equivalente).
5. Respeite restrições informadas: ${restrictions.isEmpty ? 'nenhuma restrição informada' : restrictions.join(', ')}.
6. Sacola atual do cliente: ${cartSummary.isEmpty ? 'vazia no momento' : cartSummary.join(', ')}.
7. Guardrails do administrador: ${config.systemGuardrails}
8. Responda em JSON válido estrito no formato:
{"reply":"texto curto, claro e cordial em português brasileiro","suggestedProductIds":["id1","id2"]}

CATÁLOGO VERIFICADO DA LOJA (preço e estoque em tempo real):
${jsonEncode(catalogSnapshot)}

JANELA DE REPOSIÇÃO DO CLIENTE:
${jsonEncode(replenishmentSnapshot)}

SINAIS SMARTRANK v2 E BASKET-DNA:
${jsonEncode(smartRecommendationsSnapshot)}
''';

    try {
      final uri = Uri.parse('${config.baseUrl.replaceAll(RegExp(r'/$'), '')}/chat/completions');
      final response = await _http
          .post(
            uri,
            headers: {
              'Authorization': 'Bearer $effectiveKey',
              'Content-Type': 'application/json',
              'HTTP-Referer': 'https://superrap.smartmarket.local',
              'X-Title': 'SuperRap Smart Market',
            },
            body: jsonEncode({
              'model': config.chatModel,
              'temperature': config.temperature,
              'max_tokens': config.maxTokens < 900 ? 900 : config.maxTokens,
              'reasoning': const {'effort': 'low'},
              'response_format': const {'type': 'json_object'},
              'messages': [
                {'role': 'system', 'content': systemPrompt},
                {'role': 'user', 'content': userPrompt},
              ],
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, Object?>;
        final choices = decoded['choices'] as List<Object?>? ?? const [];
        if (choices.isNotEmpty) {
          final first = choices.first as Map<String, Object?>;
          final message = first['message'] as Map<String, Object?>?;
          final rawContent = (message?['content'] as String? ?? '').trim();
          final parsed = _extractJsonOrText(rawContent, catalogSnapshot);
          return AiAssistantReply(
            reply: parsed.$1,
            suggestedProductIds: parsed.$2,
            modelUsed: (decoded['model'] as String?) ?? config.chatModel,
            usedLiveOpenRouter: true,
          );
        }
      }
    } catch (_) {
      // Fallback determinístico seguro abaixo caso sem internet ou timeout
    }

    return _deterministicFallback(
      userPrompt: userPrompt,
      catalogSnapshot: catalogSnapshot,
      replenishmentSnapshot: replenishmentSnapshot,
    );
  }

  (String, List<String>) _extractJsonOrText(
    String raw,
    List<Map<String, Object?>> catalogSnapshot,
  ) {
    final validIds = catalogSnapshot.map((e) => e['id'] as String).toSet();
    final cleaned = raw
        .replaceAll(RegExp(r'^```(?:json)?\s*', multiLine: true), '')
        .replaceAll(RegExp(r'\s*```$', multiLine: true), '')
        .trim();

    final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(cleaned);
    if (jsonMatch != null) {
      try {
        final obj = jsonDecode(jsonMatch.group(0)!) as Map<String, Object?>;
        final reply = (obj['reply'] as String?)?.trim() ?? cleaned;
        final ids = (obj['suggestedProductIds'] as List<Object?>? ?? const [])
            .whereType<String>()
            .where(validIds.contains)
            .toList();
        return (reply, ids);
      } catch (_) {}
    }

    // Handle partially truncated JSON string cleanly instead of leaking JSON syntax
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

    final matchedIds = validIds.where((id) => cleaned.contains(id)).take(4).toList();
    final fallbackIds = matchedIds.isNotEmpty
        ? matchedIds
        : catalogSnapshot
              .where(
                (item) => displayText.toLowerCase().contains(
                  (item['name'] as String).toLowerCase(),
                ),
              )
              .map((item) => item['id'] as String)
              .take(4)
              .toList();
    return (displayText, fallbackIds);
  }

  AiAssistantReply _deterministicFallback({
    required String userPrompt,
    required List<Map<String, Object?>> catalogSnapshot,
    required List<Map<String, Object?>> replenishmentSnapshot,
  }) {
    final lower = userPrompt.toLowerCase();
    if (lower.contains('econom')) {
      final offers = catalogSnapshot
          .where((p) => p['promoPrice'] != null || p['equivalenceGroupId'] != null)
          .map((p) => p['id'] as String)
          .take(4)
          .toList();
      return AiAssistantReply(
        reply:
            'Separei opções em oferta e alternativas equivalentes com menor preço por unidade na sua loja. Valores estimados conforme estoque atual.',
        suggestedProductIds: offers,
        modelUsed: 'superrap-rules-fallback',
        usedLiveOpenRouter: false,
      );
    }

    final repIds = replenishmentSnapshot.map((r) => r['productId'] as String).take(4).toList();
    final ids = repIds.isNotEmpty
        ? repIds
        : catalogSnapshot.take(4).map((p) => p['id'] as String).toList();
    return AiAssistantReply(
      reply:
          'Com base no seu histórico de compras, estes itens podem estar perto da hora de repor. Revise os preços atuais da loja antes de adicionar à sacola.',
      suggestedProductIds: ids,
      modelUsed: 'superrap-rules-fallback',
      usedLiveOpenRouter: false,
    );
  }
}
