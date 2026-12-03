import 'dart:math' as math;

/// Result of the v1 statistical replenishment calculation for one SKU & user.
class ReplenishmentCandidate {
  const ReplenishmentCandidate({
    required this.productId,
    required this.purchaseCount,
    required this.medianIntervalDays,
    required this.madDays,
    required this.confidenceScore,
    required this.nextExpectedAt,
    required this.isWindowOpen,
    required this.reasonText,
  });

  final String productId;
  final int purchaseCount;
  final double medianIntervalDays;
  final double madDays;
  final double confidenceScore;
  final DateTime nextExpectedAt;
  final bool isWindowOpen;
  final String reasonText;

  Map<String, Object?> toJson() => {
        'productId': productId,
        'purchaseCount': purchaseCount,
        'medianIntervalDays': medianIntervalDays,
        'madDays': madDays,
        'confidenceScore': confidenceScore,
        'nextExpectedAt': nextExpectedAt.toIso8601String(),
        'isWindowOpen': isWindowOpen,
        'reasonText': reasonText,
      };
}

/// Statistical Replenishment Engine v1 (Documento Mestre v3.0 — Section 7.2).
/// - Requires at least [minPurchases] (default 3) historical events.
/// - Computes median inter-purchase interval + MAD dispersion.
/// - Opens window ONLY close to the expected date, never too early.
class ReplenishmentEngine {
  const ReplenishmentEngine({
    this.minPurchases = 3,
    this.confidenceThreshold = 0.65,
  });

  final int minPurchases;
  final double confidenceThreshold;

  ReplenishmentCandidate? evaluateProduct({
    required String productId,
    required List<DateTime> purchaseDates,
    required DateTime now,
    DateTime? postponedUntil,
    bool isMuted = false,
  }) {
    if (isMuted || purchaseDates.length < minPurchases) {
      return null;
    }

    final sorted = List<DateTime>.from(purchaseDates)..sort();
    final intervals = <double>[];
    for (var i = 1; i < sorted.length; i++) {
      final days = sorted[i].difference(sorted[i - 1]).inHours / 24.0;
      if (days >= 1.0) {
        intervals.add(days);
      }
    }
    if (intervals.length < 2) {
      return null;
    }

    final median = _median(intervals);
    final deviations = intervals.map((d) => (d - median).abs()).toList();
    final mad = _median(deviations);

    // Regularity factor: lower MAD relative to median => higher confidence.
    final cv = median <= 0 ? 1.0 : (mad / median);
    final countBonus = math.min(0.15, (purchaseDates.length - minPurchases) * 0.04);
    final rawConfidence = (1.0 - (cv * 1.15)) + countBonus;
    final confidence = rawConfidence.clamp(0.0, 0.98);

    if (confidence < confidenceThreshold) {
      return null;
    }

    final lastPurchase = sorted.last;
    var nextExpected = lastPurchase.add(
      Duration(hours: (median * 24).round()),
    );
    if (postponedUntil != null && postponedUntil.isAfter(nextExpected)) {
      nextExpected = postponedUntil;
    }

    // Window opens from 2 days (or 20% of median) before nextExpected onwards.
    final leadDays = math.min(4.0, math.max(1.0, median * 0.20));
    final windowOpensAt = nextExpected.subtract(
      Duration(hours: (leadDays * 24).round()),
    );
    final isWindowOpen = !now.isBefore(windowOpensAt);

    final roundedDays = median.round();
    return ReplenishmentCandidate(
      productId: productId,
      purchaseCount: purchaseDates.length,
      medianIntervalDays: double.parse(median.toStringAsFixed(1)),
      madDays: double.parse(mad.toStringAsFixed(1)),
      confidenceScore: double.parse(confidence.toStringAsFixed(2)),
      nextExpectedAt: nextExpected,
      isWindowOpen: isWindowOpen,
      reasonText: 'Você costuma comprar a cada ~$roundedDays dias (${purchaseDates.length} compras registradas).',
    );
  }

  double _median(List<double> values) {
    final copy = List<double>.from(values)..sort();
    final mid = copy.length ~/ 2;
    if (copy.length.isOdd) {
      return copy[mid];
    }
    return (copy[mid - 1] + copy[mid]) / 2.0;
  }
}
