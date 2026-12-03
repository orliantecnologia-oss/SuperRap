import 'dart:math' as math;

import '../ai/openrouter_gateway.dart';
import '../intelligence/replenishment_engine.dart';

class SuperRapRepository {
  SuperRapRepository({required AiConfig initialAiConfig}) : aiConfig = initialAiConfig {
    _seedInitialData();
  }

  final AiConfig aiConfig;
  final ReplenishmentEngine replenishmentEngine = const ReplenishmentEngine(
    minPurchases: 3,
    confidenceThreshold: 0.65,
  );

  late final Map<String, Object?> tenant;
  final List<Map<String, Object?>> stores = [];
  final List<Map<String, Object?>> categories = [];
  final List<Map<String, Object?>> products = [];
  final Map<String, Map<String, Object?>> storeInventories = {}; // storeId -> productId -> inv
  final List<Map<String, Object?>> purchaseHistory = [];
  final Map<String, Map<String, Object?>> replenishmentFeedback = {}; // productId -> {status, postponedUntil}
  final List<Map<String, Object?>> shoppingLists = [];
  final List<Map<String, Object?>> scheduledRoutines = [];
  final List<Map<String, Object?>> orders = [];
  final List<Map<String, Object?>> campaigns = [];
  final List<Map<String, Object?>> auditLogs = [];

  Map<String, Object?> userProfile = {
    'id': 'usr_rodrigo_01',
    'fullName': 'Rodrigo Almeida',
    'phone': '(11) 98742-3109',
    'email': 'rodrigo.almeida@exemplo.com.br',
    'preferredStoreId': 'store_centro',
    'isControlGroup': false,
    'dietaryRestrictions': <String>[],
  };

  Map<String, Object?> lgpdConsents = {
    'personalizationEnabled': true,
    'promotionalCommsEnabled': true,
    'locationEnabled': false,
    'pdvHistoryLinkingEnabled': true,
    'replenishmentAlerts': true,
    'orderUpdates': true,
    'scheduledReminders': true,
    'storeNews': false,
    'maxWeeklyNotifications': 2,
    'policyVersion': '3.0',
  };

  Map<String, double> smartRankWeights = {
    'urgencyWeight': 0.36,
    'basketAffinityWeight': 0.28,
    'priceArbitrageWeight': 0.22,
    'contextWeight': 0.14,
  };

  Map<String, int> smartTelemetry = {
    'impressions': 1840,
    'clicks': 612,
    'adds': 348,
  };

  final Map<String, Map<String, Object?>> bannerSpecs = {
    'onboarding': {
      'slot': 'onboarding',
      'label': 'Banner Inicial (Boas-vindas / Primeiro Acesso)',
      'recommendedWidth': 800,
      'recommendedHeight': 640,
      'aspectRatio': '5:4 (1.25:1)',
      'formats': 'JPG, PNG ou WebP até 2 MB',
      'maxSlides': 5,
      'safeAreaHint':
          'Passa automaticamente a cada 5s ao abrir o app. Posicione o assunto à direita para leitura perfeita à esquerda.',
    },
    'home': {
      'slot': 'home',
      'label': 'Banner Principal (Página Inicial)',
      'recommendedWidth': 1200,
      'recommendedHeight': 540,
      'aspectRatio': '20:9 (~2.22:1)',
      'formats': 'JPG, PNG ou WebP até 2 MB',
      'maxSlides': 5,
      'safeAreaHint':
          'Área segura: posicione o produto principal à direita; os 48% esquerdos recebem contraste editorial para selo, título e botão CTA.',
    },
    'offers': {
      'slot': 'offers',
      'label': 'Banner Interno (Seção de Ofertas)',
      'recommendedWidth': 1200,
      'recommendedHeight': 480,
      'aspectRatio': '5:2 (2.50:1)',
      'formats': 'JPG, PNG ou WebP até 2 MB',
      'maxSlides': 5,
      'safeAreaHint':
          'Evite textos embutidos na imagem; o app aplica automaticamente selo promocional, título e CTA à esquerda.',
    },
    'categories': {
      'slot': 'categories',
      'label': 'Vitrine de Categorias / Corredores (Carrossel Auto 5s)',
      'recommendedWidth': 800,
      'recommendedHeight': 420,
      'aspectRatio': '~1.9:1',
      'formats': 'JPG, PNG ou WebP até 2 MB',
      'maxSlides': 12,
      'safeAreaHint':
          'Cada corredor aparece no carrossel automático de 5s da Home. Use fotos limpas e centralizadas sem texto embutido.',
    },
  };

  final Map<String, List<Map<String, Object?>>> promoBanners = {
    'onboarding': [
      {
        'id': 'onb_slide_1',
        'slot': 'onboarding',
        'badge': 'Assistente IA SuperRap',
        'title': 'Sua próxima compra quase pronta.',
        'subtitle':
            'Aprendemos seus hábitos e avisamos na hora certa de repor.',
        'ctaLabel': 'Explorar loja',
        'routeTarget': '/home',
        'imageUrl': 'assets/images/editorial/onboarding_bag.jpg',
        'transitionEffect': 'parallax_slide',
        'accentHex': '#C2410C',
        'active': true,
      },
      {
        'id': 'onb_slide_2',
        'slot': 'onboarding',
        'badge': 'Economia transparente',
        'title': 'Ofertas que importam para sua casa.',
        'subtitle':
            'Somente descontos úteis nos corredores que você já consome.',
        'ctaLabel': 'Ver ofertas',
        'routeTarget': '/offers',
        'imageUrl': 'assets/images/editorial/home_banner_01.jpg',
        'transitionEffect': 'zoom_fade',
        'accentHex': '#C2410C',
        'active': true,
      },
      {
        'id': 'onb_slide_3',
        'slot': 'onboarding',
        'badge': 'Controle total • Zero surpresa',
        'title': 'Nada entra sem confirmação.',
        'subtitle': 'Você revisa toda sugestão antes de fechar seu pedido.',
        'ctaLabel': 'Conhecer recursos',
        'routeTarget': '/home',
        'imageUrl': 'assets/images/editorial/home_banner_04.jpg',
        'transitionEffect': 'soft_curtain',
        'accentHex': '#111827',
        'active': true,
      },
      {
        'id': 'onb_slide_4',
        'slot': 'onboarding',
        'badge': 'Hortifruti & Frescor',
        'title': 'Da colheita direto para sua despensa.',
        'subtitle':
            'Estoque conferido na unidade com entrega ou retirada rápida.',
        'ctaLabel': 'Explorar corredores',
        'routeTarget': '/home',
        'imageUrl': 'assets/images/editorial/home_banner_02.jpg',
        'transitionEffect': 'parallax_slide',
        'accentHex': '#15803D',
        'active': true,
      },
      {
        'id': 'onb_slide_5',
        'slot': 'onboarding',
        'badge': 'Assistente 24h • OpenRouter',
        'title': 'Monte sua lista em segundos.',
        'subtitle':
            'Peça receitas e itens faltantes direto por mensagem no app.',
        'ctaLabel': 'Abrir assistente',
        'routeTarget': '/home',
        'imageUrl': 'assets/images/editorial/home_banner_05.jpg',
        'transitionEffect': 'zoom_fade',
        'accentHex': '#0F766E',
        'active': true,
      },
    ],
    'home': [
      {
        'id': 'home_slide_1',
        'slot': 'home',
        'badge': 'SuperRap IA • Sua cesta pronta',
        'title': 'Seu supermercado entende o que você precisa.',
        'subtitle':
            'Aprendemos seu ritmo de compra e deixamos sua lista quase pronta em 1 toque.',
        'ctaLabel': 'Sua próxima compra',
        'routeTarget': '/next-purchase',
        'imageUrl': 'assets/images/editorial/home_banner_01.jpg',
        'transitionEffect': 'parallax_slide',
        'accentHex': '#C2410C',
        'active': true,
      },
      {
        'id': 'home_slide_2',
        'slot': 'home',
        'badge': 'Controle total • Zero surpresa',
        'title': 'Ofertas que fazem sentido para a sua casa.',
        'subtitle':
            'Sugestões de economia, estoque real na loja e nada cobrado sem seu aval.',
        'ctaLabel': 'Explorar ofertas',
        'routeTarget': '/offers',
        'imageUrl': 'assets/images/editorial/home_banner_02.jpg',
        'transitionEffect': 'zoom_fade',
        'accentHex': '#15803D',
        'active': true,
      },
      {
        'id': 'home_slide_3',
        'slot': 'home',
        'badge': 'Compra em família • ~40 min',
        'title': 'Listas compartilhadas e retirada sem filas.',
        'subtitle':
            'Organize a reposição da semana em grupo e retire ou receba em ~40 minutos.',
        'ctaLabel': 'Abrir minhas listas',
        'routeTarget': '/lists',
        'imageUrl': 'assets/images/editorial/home_banner_03.jpg',
        'transitionEffect': 'soft_curtain',
        'accentHex': '#1D4ED8',
        'active': true,
      },
      {
        'id': 'home_slide_4',
        'slot': 'home',
        'badge': 'SmartRank • Trocas inteligentes',
        'title': 'Economize comparando marcas equivalentes.',
        'subtitle':
            'Nosso algoritmo encontra trocas mais econômicas para sua cesta habitual.',
        'ctaLabel': 'Ver economia',
        'routeTarget': '/smart-savings',
        'imageUrl': 'assets/images/editorial/home_banner_04.jpg',
        'transitionEffect': 'parallax_slide',
        'accentHex': '#C2410C',
        'active': true,
      },
      {
        'id': 'home_slide_5',
        'slot': 'home',
        'badge': 'Assistente IA • OpenRouter 24h',
        'title': 'Monte sua lista por texto em segundos.',
        'subtitle':
            'Peça receitas ao assistente e leve os itens faltantes direto para a sacola.',
        'ctaLabel': 'Conversar com IA',
        'routeTarget': '/assistant',
        'imageUrl': 'assets/images/editorial/home_banner_05.jpg',
        'transitionEffect': 'zoom_fade',
        'accentHex': '#0F766E',
        'active': true,
      },
    ],
    'offers': [
      {
        'id': 'offers_slide_1',
        'slot': 'offers',
        'badge': 'Economia real verificada',
        'title': 'Ofertas que combinam com a sua cesta.',
        'subtitle': 'Somente itens vigentes e com estoque confirmado nesta unidade.',
        'ctaLabel': 'Ver melhores descontos',
        'routeTarget': '/offers',
        'imageUrl': 'assets/images/editorial/offers_banner_01.jpg',
        'transitionEffect': 'parallax_slide',
        'accentHex': '#C2410C',
        'active': true,
      },
      {
        'id': 'offers_slide_2',
        'slot': 'offers',
        'badge': 'Açougue especial',
        'title': 'Cortes bovinos & proteínas em promoção.',
        'subtitle': 'Contrafilé, filé de frango e acompanhamentos frescos.',
        'ctaLabel': 'Ir para açougue',
        'routeTarget': '/search?cat=acougue',
        'imageUrl': 'assets/images/editorial/offers_banner_02.jpg',
        'transitionEffect': 'zoom_fade',
        'accentHex': '#B91C1C',
        'active': true,
      },
      {
        'id': 'offers_slide_3',
        'slot': 'offers',
        'badge': 'Padaria & café',
        'title': 'Fornada artesanal + café com desconto.',
        'subtitle': 'Ideal para montar sua rotina de manhã com Basket-DNA.',
        'ctaLabel': 'Montar rotina',
        'routeTarget': '/search?cat=padaria',
        'imageUrl': 'assets/images/editorial/offers_banner_03.jpg',
        'transitionEffect': 'soft_curtain',
        'accentHex': '#B45309',
        'active': true,
      },
    ],
  };

  void _seedInitialData() {
    tenant = {
      'id': 'tenant_superrap_demo',
      'slug': 'superrap-smart-market',
      'brandName': 'SuperRap Smart Market',
      'tagline': 'Seu supermercado entende o que você precisa.',
      'primaryColor': '#19A957',
      'deepColor': '#126B3A',
      'softColor': '#EAF7EE',
    };

    stores.addAll([
      {
        'id': 'store_centro',
        'name': 'SuperRap Matriz Centro',
        'address': 'Av. Paulista, 1420 — Bela Vista',
        'city': 'São Paulo',
        'distanceKm': 1.2,
        'facadeImage': 'assets/images/editorial/store_centro.jpg',
        'supportsPickup': true,
        'supportsDelivery': true,
        'supportsOnlinePayment': true,
        'supportsPayOnPickup': true,
        'slaPrepMinutes': 40,
        'ruptureRate': 0.018,
      },
      {
        'id': 'store_jardins',
        'name': 'SuperRap Jardins Select',
        'address': 'Rua Haddock Lobo, 890 — Jardins',
        'city': 'São Paulo',
        'distanceKm': 2.6,
        'facadeImage': 'assets/images/editorial/store_jardins.jpg',
        'supportsPickup': true,
        'supportsDelivery': true,
        'supportsOnlinePayment': true,
        'supportsPayOnPickup': false,
        'slaPrepMinutes': 55,
        'ruptureRate': 0.012,
      },
      {
        'id': 'store_vila',
        'name': 'SuperRap Vila Mariana',
        'address': 'Rua Domingos de Morais, 2110 — Vila Mariana',
        'city': 'São Paulo',
        'distanceKm': 3.9,
        'facadeImage': 'assets/images/editorial/store_centro.jpg',
        'supportsPickup': true,
        'supportsDelivery': false,
        'supportsOnlinePayment': true,
        'supportsPayOnPickup': true,
        'slaPrepMinutes': 30,
        'ruptureRate': 0.025,
      },
    ]);

    final catDefs = [
      (
        'hortifruti',
        'Hortifruti',
        'assets/images/categories/cat_hortifruti.jpg',
        'Frutas, folhas e colheita fresca',
      ),
      (
        'acougue',
        'Açougue',
        'assets/images/categories/cat_acougue.jpg',
        'Cortes selecionados e frescor',
      ),
      (
        'padaria',
        'Padaria',
        'assets/images/categories/cat_padaria.jpg',
        'Pães quentes, fermentação natural',
      ),
      (
        'mercearia',
        'Mercearia',
        'assets/images/categories/cat_mercearia.jpg',
        'Despensa completa do dia a dia',
      ),
      (
        'bebidas',
        'Bebidas',
        'assets/images/categories/cat_bebidas.jpg',
        'Cafés, sucos, águas e geladas',
      ),
      (
        'laticinios',
        'Laticínios',
        'assets/images/categories/cat_laticinios.jpg',
        'Leites, iogurtes e queijos frescos',
      ),
      (
        'higiene',
        'Higiene',
        'assets/images/categories/cat_higiene.jpg',
        'Cuidados diários para toda família',
      ),
      (
        'limpeza',
        'Limpeza',
        'assets/images/categories/cat_limpeza.jpg',
        'Casa brilhando e alto rendimento',
      ),
      (
        'congelados',
        'Congelados',
        'assets/images/categories/cat_congelados.jpg',
        'Praticidade rápida no freezer',
      ),
      (
        'pet',
        'Pet Shop',
        'assets/images/categories/cat_pet.jpg',
        'Nutrição e carinho para seu pet',
      ),
      (
        'cuidados',
        'Cuidados pessoais',
        'assets/images/categories/cat_cuidados.jpg',
        'Bem-estar, pele e proteção',
      ),
      (
        'saudavel',
        'Mercearia saudável',
        'assets/images/categories/cat_saudavel.jpg',
        'Opções leves e saudáveis',
      ),
    ];
    for (var i = 0; i < catDefs.length; i++) {
      categories.add({
        'id': catDefs[i].$1,
        'name': catDefs[i].$2,
        'image': catDefs[i].$3,
        'subtitle': catDefs[i].$4,
        'sortOrder': i + 1,
      });
    }

    products.addAll([
      {
        'id': 'prod_cafe_500',
        'ean': '7891000010011',
        'name': 'Café tradicional',
        'brand': 'Serra Dourada',
        'sizeLabel': '500 g',
        'unitMeasure': 'kg',
        'unitQuantity': 0.5,
        'categoryId': 'mercearia',
        'image': 'assets/images/products/cafe_tradicional.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 2,
      },
      {
        'id': 'prod_leite_int',
        'ean': '7891000010028',
        'name': 'Leite integral UHT',
        'brand': 'Fazenda Clara',
        'sizeLabel': '1 L',
        'unitMeasure': 'L',
        'unitQuantity': 1.0,
        'categoryId': 'laticinios',
        'image': 'assets/images/products/leite_integral.jpg',
        'equivalenceGroupId': 'eq_leite_1l',
        'isHabitual': true,
        'salesRank': 1,
      },
      {
        'id': 'prod_leite_zero',
        'ean': '7891000010035',
        'name': 'Leite zero lactose',
        'brand': 'Fazenda Clara',
        'sizeLabel': '1 L',
        'unitMeasure': 'L',
        'unitQuantity': 1.0,
        'categoryId': 'laticinios',
        'image': 'assets/images/products/leite_sem_lactose.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 6,
      },
      {
        'id': 'prod_arroz_a',
        'ean': '7891000010042',
        'name': 'Arroz tipo 1 Marca A',
        'brand': 'Marca A Seleção',
        'sizeLabel': '5 kg',
        'unitMeasure': 'kg',
        'unitQuantity': 5.0,
        'categoryId': 'mercearia',
        'image': 'assets/images/products/arroz_marca_a.jpg',
        'equivalenceGroupId': 'eq_arroz_5kg',
        'isHabitual': true,
        'salesRank': 3,
      },
      {
        'id': 'prod_arroz_b',
        'ean': '7891000010059',
        'name': 'Arroz tipo 1 Marca B',
        'brand': 'Marca B Campo',
        'sizeLabel': '5 kg',
        'unitMeasure': 'kg',
        'unitQuantity': 5.0,
        'categoryId': 'mercearia',
        'image': 'assets/images/products/arroz_marca_b.jpg',
        'equivalenceGroupId': 'eq_arroz_5kg',
        'isHabitual': false,
        'salesRank': 4,
      },
      {
        'id': 'prod_pao_forma',
        'ean': '7891000010066',
        'name': 'Pão de forma integral',
        'brand': 'Forno Vivo',
        'sizeLabel': '450 g',
        'unitMeasure': 'kg',
        'unitQuantity': 0.45,
        'categoryId': 'padaria',
        'image': 'assets/images/products/pao_forma.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 5,
      },
      {
        'id': 'prod_azeite',
        'ean': '7891000010073',
        'name': 'Azeite extra virgem',
        'brand': 'Quinta Verde',
        'sizeLabel': '500 ml',
        'unitMeasure': 'L',
        'unitQuantity': 0.5,
        'categoryId': 'mercearia',
        'image': 'assets/images/products/azeite_oliva.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 7,
      },
      {
        'id': 'prod_sabao_liq',
        'ean': '7891000010080',
        'name': 'Lava-roupas líquido',
        'brand': 'Brisa Limpa',
        'sizeLabel': '3 L',
        'unitMeasure': 'L',
        'unitQuantity': 3.0,
        'categoryId': 'limpeza',
        'image': 'assets/images/products/sabao_liquido.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 8,
      },
      {
        'id': 'prod_banana',
        'ean': '7891000010097',
        'name': 'Banana prata selecionada',
        'brand': 'Horta Direta',
        'sizeLabel': '1 kg',
        'unitMeasure': 'kg',
        'unitQuantity': 1.0,
        'categoryId': 'hortifruti',
        'image': 'assets/images/products/banana_prata.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 9,
      },
      {
        'id': 'prod_suco_laranja',
        'ean': '7891000010103',
        'name': 'Suco de laranja integral',
        'brand': 'Pomar Nobre',
        'sizeLabel': '900 ml',
        'unitMeasure': 'L',
        'unitQuantity': 0.9,
        'categoryId': 'bebidas',
        'image': 'assets/images/products/suco_laranja.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 10,
      },
      {
        'id': 'prod_feijao',
        'ean': '7891000010110',
        'name': 'Feijão carioca tipo 1',
        'brand': 'Terra Boa',
        'sizeLabel': '1 kg',
        'unitMeasure': 'kg',
        'unitQuantity': 1.0,
        'categoryId': 'mercearia',
        'image': 'assets/images/products/feijao_carioca.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 11,
      },
      {
        'id': 'prod_iogurte',
        'ean': '7891000010127',
        'name': 'Iogurte natural integral',
        'brand': 'Fazenda Clara',
        'sizeLabel': '170 g',
        'unitMeasure': 'kg',
        'unitQuantity': 0.17,
        'categoryId': 'laticinios',
        'image': 'assets/images/products/iogurte_natural.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 12,
      },
      {
        'id': 'prod_contrafile',
        'ean': '7891000010134',
        'name': 'Contrafilé bovino resfriado',
        'brand': 'Estância Nobre',
        'sizeLabel': '1 kg',
        'unitMeasure': 'kg',
        'unitQuantity': 1.0,
        'categoryId': 'acougue',
        'image': 'assets/images/products/contrafile_bovino.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 13,
      },
      {
        'id': 'prod_frango_file',
        'ean': '7891000010141',
        'name': 'Filé de peito de frango',
        'brand': 'Sabor do Campo',
        'sizeLabel': '1 kg',
        'unitMeasure': 'kg',
        'unitQuantity': 1.0,
        'categoryId': 'acougue',
        'image': 'assets/images/products/frango_file.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 14,
      },
      {
        'id': 'prod_ovos_brancos',
        'ean': '7891000010158',
        'name': 'Ovos brancos grandes',
        'brand': 'Granja Aurora',
        'sizeLabel': '20 un',
        'unitMeasure': 'un',
        'unitQuantity': 20.0,
        'categoryId': 'hortifruti',
        'image': 'assets/images/products/ovos_brancos.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 15,
      },
      {
        'id': 'prod_queijo_mussarela',
        'ean': '7891000010165',
        'name': 'Queijo mussarela fatiado',
        'brand': 'Fazenda Clara',
        'sizeLabel': '300 g',
        'unitMeasure': 'kg',
        'unitQuantity': 0.3,
        'categoryId': 'laticinios',
        'image': 'assets/images/products/queijo_mussarela.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 16,
      },
      {
        'id': 'prod_tomate_italiano',
        'ean': '7891000010172',
        'name': 'Tomate italiano selecionado',
        'brand': 'Horta Direta',
        'sizeLabel': '1 kg',
        'unitMeasure': 'kg',
        'unitQuantity': 1.0,
        'categoryId': 'hortifruti',
        'image': 'assets/images/products/tomate_italiano.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 17,
      },
      {
        'id': 'prod_brocolis',
        'ean': '7891000010189',
        'name': 'Brócolis ninja fresco',
        'brand': 'Horta Direta',
        'sizeLabel': '300 g',
        'unitMeasure': 'kg',
        'unitQuantity': 0.3,
        'categoryId': 'hortifruti',
        'image': 'assets/images/products/brocolis_ninja.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 18,
      },
      {
        'id': 'prod_maca_fuji',
        'ean': '7891000010196',
        'name': 'Maçã Fuji selecionada',
        'brand': 'Pomar Sul',
        'sizeLabel': '1 kg',
        'unitMeasure': 'kg',
        'unitQuantity': 1.0,
        'categoryId': 'hortifruti',
        'image': 'assets/images/products/maca_fuji.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 19,
      },
      {
        'id': 'prod_agua_gas',
        'ean': '7891000010202',
        'name': 'Água mineral com gás pack',
        'brand': 'Fonte Serena',
        'sizeLabel': '6 x 510 ml',
        'unitMeasure': 'L',
        'unitQuantity': 3.06,
        'categoryId': 'bebidas',
        'image': 'assets/images/products/agua_gas.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 20,
      },
      {
        'id': 'prod_macarrao',
        'ean': '7891000010219',
        'name': 'Macarrão espaguete grano duro',
        'brand': 'Bella Massa',
        'sizeLabel': '500 g',
        'unitMeasure': 'kg',
        'unitQuantity': 0.5,
        'categoryId': 'mercearia',
        'image': 'assets/images/products/macarrao_espaguete.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 21,
      },
      {
        'id': 'prod_molho_tomate',
        'ean': '7891000010226',
        'name': 'Passata de tomate italiana',
        'brand': 'Bella Massa',
        'sizeLabel': '340 g',
        'unitMeasure': 'kg',
        'unitQuantity': 0.34,
        'categoryId': 'mercearia',
        'image': 'assets/images/products/molho_tomate.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 22,
      },
      {
        'id': 'prod_croissant',
        'ean': '7891000010233',
        'name': 'Croissant de manteiga artesanal',
        'brand': 'Forno Vivo',
        'sizeLabel': '4 un · 240 g',
        'unitMeasure': 'kg',
        'unitQuantity': 0.24,
        'categoryId': 'padaria',
        'image': 'assets/images/products/croissant_manteiga.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 23,
      },
      {
        'id': 'prod_granola',
        'ean': '7891000010240',
        'name': 'Cereal matinal integral aveia & mel',
        'brand': 'Campo & Fibra',
        'sizeLabel': '350 g',
        'unitMeasure': 'kg',
        'unitQuantity': 0.35,
        'categoryId': 'saudavel',
        'image': 'assets/images/products/granola_artesanal.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 24,
      },
      {
        'id': 'prod_lasanha_cong',
        'ean': '7891000010257',
        'name': 'Lasanha à bolonhesa pronta',
        'brand': 'Mesa Prática',
        'sizeLabel': '600 g',
        'unitMeasure': 'kg',
        'unitQuantity': 0.6,
        'categoryId': 'congelados',
        'image': 'assets/images/products/lasanha_congelada.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 25,
      },
      {
        'id': 'prod_detergente',
        'ean': '7891000010264',
        'name': 'Detergente líquido neutro',
        'brand': 'Brisa Limpa',
        'sizeLabel': '500 ml',
        'unitMeasure': 'L',
        'unitQuantity': 0.5,
        'categoryId': 'limpeza',
        'image': 'assets/images/products/detergente_neutro.jpg',
        'equivalenceGroupId': null,
        'isHabitual': true,
        'salesRank': 26,
      },
      {
        'id': 'prod_creme_dental',
        'ean': '7891000010271',
        'name': 'Creme dental proteção completa',
        'brand': 'Sorriso Vivo',
        'sizeLabel': '90 g',
        'unitMeasure': 'kg',
        'unitQuantity': 0.09,
        'categoryId': 'higiene',
        'image': 'assets/images/products/creme_dental.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 27,
      },
      {
        'id': 'prod_sabonete_liq',
        'ean': '7891000010288',
        'name': 'Sabonete líquido hidratante',
        'brand': 'Pele Suave',
        'sizeLabel': '250 ml',
        'unitMeasure': 'L',
        'unitQuantity': 0.25,
        'categoryId': 'cuidados',
        'image': 'assets/images/products/sabonete_liquido.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 28,
      },
      {
        'id': 'prod_racao_caes',
        'ean': '7891000010295',
        'name': 'Ração premium cães adultos carne',
        'brand': 'Amigo Fiel',
        'sizeLabel': '3 kg',
        'unitMeasure': 'kg',
        'unitQuantity': 3.0,
        'categoryId': 'pet',
        'image': 'assets/images/products/racao_caes.jpg',
        'equivalenceGroupId': null,
        'isHabitual': false,
        'salesRank': 29,
      },
    ]);

    // Seed per-store prices, promo & stock
    final basePrices = <String, (double price, double? promo, int stock, String? reason)>{
      'prod_cafe_500': (18.90, 15.90, 42, 'Sua marca habitual está em oferta.'),
      'prod_leite_int': (5.79, 4.99, 120, 'Você costuma comprar este produto toda semana.'),
      'prod_leite_zero': (6.89, null, 34, null),
      'prod_arroz_a': (29.90, null, 28, null),
      'prod_arroz_b': (26.90, 25.90, 56, 'Mesma categoria e mesma quantidade com economia.'),
      'prod_pao_forma': (9.49, 7.99, 19, 'Item frequente da sua cesta em oferta.'),
      'prod_azeite': (38.90, 32.90, 14, 'Disponível na sua loja com desconto.'),
      'prod_sabao_liq': (34.90, 28.90, 22, 'Você costuma repor este item a cada ~30 dias.'),
      'prod_banana': (7.90, null, 65, null),
      'prod_suco_laranja': (11.90, 9.90, 31, 'Oferta válida para a sua loja.'),
      'prod_feijao': (8.49, null, 48, null),
      'prod_iogurte': (3.99, null, 52, null),
      'prod_contrafile': (49.90, 42.90, 18, 'Corte favorito para fim de semana em oferta.'),
      'prod_frango_file': (22.90, 18.90, 38, 'Proteína da semana com estoque fresco.'),
      'prod_ovos_brancos': (17.90, 14.90, 44, 'Item frequente com queda de preço nesta loja.'),
      'prod_queijo_mussarela': (19.90, 16.90, 27, 'Combina com sua cesta de massas e padaria.'),
      'prod_tomate_italiano': (9.49, 7.49, 54, 'Colheita da semana em promoção na loja.'),
      'prod_brocolis': (6.99, 5.49, 29, 'Fresco hoje no hortifruti da loja.'),
      'prod_maca_fuji': (12.90, 9.90, 41, 'Fruta da estação com desconto ativo.'),
      'prod_agua_gas': (14.90, 11.90, 60, 'Pack econômico para toda a semana.'),
      'prod_macarrao': (7.49, 5.99, 46, 'Item recorrente com par de passata de tomate.'),
      'prod_molho_tomate': (8.90, 6.90, 39, 'Par direto de macarrão espaguete no Basket-DNA.'),
      'prod_croissant': (14.90, 11.90, 16, 'Fornada da manhã em oferta na loja.'),
      'prod_granola': (16.90, 13.49, 33, 'Combina com leite e iogurte natural.'),
      'prod_lasanha_cong': (18.90, 14.90, 24, 'Opção rápida para noites corridas.'),
      'prod_detergente': (3.49, 2.69, 85, 'Reposição recorrente de limpeza doméstica.'),
      'prod_creme_dental': (6.49, 4.99, 58, 'Essencial de higiene com oferta nesta unidade.'),
      'prod_sabonete_liq': (13.90, 10.90, 30, 'Cuidado diário com desconto exclusivo na loja.'),
      'prod_racao_caes': (54.90, 46.90, 15, 'Pacote econômico 3 kg em promoção.'),
    };

    for (final s in stores) {
      final sid = s['id'] as String;
      final inv = <String, Object?>{};
      final storeDelta = sid == 'store_jardins' ? 1.05 : (sid == 'store_vila' ? 0.97 : 1.0);
      basePrices.forEach((pid, cfg) {
        inv[pid] = {
          'productId': pid,
          'price': double.parse((cfg.$1 * storeDelta).toStringAsFixed(2)),
          'promoPrice': cfg.$2 == null ? null : double.parse((cfg.$2! * storeDelta).toStringAsFixed(2)),
          'stockQty': cfg.$3,
          'isAvailable': cfg.$3 > 0,
          'offerReason': cfg.$4,
        };
      });
      storeInventories[sid] = inv;
    }

    // Purchase history (PDV + App) supporting 7d, 30d, 45d replenishment curves
    final now = DateTime.now();
    void addPurchases(String pid, List<int> daysAgo, double price) {
      for (final d in daysAgo) {
        purchaseHistory.add({
          'productId': pid,
          'channel': d.isEven ? 'pdv' : 'app',
          'unitPrice': price,
          'purchasedAt': now.subtract(Duration(days: d)).toIso8601String(),
        });
      }
    }

    addPurchases('prod_leite_int', [28, 21, 14, 7], 5.49); // ~7 dias -> na janela!
    addPurchases('prod_cafe_500', [92, 62, 31], 17.50); // ~30.5 dias -> na janela!
    addPurchases('prod_arroz_a', [136, 91, 45], 29.90); // ~45.5 dias -> na janela!
    addPurchases('prod_sabao_liq', [94, 62, 31], 32.90); // ~31.5 dias -> na janela!
    addPurchases('prod_pao_forma', [22, 15, 8], 8.99); // ~7 dias -> na janela!
    addPurchases('prod_ovos_brancos', [28, 18, 8], 15.50);
    addPurchases('prod_queijo_mussarela', [24, 12], 17.90);
    addPurchases('prod_macarrao', [28, 14], 6.29);
    addPurchases('prod_molho_tomate', [28, 14], 7.29);
    addPurchases('prod_detergente', [38, 18], 2.89);

    shoppingLists.addAll([
      {
        'id': 'list_semana',
        'title': 'Compra da semana',
        'updatedAt': now.subtract(const Duration(hours: 3)).toIso8601String(),
        'shareCode': 'SR-SEM-8492',
        'items': [
          {'productId': 'prod_leite_int', 'quantity': 4, 'checked': false},
          {'productId': 'prod_cafe_500', 'quantity': 1, 'checked': false},
          {'productId': 'prod_pao_forma', 'quantity': 1, 'checked': true},
          {'productId': 'prod_banana', 'quantity': 1, 'checked': false},
        ],
      },
      {
        'id': 'list_casa',
        'title': 'Casa',
        'updatedAt': now.subtract(const Duration(days: 2)).toIso8601String(),
        'shareCode': 'SR-CAS-3102',
        'items': [
          {'productId': 'prod_arroz_b', 'quantity': 1, 'checked': false},
          {'productId': 'prod_feijao', 'quantity': 2, 'checked': false},
          {'productId': 'prod_azeite', 'quantity': 1, 'checked': false},
        ],
      },
    ]);

    scheduledRoutines.add({
      'id': 'sched_01',
      'title': 'Essenciais da Quinzena',
      'frequency': 'biweekly',
      'weekday': 'Sábado',
      'storeId': 'store_centro',
      'nextReminderAt': now.add(const Duration(days: 4)).toIso8601String(),
      'status': 'active',
      'autoChargeAllowed': false,
      'productIds': ['prod_leite_int', 'prod_cafe_500', 'prod_pao_forma', 'prod_banana'],
    });

    orders.addAll([
      {
        'id': 'ord_48290',
        'orderNumber': '#SR-48290',
        'storeId': 'store_centro',
        'channel': 'app',
        'fulfillmentType': 'pickup',
        'scheduledWindow': 'Hoje, 16h00 – 17h00',
        'substitutionPolicy': 'ask_case_by_case',
        'paymentMethod': 'pix',
        'status': 'awaiting_substitution_approval',
        'createdAt': now.subtract(const Duration(minutes: 42)).toIso8601String(),
        'totalAmount': 72.78,
        'items': [
          {'productId': 'prod_cafe_500', 'quantity': 1, 'unitPrice': 15.90, 'pickingStatus': 'picked'},
          {'productId': 'prod_leite_int', 'quantity': 4, 'unitPrice': 4.99, 'pickingStatus': 'picked'},
          {'productId': 'prod_azeite', 'quantity': 1, 'unitPrice': 32.90, 'pickingStatus': 'unavailable'},
        ],
        'substitutionAlert': {
          'originalProductId': 'prod_azeite',
          'suggestedProductId': 'prod_suco_laranja',
          'alternativeIds': ['prod_arroz_b', 'prod_suco_laranja'],
          'expiresAt': now.add(const Duration(minutes: 9)).toIso8601String(),
          'decision': 'pending',
        },
      },
      {
        'id': 'ord_48112',
        'orderNumber': '#SR-48112',
        'storeId': 'store_centro',
        'channel': 'pdv',
        'fulfillmentType': 'pickup',
        'scheduledWindow': 'Compra na loja física (CPF)',
        'substitutionPolicy': 'remove_unavailable',
        'paymentMethod': 'card',
        'status': 'delivered',
        'createdAt': now.subtract(const Duration(days: 7)).toIso8601String(),
        'totalAmount': 94.30,
        'items': [
          {'productId': 'prod_leite_int', 'quantity': 4, 'unitPrice': 5.49, 'pickingStatus': 'picked'},
          {'productId': 'prod_pao_forma', 'quantity': 2, 'unitPrice': 8.99, 'pickingStatus': 'picked'},
          {'productId': 'prod_banana', 'quantity': 2, 'unitPrice': 7.90, 'pickingStatus': 'picked'},
          {'productId': 'prod_ovos_brancos', 'quantity': 1, 'unitPrice': 14.90, 'pickingStatus': 'picked'},
        ],
      },
      {
        'id': 'ord_48044',
        'orderNumber': '#SR-48044',
        'storeId': 'store_centro',
        'channel': 'app',
        'fulfillmentType': 'pickup',
        'scheduledWindow': 'Compra anterior · App',
        'substitutionPolicy': 'ask_case_by_case',
        'paymentMethod': 'pix',
        'status': 'delivered',
        'createdAt': now.subtract(const Duration(days: 14)).toIso8601String(),
        'totalAmount': 85.48,
        'items': [
          {'productId': 'prod_macarrao', 'quantity': 2, 'unitPrice': 5.99, 'pickingStatus': 'picked'},
          {'productId': 'prod_molho_tomate', 'quantity': 2, 'unitPrice': 6.90, 'pickingStatus': 'picked'},
          {'productId': 'prod_queijo_mussarela', 'quantity': 1, 'unitPrice': 16.90, 'pickingStatus': 'picked'},
          {'productId': 'prod_azeite', 'quantity': 1, 'unitPrice': 32.90, 'pickingStatus': 'picked'},
        ],
      },
      {
        'id': 'ord_47980',
        'orderNumber': '#SR-47980',
        'storeId': 'store_centro',
        'channel': 'pdv',
        'fulfillmentType': 'pickup',
        'scheduledWindow': 'Compra na loja física (CPF)',
        'substitutionPolicy': 'remove_unavailable',
        'paymentMethod': 'card',
        'status': 'delivered',
        'createdAt': now.subtract(const Duration(days: 21)).toIso8601String(),
        'totalAmount': 108.23,
        'items': [
          {'productId': 'prod_arroz_b', 'quantity': 1, 'unitPrice': 25.90, 'pickingStatus': 'picked'},
          {'productId': 'prod_feijao', 'quantity': 2, 'unitPrice': 8.49, 'pickingStatus': 'picked'},
          {'productId': 'prod_contrafile', 'quantity': 1, 'unitPrice': 42.90, 'pickingStatus': 'picked'},
          {'productId': 'prod_tomate_italiano', 'quantity': 1, 'unitPrice': 7.49, 'pickingStatus': 'picked'},
          {'productId': 'prod_brocolis', 'quantity': 2, 'unitPrice': 5.49, 'pickingStatus': 'picked'},
        ],
      },
    ]);

    campaigns.addAll([
      {
        'id': 'camp_01',
        'title': 'Café & Manhã Recorrente',
        'segment': 'Compradores frequentes de café e lácteos',
        'storeId': 'store_centro',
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
        'storeId': 'all',
        'status': 'active',
        'impressions': 610,
        'clicks': 145,
        'conversions': 58,
        'attributedRevenue': 4890.00,
      },
    ]);

    auditLogs.add({
      'timestamp': now.toIso8601String(),
      'actor': 'system',
      'action': 'REPLENISHMENT_BATCH_COMPLETED',
      'detail': 'Calculadas janelas com limiar >= 3 compras e confiança >= 0.65.',
    });
  }

  List<Map<String, Object?>> catalogForStore(String storeId) {
    final inv = storeInventories[storeId] ?? storeInventories['store_centro']!;
    return products.map((p) {
      final pid = p['id'] as String;
      final sInv = inv[pid] as Map<String, Object?>? ?? {};
      return {
        ...p,
        'price': sInv['price'] ?? 0.0,
        'promoPrice': sInv['promoPrice'],
        'stockQty': sInv['stockQty'] ?? 0,
        'isAvailable': sInv['isAvailable'] ?? false,
        'offerReason': sInv['offerReason'],
      };
    }).toList();
  }

  List<Map<String, Object?>> computeReplenishments({required bool respectConsent}) {
    if (!respectConsent) {
      return [];
    }
    final now = DateTime.now();
    final grouped = <String, List<DateTime>>{};
    for (final ev in purchaseHistory) {
      final pid = ev['productId'] as String;
      final dt = DateTime.parse(ev['purchasedAt'] as String);
      grouped.putIfAbsent(pid, () => []).add(dt);
    }

    final results = <Map<String, Object?>>[];
    grouped.forEach((pid, dates) {
      final fb = replenishmentFeedback[pid];
      final status = fb?['status'] as String?;
      final postponedIso = fb?['postponedUntil'] as String?;
      final postponed = postponedIso != null ? DateTime.parse(postponedIso) : null;
      final candidate = replenishmentEngine.evaluateProduct(
        productId: pid,
        purchaseDates: dates,
        now: now,
        postponedUntil: postponed,
        isMuted: status == 'muted',
      );
      if (candidate != null && candidate.isWindowOpen && status != 'still_have') {
        results.add(candidate.toJson());
      }
    });
    results.sort((a, b) => (b['confidenceScore'] as double).compareTo(a['confidenceScore'] as double));
    return results;
  }

  /// Proprietary 5-Signal Hybrid SmartRank & Basket-DNA Engine v2 (Server-Side).
  List<Map<String, Object?>> computeSmartRecommendations({
    String storeId = 'store_centro',
    Set<String> cartProductIds = const {},
    bool respectConsent = true,
    int limit = 8,
  }) {
    final catalog = catalogForStore(storeId)
        .where((p) => (p['isAvailable'] as bool? ?? false))
        .toList();
    if (catalog.isEmpty) return const [];

    final byId = {for (final p in catalog) p['id'] as String: p};
    final now = DateTime.now();

    final historyByProduct = <String, List<DateTime>>{};
    for (final ev in purchaseHistory) {
      historyByProduct
          .putIfAbsent(ev['productId'] as String, () => [])
          .add(DateTime.parse(ev['purchasedAt'] as String));
    }

    final affinityMap = _buildOrderAffinityMap(byId);
    final wUrg = smartRankWeights['urgencyWeight'] ?? 0.36;
    final wAff = smartRankWeights['basketAffinityWeight'] ?? 0.28;
    final wPrice = smartRankWeights['priceArbitrageWeight'] ?? 0.22;
    final wCtx = smartRankWeights['contextWeight'] ?? 0.14;
    final totalW = math.max(0.01, wUrg + wAff + wPrice + wCtx);

    final scored = <Map<String, Object?>>[];
    for (final prod in catalog) {
      final pid = prod['id'] as String;
      final fb = replenishmentFeedback[pid];
      final status = fb?['status'] as String?;
      if (status == 'muted' || status == 'still_have') continue;

      var urgencyScore = 0.0;
      int? estDaysLeft;
      final dates = historyByProduct[pid] ?? const [];
      if (respectConsent && dates.length >= 2) {
        final sorted = List<DateTime>.from(dates)..sort();
        final gaps = <double>[];
        for (var i = 1; i < sorted.length; i++) {
          final g = sorted[i].difference(sorted[i - 1]).inHours / 24.0;
          if (g >= 1.0) gaps.add(g);
        }
        if (gaps.isNotEmpty) {
          gaps.sort();
          final median = gaps[gaps.length ~/ 2];
          final since = now.difference(sorted.last).inHours / 24.0;
          final ratio = since / math.max(1.0, median);
          estDaysLeft = (median.round() - since.round());
          urgencyScore = math.exp(-math.pow(ratio - 1.05, 2) / 0.28).clamp(0.0, 1.0);
        }
      }

      var affinityScore = 0.0;
      String? anchorName;
      final anchors = cartProductIds.isNotEmpty
          ? cartProductIds
          : {'prod_cafe_500', 'prod_leite_int'};
      for (final aid in anchors) {
        if (aid == pid) continue;
        final pairVal = affinityMap['$aid->$pid'] ?? 0.0;
        if (pairVal > affinityScore) {
          affinityScore = pairVal;
          anchorName = byId[aid]?['name'] as String?;
        }
      }

      final price = (prod['price'] as num).toDouble();
      final promo = (prod['promoPrice'] as num?)?.toDouble();
      final discountRatio = (promo != null && promo < price)
          ? ((price - promo) / price)
          : 0.0;
      final priceScore = (discountRatio * 2.4).clamp(0.0, 1.0);

      final ctxScore = (now.hour < 12 &&
              ['padaria', 'laticinios'].contains(prod['categoryId']))
          ? 0.90
          : (now.hour >= 17 &&
                    ['acougue', 'congelados', 'bebidas'].contains(
                      prod['categoryId'],
                    ))
                ? 0.88
                : 0.42;

      var raw = ((urgencyScore * wUrg) +
              (affinityScore * wAff) +
              (priceScore * wPrice) +
              (ctxScore * wCtx)) /
          totalW;

      if (cartProductIds.contains(pid)) {
        raw *= 0.25;
      }

      final score = (raw * 100).round().clamp(1, 99);
      String primary = 'momento';
      if (affinityScore >= urgencyScore &&
          affinityScore >= priceScore &&
          affinityScore > 0.4) {
        primary = 'afinidade';
      } else if (urgencyScore >= priceScore && urgencyScore > 0.35) {
        primary = 'urgencia';
      } else if (priceScore > 0.25) {
        primary = 'economia';
      }

      final reasonBadge = primary == 'afinidade' && anchorName != null
          ? 'Combina com $anchorName'
          : primary == 'urgencia'
          ? 'Perto da hora de repor'
          : primary == 'economia'
          ? 'Oferta vantajosa na loja'
          : 'Alta procura agora';

      scored.add({
        'productId': pid,
        'name': prod['name'],
        'score': score,
        'primarySignal': primary,
        'reasonBadge': reasonBadge,
        'estimatedDaysRemaining': estDaysLeft,
        'signalBreakdown': {
          'urgencia': (urgencyScore * 100).round(),
          'afinidade': (affinityScore * 100).round(),
          'economia': (priceScore * 100).round(),
          'momento': (ctxScore * 100).round(),
        },
      });
    }

    scored.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));
    return scored.take(limit).toList();
  }

  List<Map<String, Object?>> computeTopAffinityPairs() {
    final catalog = catalogForStore('store_centro');
    final byId = {for (final p in catalog) p['id'] as String: p};
    final map = _buildOrderAffinityMap(byId);
    final seen = <String, Map<String, Object?>>{};
    map.forEach((key, val) {
      final parts = key.split('->');
      if (parts.length != 2) return;
      final a = byId[parts[0]];
      final b = byId[parts[1]];
      if (a == null || b == null) return;
      final canonical = [parts[0], parts[1]]..sort();
      final k = '${canonical[0]}|${canonical[1]}';
      final pct = (val * 100).round().clamp(1, 99);
      if (seen[k] == null || pct > (seen[k]!['affinityPct'] as int)) {
        seen[k] = {
          'productA': a['name'],
          'productB': b['name'],
          'affinityPct': pct,
        };
      }
    });
    final list = seen.values.toList()
      ..sort((a, b) => (b['affinityPct'] as int).compareTo(a['affinityPct'] as int));
    return list.take(8).toList();
  }

  Map<String, double> _buildOrderAffinityMap(Map<String, Map<String, Object?>> byId) {
    const priors = {
      'prod_cafe_500': ['prod_leite_int', 'prod_pao_forma', 'prod_croissant'],
      'prod_leite_int': ['prod_cafe_500', 'prod_granola', 'prod_pao_forma', 'prod_ovos_brancos'],
      'prod_macarrao': ['prod_molho_tomate', 'prod_queijo_mussarela', 'prod_azeite'],
      'prod_molho_tomate': ['prod_macarrao', 'prod_queijo_mussarela', 'prod_azeite'],
      'prod_arroz_b': ['prod_feijao', 'prod_contrafile', 'prod_tomate_italiano'],
      'prod_frango_file': ['prod_brocolis', 'prod_tomate_italiano', 'prod_ovos_brancos'],
      'prod_sabao_liq': ['prod_detergente', 'prod_sabonete_liq', 'prod_creme_dental'],
    };

    final scores = <String, double>{};
    priors.forEach((anchor, targets) {
      if (!byId.containsKey(anchor)) return;
      for (var i = 0; i < targets.length; i++) {
        if (!byId.containsKey(targets[i])) continue;
        scores['$anchor->${targets[i]}'] = (0.80 - i * 0.10).clamp(0.4, 0.85);
      }
    });

    final itemCounts = <String, int>{};
    final pairCounts = <String, int>{};
    final total = math.max(1, orders.length);
    for (final ord in orders) {
      final items = (ord['items'] as List<Object?>? ?? const [])
          .whereType<Map<String, Object?>>()
          .map((e) => e['productId'] as String)
          .toSet()
          .toList();
      for (final id in items) {
        itemCounts[id] = (itemCounts[id] ?? 0) + 1;
      }
      for (var i = 0; i < items.length; i++) {
        for (var j = 0; j < items.length; j++) {
          if (i == j) continue;
          final k = '${items[i]}->${items[j]}';
          pairCounts[k] = (pairCounts[k] ?? 0) + 1;
        }
      }
    }
    pairCounts.forEach((key, count) {
      final parts = key.split('->');
      final aCount = itemCounts[parts[0]] ?? 1;
      final bCount = itemCounts[parts[1]] ?? 1;
      final conf = count / aCount;
      final supB = bCount / total;
      final lift = supB > 0 ? conf / supB : 1.0;
      final learned = ((conf * 0.65) + (math.min(lift, 2.5) / 2.5) * 0.35).clamp(0.0, 0.98);
      scores[key] = math.max(scores[key] ?? 0.0, learned);
    });
    return scores;
  }
}
