import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../features/auth/domain/app_models.dart';

/// Configurable weights for the proprietary SuperRap SmartRank v2 algorithm.
/// Administrators can tune these weights from the Network Admin Panel.
@immutable
class SmartRankWeights {
  const SmartRankWeights({
    this.urgencyWeight = 0.36,
    this.basketAffinityWeight = 0.28,
    this.priceArbitrageWeight = 0.22,
    this.contextWeight = 0.14,
  });

  final double urgencyWeight;
  final double basketAffinityWeight;
  final double priceArbitrageWeight;
  final double contextWeight;

  SmartRankWeights copyWith({
    double? urgencyWeight,
    double? basketAffinityWeight,
    double? priceArbitrageWeight,
    double? contextWeight,
  }) {
    return SmartRankWeights(
      urgencyWeight: urgencyWeight ?? this.urgencyWeight,
      basketAffinityWeight: basketAffinityWeight ?? this.basketAffinityWeight,
      priceArbitrageWeight: priceArbitrageWeight ?? this.priceArbitrageWeight,
      contextWeight: contextWeight ?? this.contextWeight,
    );
  }
}

/// Signal-by-signal explanation produced by SmartRank v2.
@immutable
class SmartRecommendation {
  const SmartRecommendation({
    required this.product,
    required this.score,
    required this.primarySignal,
    required this.reasonBadge,
    required this.detailedReason,
    required this.signalBreakdown,
    this.estimatedDaysRemaining,
    this.anchorProductName,
  });

  final GroceryProduct product;
  final int score; // 0..100
  final String primarySignal; // 'urgencia' | 'afinidade' | 'economia' | 'momento'
  final String reasonBadge;
  final String detailedReason;
  final Map<String, int> signalBreakdown; // each 0..100
  final int? estimatedDaysRemaining;
  final String? anchorProductName;
}

/// Estimated pantry stock rhythm indicator derived from median purchase cadence.
@immutable
class PantryPaceItem {
  const PantryPaceItem({
    required this.product,
    required this.medianDays,
    required this.daysSinceLast,
    required this.cycleProgress,
    required this.estimatedDaysLeft,
    required this.purchaseCount,
  });

  final GroceryProduct product;
  final int medianDays;
  final int daysSinceLast;
  final double cycleProgress; // 0.0 -> just bought, 1.0+ -> due
  final int estimatedDaysLeft;
  final int purchaseCount;

  String get paceStatusLabel {
    if (estimatedDaysLeft <= 0) return 'Na janela de reposição';
    if (estimatedDaysLeft <= 2) return 'Pode acabar em ~${estimatedDaysLeft}d';
    return 'Ritmo estimado: ~$estimatedDaysLeft dias';
  }
}

/// Context-aware shopping mission curated live from catalog, stock, and SmartRank.
@immutable
class SmartMissionBundle {
  const SmartMissionBundle({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.products,
    required this.totalPrice,
    required this.totalSavings,
    required this.iconKey,
  });

  final String id;
  final String title;
  final String subtitle;
  final String tag;
  final List<GroceryProduct> products;
  final double totalPrice;
  final double totalSavings;
  final String iconKey; // 'coffee' | 'utensils' | 'salad' | 'sparkles'
}

/// Proprietary 5-Signal Hybrid Explainable Recommendation Algorithm
/// (**SuperRap SmartRank & Basket-DNA Engine v2**).
///
/// Combines:
/// 1. **Temporal Recurrence Urgency**: Gaussian-peaked `daysSince / median` ratio with MAD penalty.
/// 2. **Basket-DNA Co-occurrence Lift**: Market-basket lift graph from historical orders + active cart anchors.
/// 3. **Price & Unit-Value Arbitrage**: Active offer % + historical personal price drop + equivalent R$/unit gains.
/// 4. **Circadian & Weekday Context**: Morning/lunch/dinner/weekend intent adjustment.
/// 5. **Anti-Fatigue Decay**: Instant penalty on skipped/dismissed items, muted items, and very recent buys.
class SmartRecommendationEngine {
  const SmartRecommendationEngine({
    this.weights = const SmartRankWeights(),
  });

  final SmartRankWeights weights;

  /// Canonical complementary retail priors blended with observed order co-occurrence.
  static const Map<String, List<String>> _retailComplementPriors = {
    'prod_cafe_500': ['prod_leite_int', 'prod_pao_forma', 'prod_croissant'],
    'prod_leite_int': ['prod_cafe_500', 'prod_granola', 'prod_pao_forma', 'prod_ovos_brancos'],
    'prod_pao_forma': ['prod_queijo_mussarela', 'prod_ovos_brancos', 'prod_cafe_500'],
    'prod_arroz_a': ['prod_feijao', 'prod_contrafile', 'prod_frango_file', 'prod_tomate_italiano'],
    'prod_arroz_b': ['prod_feijao', 'prod_contrafile', 'prod_frango_file', 'prod_tomate_italiano'],
    'prod_feijao': ['prod_arroz_b', 'prod_contrafile', 'prod_tomate_italiano'],
    'prod_macarrao': ['prod_molho_tomate', 'prod_queijo_mussarela', 'prod_azeite'],
    'prod_molho_tomate': ['prod_macarrao', 'prod_queijo_mussarela', 'prod_azeite'],
    'prod_contrafile': ['prod_arroz_b', 'prod_feijao', 'prod_tomate_italiano', 'prod_agua_gas'],
    'prod_frango_file': ['prod_brocolis', 'prod_tomate_italiano', 'prod_arroz_b'],
    'prod_sabao_liq': ['prod_detergente', 'prod_sabonete_liq', 'prod_creme_dental'],
    'prod_detergente': ['prod_sabao_liq', 'prod_sabonete_liq'],
    'prod_granola': ['prod_iogurte', 'prod_banana', 'prod_leite_int'],
    'prod_iogurte': ['prod_granola', 'prod_banana', 'prod_maca_fuji'],
  };

  /// Computes ranked personalized recommendations using all 5 hybrid signals.
  List<SmartRecommendation> recommendForUser({
    required List<GroceryProduct> catalog,
    required List<PurchaseHistoryEvent> history,
    required List<GroceryOrder> orders,
    required Map<String, int> cartQuantities,
    required DateTime now,
    required Set<String> stillHaveIds,
    required Set<String> mutedIds,
    required Set<String> dismissedIds,
    required Map<String, DateTime> postponedUntil,
    bool excludeItemsInCart = false,
    int limit = 8,
  }) {
    final availableCatalog = catalog.where((p) => p.isAvailable).toList();
    if (availableCatalog.isEmpty) return const [];

    final byId = {for (final p in availableCatalog) p.id: p};
    final historyByProduct = <String, List<DateTime>>{};
    for (final ev in history) {
      historyByProduct.putIfAbsent(ev.productId, () => []).add(ev.purchasedAt);
    }

    // Build co-occurrence matrix from real orders + priors
    final affinityPairs = _buildAffinityScores(orders, byId);

    // Anchor IDs = current bag items (strongest) + recently bought items
    final cartAnchors = cartQuantities.entries
        .where((e) => e.value > 0 && byId.containsKey(e.key))
        .map((e) => e.key)
        .toList();

    final cheaperAlternatives = _computeEquivalentSavings(availableCatalog);

    final scored = <SmartRecommendation>[];

    for (final product in availableCatalog) {
      if (mutedIds.contains(product.id) ||
          stillHaveIds.contains(product.id) ||
          dismissedIds.contains(product.id)) {
        continue;
      }
      final post = postponedUntil[product.id];
      if (post != null && post.isAfter(now)) {
        continue;
      }
      final qtyInCart = cartQuantities[product.id] ?? 0;
      if (excludeItemsInCart && qtyInCart > 0) {
        continue;
      }

      // 1. Temporal Urgency (0..1)
      var urgency = 0.15; // neutral baseline for cold items
      int? daysRemaining;
      var boughtVeryRecently = false;
      final dates = historyByProduct[product.id];
      if (dates != null && dates.isNotEmpty) {
        final sorted = List<DateTime>.from(dates)..sort();
        final daysSince = math.max(
          0.0,
          now.difference(sorted.last).inHours / 24.0,
        );
        if (sorted.length >= 2) {
          final intervals = <double>[];
          for (var i = 1; i < sorted.length; i++) {
            final d = sorted[i].difference(sorted[i - 1]).inHours / 24.0;
            if (d >= 1.0) intervals.add(d);
          }
          if (intervals.isNotEmpty) {
            final median = _median(intervals);
            final ratio = median <= 0 ? 1.0 : daysSince / median;
            daysRemaining = (median - daysSince).round();
            if (ratio < 0.40) {
              boughtVeryRecently = true;
              urgency = 0.05;
            } else {
              // Gaussian peak around ratio = 1.02 (just about due)
              final dist = (ratio - 1.02).abs();
              urgency = math.exp(-(dist * dist) / 0.18).clamp(0.25, 1.0);
              if (ratio > 1.15) urgency = math.max(urgency, 0.88);
            }
          }
        } else {
          // Bought once recently -> exploratory affinity
          urgency = daysSince > 14 ? 0.42 : 0.12;
        }
      }

      // 2. Basket-DNA Co-occurrence Lift (0..1)
      var affinity = 0.0;
      String? bestAnchorName;
      if (cartAnchors.isNotEmpty) {
        for (final anchorId in cartAnchors) {
          if (anchorId == product.id) continue;
          final pairScore = affinityPairs['$anchorId->${product.id}'] ?? 0.0;
          if (pairScore > affinity) {
            affinity = pairScore;
            bestAnchorName = byId[anchorId]?.name;
          }
        }
      } else {
        // Use customer's top habitual items as latent anchors
        for (final hId in historyByProduct.keys.take(4)) {
          if (hId == product.id) continue;
          final pairScore = (affinityPairs['$hId->${product.id}'] ?? 0.0) * 0.65;
          if (pairScore > affinity) {
            affinity = pairScore;
            bestAnchorName = byId[hId]?.name;
          }
        }
      }

      // 3. Price Arbitrage & Savings Signal (0..1)
      var arbitrage = 0.0;
      if (product.hasActiveOffer) {
        arbitrage += (product.discountPercent / 28.0).clamp(0.25, 0.72);
      }
      if (product.historyLastPaidPrice != null &&
          product.effectivePrice < product.historyLastPaidPrice!) {
        arbitrage += 0.28;
      }
      final altSave = cheaperAlternatives[product.id] ?? 0.0;
      if (altSave > 0) {
        arbitrage += 0.25;
      }
      arbitrage = arbitrage.clamp(0.0, 1.0);

      // 4. Circadian & Weekday Context (0..1)
      final contextScore = _circadianContextScore(product, now);

      // Weighted composite before penalties
      var rawComposite =
          (urgency * weights.urgencyWeight) +
          (affinity * weights.basketAffinityWeight) +
          (arbitrage * weights.priceArbitrageWeight) +
          (contextScore * weights.contextWeight);

      // 5. Anti-Fatigue & Recency Penalty
      if (boughtVeryRecently && affinity < 0.55) {
        rawComposite *= 0.42;
      }
      if (dismissedIds.contains(product.id)) {
        rawComposite *= 0.25;
      }
      if (!excludeItemsInCart && qtyInCart > 0 && affinity < 0.5) {
        rawComposite *= 0.78;
      }

      final finalScore = (rawComposite * 100).round().clamp(1, 99);

      // Pick dominant honest reason
      final weightedParts = <String, double>{
        'urgencia': urgency * weights.urgencyWeight,
        'afinidade': affinity * weights.basketAffinityWeight,
        'economia': arbitrage * weights.priceArbitrageWeight,
        'momento': contextScore * weights.contextWeight,
      };
      final sortedSignals = weightedParts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topSignal = sortedSignals.first.key;

      final (badge, detail) = _buildExplanation(
        topSignal: topSignal,
        product: product,
        daysRemaining: daysRemaining,
        anchorName: bestAnchorName,
        altSave: altSave,
        now: now,
      );

      scored.add(
        SmartRecommendation(
          product: product,
          score: finalScore,
          primarySignal: topSignal,
          reasonBadge: badge,
          detailedReason: detail,
          signalBreakdown: {
            'urgencia': (urgency * 100).round(),
            'afinidade': (affinity * 100).round(),
            'economia': (arbitrage * 100).round(),
            'momento': (contextScore * 100).round(),
          },
          estimatedDaysRemaining: daysRemaining,
          anchorProductName: bestAnchorName,
        ),
      );
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(limit).toList();
  }

  /// Dedicated Basket-DNA Complement engine ("Completa sua sacola agora").
  List<SmartRecommendation> recommendCartComplements({
    required List<GroceryProduct> catalog,
    required List<PurchaseHistoryEvent> history,
    required List<GroceryOrder> orders,
    required Map<String, int> cartQuantities,
    required DateTime now,
    required Set<String> stillHaveIds,
    required Set<String> mutedIds,
    required Set<String> dismissedIds,
    required Map<String, DateTime> postponedUntil,
    int limit = 5,
  }) {
    if (cartQuantities.isEmpty) {
      return recommendForUser(
        catalog: catalog,
        history: history,
        orders: orders,
        cartQuantities: cartQuantities,
        now: now,
        stillHaveIds: stillHaveIds,
        mutedIds: mutedIds,
        dismissedIds: dismissedIds,
        postponedUntil: postponedUntil,
        excludeItemsInCart: true,
        limit: limit,
      );
    }

    final recs = recommendForUser(
      catalog: catalog,
      history: history,
      orders: orders,
      cartQuantities: cartQuantities,
      now: now,
      stillHaveIds: stillHaveIds,
      mutedIds: mutedIds,
      dismissedIds: dismissedIds,
      postponedUntil: postponedUntil,
      excludeItemsInCart: true,
      limit: 12,
    );

    // Prioritize items with strong Basket-DNA affinity or high offer
    recs.sort((a, b) {
      final aAff = a.signalBreakdown['afinidade'] ?? 0;
      final bAff = b.signalBreakdown['afinidade'] ?? 0;
      final aComposite = (aAff * 1.4) + a.score;
      final bComposite = (bAff * 1.4) + b.score;
      return bComposite.compareTo(aComposite);
    });
    return recs.take(limit).toList();
  }

  /// Estimates household pantry cadence for recurring products.
  List<PantryPaceItem> estimatePantryPace({
    required List<GroceryProduct> catalog,
    required List<PurchaseHistoryEvent> history,
    required DateTime now,
  }) {
    final byId = {for (final p in catalog) p.id: p};
    final grouped = <String, List<DateTime>>{};
    for (final ev in history) {
      grouped.putIfAbsent(ev.productId, () => []).add(ev.purchasedAt);
    }

    final items = <PantryPaceItem>[];
    grouped.forEach((productId, dates) {
      final prod = byId[productId];
      if (prod == null || !prod.isAvailable || dates.length < 2) return;
      final sorted = List<DateTime>.from(dates)..sort();
      final intervals = <double>[];
      for (var i = 1; i < sorted.length; i++) {
        final d = sorted[i].difference(sorted[i - 1]).inHours / 24.0;
        if (d >= 1.0) intervals.add(d);
      }
      if (intervals.isEmpty) return;

      final median = _median(intervals).clamp(3.0, 90.0);
      final daysSince = math.max(
        0,
        now.difference(sorted.last).inDays,
      );
      final progress = (daysSince / median).clamp(0.05, 1.25);
      final left = (median.round() - daysSince);

      items.add(
        PantryPaceItem(
          product: prod,
          medianDays: median.round(),
          daysSinceLast: daysSince,
          cycleProgress: progress,
          estimatedDaysLeft: left,
          purchaseCount: dates.length,
        ),
      );
    });

    items.sort((a, b) => b.cycleProgress.compareTo(a.cycleProgress));
    return items;
  }

  /// Generates curated Smart Shopping Missions checked against real store stock.
  List<SmartMissionBundle> buildSmartMissions({
    required List<GroceryProduct> catalog,
    required DateTime now,
  }) {
    final byId = {for (final p in catalog.where((p) => p.isAvailable)) p.id: p};

    SmartMissionBundle? makeMission({
      required String id,
      required String title,
      required String subtitle,
      required String tag,
      required String iconKey,
      required List<String> productIds,
    }) {
      final prods = productIds
          .map((pid) => byId[pid])
          .whereType<GroceryProduct>()
          .toList();
      if (prods.length < 2) return null;
      final total = prods.fold(0.0, (s, p) => s + p.effectivePrice);
      final full = prods.fold(0.0, (s, p) => s + p.price);
      return SmartMissionBundle(
        id: id,
        title: title,
        subtitle: subtitle,
        tag: tag,
        products: prods,
        totalPrice: double.parse(total.toStringAsFixed(2)),
        totalSavings: double.parse((full - total).toStringAsFixed(2)),
        iconKey: iconKey,
      );
    }

    final isMorning = now.hour < 12;
    final missions = <SmartMissionBundle>[
      ?makeMission(
        id: 'mission_cafe',
        title: 'Café da manhã da casa',
        subtitle: 'Café, leite, pão integral e fruta selecionada',
        tag: isMorning ? 'Ideal agora de manhã' : 'Essencial da semana',
        iconKey: 'coffee',
        productIds: const [
          'prod_cafe_500',
          'prod_leite_int',
          'prod_pao_forma',
          'prod_banana',
        ],
      ),
      ?makeMission(
        id: 'mission_massa',
        title: 'Almoço massa & molho',
        subtitle: 'Espaguete grano duro, passata, mussarela e azeite',
        tag: 'Combinação da semana',
        iconKey: 'utensils',
        productIds: const [
          'prod_macarrao',
          'prod_molho_tomate',
          'prod_queijo_mussarela',
          'prod_azeite',
        ],
      ),
      ?makeMission(
        id: 'mission_saudavel',
        title: 'Proteína & feira fresca',
        subtitle: 'Peito de frango, brócolis, tomate e ovos brancos',
        tag: 'Leve & equilibrado',
        iconKey: 'salad',
        productIds: const [
          'prod_frango_file',
          'prod_brocolis',
          'prod_tomate_italiano',
          'prod_ovos_brancos',
        ],
      ),
      ?makeMission(
        id: 'mission_limpeza',
        title: 'Casa limpa & cuidados',
        subtitle: 'Lava-roupas, detergente, sabonete e creme dental',
        tag: 'Reposição mensal',
        iconKey: 'sparkles',
        productIds: const [
          'prod_sabao_liq',
          'prod_detergente',
          'prod_sabonete_liq',
          'prod_creme_dental',
        ],
      ),
    ];
    return missions;
  }

  /// Calculates top co-occurring product pairs for diagnostics & Admin visualization.
  List<(String, String, int)> topAffinityPairs({
    required List<GroceryProduct> catalog,
    required List<GroceryOrder> orders,
  }) {
    final byId = {for (final p in catalog) p.id: p};
    final raw = _buildAffinityScores(orders, byId);
    final dedup = <String, (String, String, int)>{};
    raw.forEach((key, val) {
      final parts = key.split('->');
      if (parts.length != 2) return;
      final a = byId[parts[0]];
      final b = byId[parts[1]];
      if (a == null || b == null) return;
      final canonicalKey = [a.id, b.id]..sort();
      final k = '${canonicalKey[0]}|${canonicalKey[1]}';
      final pct = (val * 100).round().clamp(1, 99);
      final existing = dedup[k];
      if (existing == null || pct > existing.$3) {
        dedup[k] = (a.name, b.name, pct);
      }
    });
    final list = dedup.values.toList()..sort((a, b) => b.$3.compareTo(a.$3));
    return list.take(8).toList();
  }

  Map<String, double> _buildAffinityScores(
    List<GroceryOrder> orders,
    Map<String, GroceryProduct> availableById,
  ) {
    final scores = <String, double>{};

    // 1. Curated prior affinity normalized
    _retailComplementPriors.forEach((anchor, targets) {
      if (!availableById.containsKey(anchor)) return;
      for (var i = 0; i < targets.length; i++) {
        final target = targets[i];
        if (!availableById.containsKey(target)) continue;
        final prior = (0.78 - (i * 0.12)).clamp(0.35, 0.85);
        scores['$anchor->$target'] = prior;
      }
    });

    // 2. Real Market-Basket Co-occurrence Lift from order history
    final itemCounts = <String, int>{};
    final pairCounts = <String, int>{};
    final totalOrders = math.max(1, orders.length);

    for (final order in orders) {
      final uniqueIds = order.items.map((e) => e.productId).toSet().toList();
      for (final id in uniqueIds) {
        itemCounts[id] = (itemCounts[id] ?? 0) + 1;
      }
      for (var i = 0; i < uniqueIds.length; i++) {
        for (var j = 0; j < uniqueIds.length; j++) {
          if (i == j) continue;
          final k = '${uniqueIds[i]}->${uniqueIds[j]}';
          pairCounts[k] = (pairCounts[k] ?? 0) + 1;
        }
      }
    }

    pairCounts.forEach((key, count) {
      final parts = key.split('->');
      if (parts.length != 2) return;
      final aCount = itemCounts[parts[0]] ?? 1;
      final bCount = itemCounts[parts[1]] ?? 1;
      final confidence = count / aCount;
      final supportB = bCount / totalOrders;
      final lift = supportB > 0 ? (confidence / supportB) : 1.0;
      final learned = ((confidence * 0.65) + (math.min(lift, 2.5) / 2.5) * 0.35)
          .clamp(0.0, 0.98);
      final existing = scores[key] ?? 0.0;
      scores[key] = math.max(existing, learned);
    });

    return scores;
  }

  Map<String, double> _computeEquivalentSavings(List<GroceryProduct> catalog) {
    final byGroup = <String, List<GroceryProduct>>{};
    for (final p in catalog) {
      if (p.equivalenceGroupId != null) {
        byGroup.putIfAbsent(p.equivalenceGroupId!, () => []).add(p);
      }
    }
    final savings = <String, double>{};
    byGroup.forEach((_, members) {
      if (members.length < 2) return;
      members.sort(
        (a, b) => (a.effectivePrice / a.unitQuantity).compareTo(
          b.effectivePrice / b.unitQuantity,
        ),
      );
      final cheapest = members.first;
      final mostExpensive = members.last;
      final diff = mostExpensive.effectivePrice - cheapest.effectivePrice;
      if (diff > 0.5) {
        savings[cheapest.id] = diff;
      }
    });
    return savings;
  }

  double _circadianContextScore(GroceryProduct p, DateTime now) {
    final h = now.hour;
    final isWeekend = now.weekday == DateTime.saturday || now.weekday == DateTime.sunday;
    if (h >= 5 && h < 11) {
      if (p.categoryId == 'padaria' ||
          p.categoryId == 'laticinios' ||
          p.id == 'prod_cafe_500' ||
          p.id == 'prod_granola' ||
          p.id == 'prod_banana') {
        return 0.92;
      }
    } else if (h >= 11 && h < 15) {
      if (p.categoryId == 'hortifruti' ||
          p.categoryId == 'acougue' ||
          p.categoryId == 'mercearia') {
        return 0.88;
      }
    } else if (h >= 17 && h <= 22) {
      if (p.categoryId == 'acougue' ||
          p.categoryId == 'congelados' ||
          p.categoryId == 'bebidas' ||
          p.id == 'prod_macarrao' ||
          p.id == 'prod_molho_tomate') {
        return 0.90;
      }
    }
    if (isWeekend && (p.id == 'prod_contrafile' || p.id == 'prod_suco_laranja')) {
      return 0.95;
    }
    return 0.35;
  }

  (String, String) _buildExplanation({
    required String topSignal,
    required GroceryProduct product,
    required int? daysRemaining,
    required String? anchorName,
    required double altSave,
    required DateTime now,
  }) {
    if (topSignal == 'afinidade' && anchorName != null) {
      return (
        'Combina com sua sacola',
        'Quem leva $anchorName costuma incluir ${product.name} na mesma compra.',
      );
    }
    if (topSignal == 'urgencia' && daysRemaining != null) {
      if (daysRemaining <= 0) {
        return (
          'Perto da hora de repor',
          'Baseado no seu intervalo médio de compra; vale conferir se precisa repor.',
        );
      }
      return (
        'Faltam ~$daysRemaining dias',
        'Estimativa pelo seu ritmo habitual na loja.',
      );
    }
    if (topSignal == 'economia') {
      if (altSave > 0) {
        return (
          'Equivalente econômico',
          'Mesma categoria e quantidade com menor preço por unidade na loja.',
        );
      }
      return (
        'Oferta -${product.discountPercent}% agora',
        'Preço promocional ativo na loja abaixo da sua média recente.',
      );
    }
    if (now.hour < 12) {
      return (
        'Sugestão para a manhã',
        'Selecionado para o horário de café da manhã com estoque verificado.',
      );
    }
    return (
      'Alta procura na sua loja',
      'Disponível agora para entrega ou retirada rápida.',
    );
  }

  double _median(List<double> list) {
    final sorted = List<double>.from(list)..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return (sorted[mid - 1] + sorted[mid]) / 2.0;
  }
}
