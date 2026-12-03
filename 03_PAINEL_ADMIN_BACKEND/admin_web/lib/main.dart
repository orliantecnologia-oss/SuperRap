import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'banner_studio_panel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  try {
    await GoogleFonts.pendingFonts([
      GoogleFonts.ibmPlexSans(fontWeight: FontWeight.w400),
      GoogleFonts.ibmPlexSans(fontWeight: FontWeight.w600),
      GoogleFonts.ibmPlexSans(fontWeight: FontWeight.w700),
    ]);
  } catch (_) {}
  runApp(const SuperRapAdminApp());
}

/// Archetype 6 — Enterprise / Operations Dense (direção visual própria desktop/tablet).
class SuperRapAdminApp extends StatelessWidget {
  const SuperRapAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData.light(useMaterial3: true);
    TextTheme ibmText;
    try {
      ibmText = GoogleFonts.ibmPlexSansTextTheme(baseTheme.textTheme);
    } catch (_) {
      ibmText = baseTheme.textTheme;
    }

    return MaterialApp(
      title: 'SuperRap Admin — Painel da Rede',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF3F6F8),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF0F4C3A),
          secondary: Color(0xFF0D9488),
          surface: Color(0xFFFFFFFF),
          onSurface: Color(0xFF0F172A),
          outline: Color(0xFFE2E8F0),
        ),
        textTheme: ibmText,
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
      ),
      home: const AdminShellPage(),
    );
  }
}

class AdminShellPage extends StatefulWidget {
  const AdminShellPage({super.key});

  @override
  State<AdminShellPage> createState() => _AdminShellPageState();
}

class _AdminShellPageState extends State<AdminShellPage> {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://localhost:8085',
      ),
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  int _navIndex = 0;
  bool _backendConnected = false;
  bool _savingAi = false;
  bool _savingWeights = false;
  bool _testingAi = false;
  String? _aiTestResult;

  // SmartRank v2 Admin Tuning Weights
  double _wUrgency = 0.36;
  double _wAffinity = 0.28;
  double _wPrice = 0.22;
  double _wContext = 0.14;

  // OpenRouter Admin Config state
  bool _aiEnabled = true;
  final _baseUrlCtrl =
      TextEditingController(text: 'https://openrouter.ai/api/v1');
  String _selectedModel = 'google/gemini-3.8-flash';
  double _temperature = 0.25;
  int _maxTokens = 700;
  final _guardrailsCtrl = TextEditingController(
    text:
        'Nunca inventar preço, estoque ou oferta; exigir confirmação expressa do cliente antes de adicionar à sacola.',
  );
  final _apiKeyCtrl = TextEditingController();
  final _testPromptCtrl = TextEditingController(
    text: 'Monte minha lista da semana focada em economia',
  );

  static const _availableModels = [
    'google/gemini-3.8-flash',
    'deepseek/deepseek-v4.1-flash',
    'qwen/qwen3.8-flash',
    'google/gemini-nano-banana-2.1',
  ];

  // Live or fallback admin overview data
  Map<String, dynamic> _overview = {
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
      'totalSkus': 29,
      'missingPhotos': 0,
      'missingEan': 0,
      'lowStockAlerts': 1,
      'qualityScorePct': 98.4,
    },
    'smartTelemetry': {
      'impressions': 1840,
      'clicks': 612,
      'adds': 348,
    },
    'affinityPairs': [
      {
        'productA': 'Macarrão espaguete grano duro',
        'productB': 'Passata de tomate italiana',
        'affinityPct': 94,
      },
      {
        'productA': 'Café tradicional',
        'productB': 'Leite integral UHT',
        'affinityPct': 92,
      },
      {
        'productA': 'Arroz tipo 1 Marca B',
        'productB': 'Feijão carioca tipo 1',
        'affinityPct': 90,
      },
      {
        'productA': 'Filé de peito de frango',
        'productB': 'Brócolis ninja fresco',
        'affinityPct': 86,
      },
    ],
    'campaigns': [
      {
        'id': 'camp_01',
        'title': 'Café & Manhã Recorrente',
        'segment': 'Compradores frequentes de café e lácteos',
        'status': 'active',
        'impressions': 1420,
        'clicks': 384,
        'conversions': 168,
        'attributedRevenue': 6420.50,
      },
      {
        'id': 'camp_02',
        'title': 'Reativação 30+ dias sem compra',
        'segment': 'Clientes inativos há 30 dias',
        'status': 'active',
        'impressions': 610,
        'clicks': 145,
        'conversions': 58,
        'attributedRevenue': 4890.00,
      },
    ],
    'orders': [
      {
        'id': 'ord_48290',
        'orderNumber': '#SR-48290',
        'scheduledWindow': 'Hoje, 16h00 – 17h00',
        'status': 'awaiting_substitution_approval',
        'totalAmount': 72.78,
      },
    ],
    'auditLogs': [
      {
        'timestamp': 'Agora',
        'actor': 'system',
        'action': 'REPLENISHMENT_BATCH_COMPLETED',
        'detail': 'Limiar >= 3 compras e confiança >= 0.65.',
      },
    ],
  };

  @override
  void initState() {
    super.initState();
    _fetchOverview();
  }

  @override
  void dispose() {
    _baseUrlCtrl.dispose();
    _guardrailsCtrl.dispose();
    _apiKeyCtrl.dispose();
    _testPromptCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchOverview() async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>('/api/v1/admin/overview');
      if (resp.data != null && mounted) {
        final ai = resp.data!['aiConfig'] as Map<String, dynamic>?;
        final sw = resp.data!['smartWeights'] as Map<String, dynamic>?;
        setState(() {
          _overview = resp.data!;
          _backendConnected = true;
          if (sw != null) {
            _wUrgency = (sw['urgencyWeight'] as num?)?.toDouble() ?? _wUrgency;
            _wAffinity =
                (sw['basketAffinityWeight'] as num?)?.toDouble() ?? _wAffinity;
            _wPrice =
                (sw['priceArbitrageWeight'] as num?)?.toDouble() ?? _wPrice;
            _wContext =
                (sw['contextWeight'] as num?)?.toDouble() ?? _wContext;
          }
          if (ai != null) {
            _aiEnabled = ai['enabled'] as bool? ?? true;
            _baseUrlCtrl.text = ai['baseUrl'] as String? ?? _baseUrlCtrl.text;
            final model = ai['chatModel'] as String?;
            if (model != null && _availableModels.contains(model)) {
              _selectedModel = model;
            }
            _temperature = (ai['temperature'] as num?)?.toDouble() ?? 0.25;
            _maxTokens = (ai['maxTokens'] as num?)?.toInt() ?? 700;
            _guardrailsCtrl.text =
                ai['systemGuardrails'] as String? ?? _guardrailsCtrl.text;
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _backendConnected = false);
    }
  }

  Future<void> _saveAiConfig() async {
    setState(() => _savingAi = true);
    try {
      await _dio.put<Map<String, dynamic>>(
        '/api/v1/admin/ai-config',
        data: {
          'enabled': _aiEnabled,
          'baseUrl': _baseUrlCtrl.text.trim(),
          'chatModel': _selectedModel,
          'temperature': _temperature,
          'maxTokens': _maxTokens,
          'systemGuardrails': _guardrailsCtrl.text.trim(),
          if (_apiKeyCtrl.text.trim().isNotEmpty)
            'apiKey': _apiKeyCtrl.text.trim(),
        },
      );
      _apiKeyCtrl.clear();
      await _fetchOverview();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Configuração OpenRouter salva e aplicada no servidor!'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Servidor API offline em localhost:8085. Inicie bin/server.dart para sincronizar.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _savingAi = false);
    }
  }

  Future<void> _saveSmartRankWeights() async {
    setState(() => _savingWeights = true);
    try {
      await _dio.put<Map<String, dynamic>>(
        '/api/v1/admin/algorithm-config',
        data: {
          'urgencyWeight': _wUrgency,
          'basketAffinityWeight': _wAffinity,
          'priceArbitrageWeight': _wPrice,
          'contextWeight': _wContext,
        },
      );
      await _fetchOverview();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pesos do SmartRank v2 salvos no servidor!'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Servidor API offline em localhost:8085. Pesos aplicados no preview.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _savingWeights = false);
    }
  }

  Future<void> _testOpenRouterLive() async {
    setState(() {
      _testingAi = true;
      _aiTestResult = null;
    });
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/ai/assistant',
        data: {
          'prompt': _testPromptCtrl.text.trim(),
          'storeId': 'store_centro',
        },
      );
      if (mounted && resp.data != null) {
        final d = resp.data!;
        setState(() {
          _aiTestResult =
              'Modelo: ${d['modelUsed']} | OpenRouter Live: ${d['usedLiveOpenRouter']}\n\n'
              'Resposta:\n${d['reply']}\n\n'
              'SKUs sugeridos: ${(d['suggestedProductIds'] as List?)?.join(', ')}';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _aiTestResult =
              'Não foi possível alcançar o gateway local em http://localhost:8085. Execute o servidor Dart (bin/server.dart).';
        });
      }
    } finally {
      if (mounted) setState(() => _testingAi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brl = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Row(
          children: [
            Icon(LucideIcons.layoutDashboard, size: 20, color: Color(0xFF34D399)),
            SizedBox(width: 10),
            Text(
              'SuperRap Network Console',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _backendConnected
                  ? const Color(0xFF065F46)
                  : const Color(0xFF334155),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _backendConnected ? LucideIcons.wifi : LucideIcons.serverOff,
                  size: 13,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  _backendConnected ? 'API Online :8085' : 'Modo Preview Local',
                  style: const TextStyle(fontSize: 12, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Row(
        children: [
          NavigationRail(
            extended: isWide,
            selectedIndex: _navIndex,
            onDestinationSelected: (i) => setState(() => _navIndex = i),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(LucideIcons.chartColumn),
                label: Text('Dashboard & Controle'),
              ),
              NavigationRailDestination(
                icon: Icon(LucideIcons.sparkles),
                label: Text('Inteligência & OpenRouter'),
              ),
              NavigationRailDestination(
                icon: Icon(LucideIcons.images),
                label: Text('Banners & Vitrine'),
              ),
              NavigationRailDestination(
                icon: Icon(LucideIcons.packageCheck),
                label: Text('Separação & Ruptura'),
              ),
              NavigationRailDestination(
                icon: Icon(LucideIcons.database),
                label: Text('Catálogo & Campanhas'),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: switch (_navIndex) {
                0 => _buildDashboardTab(brl),
                1 => _buildOpenRouterAiTab(),
                2 => BannerStudioPanel(
                    dio: _dio,
                    initialBanners:
                        (_overview['banners'] as Map<String, dynamic>?) ??
                        const {},
                    initialCategories:
                        (_overview['categories'] as List<dynamic>?) ??
                        const [],
                    initialSpecs:
                        (_overview['bannerSpecs'] as Map<String, dynamic>?) ??
                        const {},
                    onPublished: _fetchOverview,
                  ),
                3 => _buildOperationsTab(brl),
                _ => _buildCatalogTab(brl),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardTab(NumberFormat brl) {
    final kpis = _overview['kpis'] as Map<String, dynamic>;
    final health = _overview['catalogHealth'] as Map<String, dynamic>;
    final telemetry =
        (_overview['smartTelemetry'] as Map<String, dynamic>?) ??
        const {'impressions': 1840, 'clicks': 612, 'adds': 348};
    final pairs =
        (_overview['affinityPairs'] as List<dynamic>?) ?? const <dynamic>[];
    final imp = (telemetry['impressions'] as num?)?.toInt() ?? 1840;
    final clk = (telemetry['clicks'] as num?)?.toInt() ?? 612;
    final adds = (telemetry['adds'] as num?)?.toInt() ?? 348;
    final ctr = imp > 0 ? ((clk / imp) * 100).toStringAsFixed(1) : '0.0';
    final addRate = imp > 0 ? ((adds / imp) * 100).toStringAsFixed(1) : '0.0';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Indicadores Executivos vs Grupo de Controle (10%)',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text(
          'Medição auditada contra linha de base sem personalização (Documento Mestre v3.0 — Seção 7.5).',
          style: TextStyle(color: Color(0xFF475569)),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            _KpiCard(
              title: 'Vendas pelo App (30d)',
              value: brl.format(kpis['appRevenue30d']),
              subtitle: '${kpis['ordersCount30d']} pedidos concluídos',
            ),
            _KpiCard(
              title: 'Lift de Recorrência vs Controle',
              value: '${kpis['repurchaseLiftVsControl']}',
              subtitle:
                  'Freq. ${kpis['treatmentGroupFrequency']}x vs ${kpis['controlGroupFrequency']}x/mês',
              highlight: true,
            ),
            _KpiCard(
              title: 'Ticket Médio',
              value: brl.format(kpis['avgTicket']),
              subtitle: '${kpis['activeCustomers']} clientes ativos',
            ),
            _KpiCard(
              title: 'Funil SmartRank v2',
              value: '$addRate% conv.',
              subtitle: '$imp imp · $clk cliques ($ctr%) · $adds sacola',
            ),
            _KpiCard(
              title: 'Catálogo Multi-Categorias',
              value: '${health['totalSkus']} SKUs',
              subtitle:
                  'Saúde: ${health['qualityScorePct']}% • Fotos 100%',
            ),
          ],
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pares de Maior Afinidade (Grafo Basket-DNA)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Co-ocorrência real aprendida nos pedidos para sugerir "Completa sua sacola" sem spam.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
                ),
                const SizedBox(height: 14),
                for (final p in pairs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${p['productA']}  +  ${p['productB']}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${p['affinityPct']}% afinidade',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: Color(0xFF0F4C3A),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOpenRouterAiTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Configuração da Inteligência Artificial (OpenRouter)',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text(
          'Gerencie o modelo, temperatura, chave de API e guardrails do Assistente de Compras sem precisar recompilar o app.',
          style: TextStyle(color: Color(0xFF475569)),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Habilitar Assistente Conversacional OpenRouter'),
                  subtitle: const Text(
                    'Quando desativado, o app mantém apenas recomendações estatísticas v1.',
                  ),
                  value: _aiEnabled,
                  onChanged: (v) => setState(() => _aiEnabled = v),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedModel,
                  decoration: const InputDecoration(
                    labelText: 'Modelo OpenRouter Ativo',
                    border: OutlineInputBorder(),
                  ),
                  items: _availableModels
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedModel = v);
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _baseUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'OpenRouter Base URL',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _apiKeyCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Atualizar Chave OpenRouter (opcional)',
                    hintText: 'sk-or-v1-... (mantém chave do servidor .env se vazio)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      'Temperatura (${_temperature.toStringAsFixed(2)}):',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Expanded(
                      child: Slider(
                        value: _temperature,
                        min: 0.0,
                        max: 1.0,
                        divisions: 20,
                        onChanged: (v) => setState(() => _temperature = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _guardrailsCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Guardrails Obrigatórios (System Prompt)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _savingAi ? null : _saveAiConfig,
                  icon: const Icon(LucideIcons.save, size: 17),
                  label: Text(
                    _savingAi ? 'Salvando...' : 'Aplicar Configuração OpenRouter',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Console de Teste ao Vivo (OpenRouter + Catálogo Real)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _testPromptCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Pergunta de teste do consumidor',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: _testingAi ? null : _testOpenRouterLive,
                      icon: const Icon(LucideIcons.play, size: 16),
                      label: Text(_testingAi ? 'Consultando...' : 'Testar IA'),
                    ),
                  ],
                ),
                if (_aiTestResult != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SelectableText(_aiTestResult!),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Calibragem do Algoritmo Próprio (SmartRank & Basket-DNA v2)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ajuste os pesos dos 4 sinais principais. O app do consumidor sincroniza automaticamente na abertura.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
                ),
                const SizedBox(height: 14),
                _weightSliderRow(
                  'Urgência Temporal / Despensa',
                  _wUrgency,
                  (v) => setState(() => _wUrgency = v),
                ),
                _weightSliderRow(
                  'Afinidade na Sacola (Basket-DNA)',
                  _wAffinity,
                  (v) => setState(() => _wAffinity = v),
                ),
                _weightSliderRow(
                  'Arbitragem de Preço & Equivalência',
                  _wPrice,
                  (v) => setState(() => _wPrice = v),
                ),
                _weightSliderRow(
                  'Momento & Horário da Compra',
                  _wContext,
                  (v) => setState(() => _wContext = v),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _savingWeights ? null : _saveSmartRankWeights,
                  icon: const Icon(LucideIcons.slidersHorizontal, size: 17),
                  label: Text(
                    _savingWeights
                        ? 'Aplicando pesos...'
                        : 'Salvar Pesos SmartRank v2',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _weightSliderRow(
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) {
    return Row(
      children: [
        SizedBox(
          width: 240,
          child: Text(
            '$label (${(value * 100).round()}%)',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(0.05, 0.85),
            min: 0.05,
            max: 0.85,
            divisions: 16,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildOperationsTab(NumberFormat brl) {
    final orders = _overview['orders'] as List<dynamic>;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Operação de Separação e Ruptura de Estoque',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        for (final o in orders)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text(
                '${o['orderNumber']} — ${o['scheduledWindow']}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Status: ${o['status']} • Total: ${brl.format(o['totalAmount'])}',
              ),
              trailing: OutlinedButton.icon(
                onPressed: () async {
                  try {
                    await _dio.post<void>(
                      '/api/v1/admin/orders/${o['id']}/mark-rupture',
                      data: {
                        'originalProductId': 'prod_azeite',
                        'suggestedProductId': 'prod_arroz_b',
                      },
                    );
                    await _fetchOverview();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Ruptura sinalizada! Cliente notificado para aprovação em 10 min.',
                          ),
                        ),
                      );
                    }
                  } catch (_) {}
                },
                icon: const Icon(LucideIcons.triangleAlert, size: 16),
                label: const Text('Sinalizar Ruptura'),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCatalogTab(NumberFormat brl) {
    final campaigns = _overview['campaigns'] as List<dynamic>;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Campanhas Segmentadas & Saúde de Dados',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        for (final c in campaigns)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text(
                c['title'] as String,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Público: ${c['segment']} • Conversões: ${c['conversions']} / ${c['clicks']} cliques',
              ),
              trailing: Text(
                brl.format(c['attributedRevenue']),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F4C3A),
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    this.highlight = false,
  });

  final String title;
  final String value;
  final String subtitle;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 245,
      child: Card(
        color: highlight ? const Color(0xFFECFDF5) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF475569),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: highlight
                      ? const Color(0xFF0F4C3A)
                      : const Color(0xFF0F172A),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
