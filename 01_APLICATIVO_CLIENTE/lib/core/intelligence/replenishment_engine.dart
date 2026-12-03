import 'dart:math' as math;

import '../../features/auth/domain/app_models.dart';

/// Statistical Replenishment Engine v1 (Documento Mestre v3.0 — Section 7.2).
/// Evaluates products with >= 3 historical purchases, computes median interval
/// and MAD dispersion, and opens replenishment suggestions close to expected time.
class ClientReplenishmentEngine {
  const ClientReplenishmentEngine({
    this.minPurchases = 3,
    this.confidenceThreshold = 0.65,
  });

  final int minPurchases;
  final double confidenceThreshold;

  List<ReplenishmentSuggestion> compute({
    required List<GroceryProduct> catalog,
    required List<PurchaseHistoryEvent> history,
    required DateTime now,
    required Set<String> stillHaveIds,
    required Set<String> mutedIds,
    required Map<String, DateTime> postponedUntil,
  }) {
    final byProduct = <String, List<DateTime>>{};
    for (final ev in history) {
      byProduct.putIfAbsent(ev.productId, () => []).add(ev.purchasedAt);
    }

    final catalogMap = {for (final p in catalog) p.id: p};
    final out = <ReplenishmentSuggestion>[];

    byProduct.forEach((productId, dates) {
      if (mutedIds.contains(productId) || stillHaveIds.contains(productId)) {
        return;
      }
      final product = catalogMap[productId];
      if (product == null || !product.isAvailable) return;
      if (dates.length < minPurchases) return;

      final sorted = List<DateTime>.from(dates)..sort();
      final intervals = <double>[];
      for (var i = 1; i < sorted.length; i++) {
        final days = sorted[i].difference(sorted[i - 1]).inHours / 24.0;
        if (days >= 1.0) intervals.add(days);
      }
      if (intervals.length < 2) return;

      final median = _median(intervals);
      final deviations = intervals.map((d) => (d - median).abs()).toList();
      final mad = _median(deviations);
      final cv = median <= 0 ? 1.0 : (mad / median);
      final bonus = math.min(0.15, (dates.length - minPurchases) * 0.04);
      final confidence = ((1.0 - cv * 1.15) + bonus).clamp(0.0, 0.98);

      if (confidence < confidenceThreshold) return;

      var nextExpected = sorted.last.add(
        Duration(hours: (median * 24).round()),
      );
      final post = postponedUntil[productId];
      if (post != null && post.isAfter(nextExpected)) {
        nextExpected = post;
      }

      final leadDays = math.min(4.0, math.max(1.0, median * 0.22));
      final windowOpenAt = nextExpected.subtract(
        Duration(hours: (leadDays * 24).round()),
      );
      if (now.isBefore(windowOpenAt)) return;

      final rounded = median.round();
      out.add(
        ReplenishmentSuggestion(
          product: product,
          purchaseCount: dates.length,
          medianIntervalDays: double.parse(median.toStringAsFixed(1)),
          confidenceScore: double.parse(confidence.toStringAsFixed(2)),
          nextExpectedAt: nextExpected,
          reasonText:
              'Você costuma comprar este produto a cada aproximadamente $rounded dias.',
        ),
      );
    });

    out.sort((a, b) => b.confidenceScore.compareTo(a.confidenceScore));
    return out;
  }

  double _median(List<double> list) {
    final sorted = List<double>.from(list)..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return (sorted[mid - 1] + sorted[mid]) / 2.0;
  }
}
