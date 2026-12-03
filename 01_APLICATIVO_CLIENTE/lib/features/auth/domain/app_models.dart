import 'package:flutter/foundation.dart';

@immutable
class StoreLocation {
  const StoreLocation({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.distanceKm,
    required this.facadeImage,
    required this.supportsPickup,
    required this.supportsDelivery,
    required this.supportsOnlinePayment,
    required this.supportsPayOnPickup,
    required this.slaPrepMinutes,
  });

  final String id;
  final String name;
  final String address;
  final String city;
  final double distanceKm;
  final String facadeImage;
  final bool supportsPickup;
  final bool supportsDelivery;
  final bool supportsOnlinePayment;
  final bool supportsPayOnPickup;
  final int slaPrepMinutes;
}

@immutable
class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.name,
    required this.image,
    this.subtitle,
  });

  final String id;
  final String name;
  final String image;
  final String? subtitle;

  factory ProductCategory.fromJson(Map<String, dynamic> json) {
    return ProductCategory(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      image: (json['image'] as String?) ?? '',
      subtitle: json['subtitle'] as String?,
    );
  }
}

@immutable
class GroceryProduct {
  const GroceryProduct({
    required this.id,
    required this.ean,
    required this.name,
    required this.brand,
    required this.sizeLabel,
    required this.unitMeasure,
    required this.unitQuantity,
    required this.categoryId,
    required this.image,
    required this.price,
    this.promoPrice,
    required this.stockQty,
    this.equivalenceGroupId,
    this.isHabitual = false,
    this.isFrequentOffer = false,
    this.offerReason,
    this.historyLastPaidPrice,
    this.salesRank = 99,
  });

  final String id;
  final String ean;
  final String name;
  final String brand;
  final String sizeLabel;
  final String unitMeasure;
  final double unitQuantity;
  final String categoryId;
  final String image;
  final double price;
  final double? promoPrice;
  final int stockQty;
  final String? equivalenceGroupId;
  final bool isHabitual;
  final bool isFrequentOffer;
  final String? offerReason;
  final double? historyLastPaidPrice;
  final int salesRank;

  double get effectivePrice => promoPrice ?? price;
  bool get hasActiveOffer => promoPrice != null && promoPrice! < price && stockQty > 0;
  bool get isAvailable => stockQty > 0;

  int get discountPercent {
    if (!hasActiveOffer || price <= 0) return 0;
    return (((price - promoPrice!) / price) * 100).round();
  }

  GroceryProduct copyWith({
    double? price,
    double? promoPrice,
    int? stockQty,
  }) {
    return GroceryProduct(
      id: id,
      ean: ean,
      name: name,
      brand: brand,
      sizeLabel: sizeLabel,
      unitMeasure: unitMeasure,
      unitQuantity: unitQuantity,
      categoryId: categoryId,
      image: image,
      price: price ?? this.price,
      promoPrice: promoPrice ?? this.promoPrice,
      stockQty: stockQty ?? this.stockQty,
      equivalenceGroupId: equivalenceGroupId,
      isHabitual: isHabitual,
      isFrequentOffer: isFrequentOffer,
      offerReason: offerReason,
      historyLastPaidPrice: historyLastPaidPrice,
      salesRank: salesRank,
    );
  }
}

@immutable
class PurchaseHistoryEvent {
  const PurchaseHistoryEvent({
    required this.productId,
    required this.purchasedAt,
    required this.channel,
    required this.unitPrice,
  });

  final String productId;
  final DateTime purchasedAt;
  final String channel; // 'app' | 'pdv'
  final double unitPrice;
}

@immutable
class ReplenishmentSuggestion {
  const ReplenishmentSuggestion({
    required this.product,
    required this.purchaseCount,
    required this.medianIntervalDays,
    required this.confidenceScore,
    required this.nextExpectedAt,
    required this.reasonText,
  });

  final GroceryProduct product;
  final int purchaseCount;
  final double medianIntervalDays;
  final double confidenceScore;
  final DateTime nextExpectedAt;
  final String reasonText;

  String get confidenceLabel {
    if (confidenceScore >= 0.85) return 'Alta confiança';
    if (confidenceScore >= 0.70) return 'Boa regularidade';
    return 'Sugestão provável';
  }
}

@immutable
class ShoppingListItemModel {
  const ShoppingListItemModel({
    required this.productId,
    required this.quantity,
    this.checked = false,
  });

  final String productId;
  final int quantity;
  final bool checked;

  ShoppingListItemModel copyWith({int? quantity, bool? checked}) {
    return ShoppingListItemModel(
      productId: productId,
      quantity: quantity ?? this.quantity,
      checked: checked ?? this.checked,
    );
  }
}

@immutable
class ShoppingListModel {
  const ShoppingListModel({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.shareCode,
    required this.items,
  });

  final String id;
  final String title;
  final DateTime updatedAt;
  final String shareCode;
  final List<ShoppingListItemModel> items;

  int get completedCount => items.where((i) => i.checked).length;

  ShoppingListModel copyWith({
    String? title,
    DateTime? updatedAt,
    List<ShoppingListItemModel>? items,
  }) {
    return ShoppingListModel(
      id: id,
      title: title ?? this.title,
      updatedAt: updatedAt ?? this.updatedAt,
      shareCode: shareCode,
      items: items ?? this.items,
    );
  }
}

enum ScheduleFrequency { weekly, biweekly, monthly, custom }

@immutable
class ScheduledRoutine {
  const ScheduledRoutine({
    required this.id,
    required this.title,
    required this.frequency,
    required this.customDays,
    required this.preferredWeekday,
    required this.storeId,
    required this.nextReminderAt,
    required this.productIds,
    this.isPaused = false,
  });

  final String id;
  final String title;
  final ScheduleFrequency frequency;
  final int customDays;
  final String preferredWeekday;
  final String storeId;
  final DateTime nextReminderAt;
  final List<String> productIds;
  final bool isPaused;

  ScheduledRoutine copyWith({
    String? title,
    ScheduleFrequency? frequency,
    int? customDays,
    String? preferredWeekday,
    String? storeId,
    DateTime? nextReminderAt,
    List<String>? productIds,
    bool? isPaused,
  }) {
    return ScheduledRoutine(
      id: id,
      title: title ?? this.title,
      frequency: frequency ?? this.frequency,
      customDays: customDays ?? this.customDays,
      preferredWeekday: preferredWeekday ?? this.preferredWeekday,
      storeId: storeId ?? this.storeId,
      nextReminderAt: nextReminderAt ?? this.nextReminderAt,
      productIds: productIds ?? this.productIds,
      isPaused: isPaused ?? this.isPaused,
    );
  }
}

enum SubstitutionRule {
  authorizeSubstitute,
  chooseCaseByCase,
  removeUnavailable,
}

enum OrderStatus {
  received,
  paymentApproved,
  picking,
  awaitingSubstitutionApproval,
  readyForPickup,
  outForDelivery,
  delivered,
  cancelled,
}

enum FulfillmentType { pickup, delivery }

enum PaymentOption { pix, card, payOnPickup }

@immutable
class OrderLineItem {
  const OrderLineItem({
    required this.productId,
    required this.name,
    required this.sizeLabel,
    required this.image,
    required this.quantity,
    required this.unitPrice,
    this.unavailable = false,
  });

  final String productId;
  final String name;
  final String sizeLabel;
  final String image;
  final int quantity;
  final double unitPrice;
  final bool unavailable;

  OrderLineItem copyWith({
    String? productId,
    String? name,
    String? sizeLabel,
    String? image,
    int? quantity,
    double? unitPrice,
    bool? unavailable,
  }) {
    return OrderLineItem(
      productId: productId ?? this.productId,
      name: name ?? this.name,
      sizeLabel: sizeLabel ?? this.sizeLabel,
      image: image ?? this.image,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      unavailable: unavailable ?? this.unavailable,
    );
  }
}

@immutable
class SubstitutionPrompt {
  const SubstitutionPrompt({
    required this.unavailableProductId,
    required this.suggestedSubstituteId,
    required this.alternativeProductIds,
    required this.expiresAt,
    this.resolved = false,
    this.resolutionLabel,
  });

  final String unavailableProductId;
  final String suggestedSubstituteId;
  final List<String> alternativeProductIds;
  final DateTime expiresAt;
  final bool resolved;
  final String? resolutionLabel;

  SubstitutionPrompt copyWith({
    bool? resolved,
    String? resolutionLabel,
  }) {
    return SubstitutionPrompt(
      unavailableProductId: unavailableProductId,
      suggestedSubstituteId: suggestedSubstituteId,
      alternativeProductIds: alternativeProductIds,
      expiresAt: expiresAt,
      resolved: resolved ?? this.resolved,
      resolutionLabel: resolutionLabel ?? this.resolutionLabel,
    );
  }
}

@immutable
class GroceryOrder {
  const GroceryOrder({
    required this.id,
    required this.orderNumber,
    required this.storeId,
    required this.channel,
    required this.fulfillmentType,
    required this.scheduledWindow,
    required this.substitutionRule,
    required this.paymentOption,
    required this.status,
    required this.createdAt,
    required this.items,
    required this.discountAmount,
    this.substitutionPrompt,
  });

  final String id;
  final String orderNumber;
  final String storeId;
  final String channel; // 'app' | 'pdv'
  final FulfillmentType fulfillmentType;
  final String scheduledWindow;
  final SubstitutionRule substitutionRule;
  final PaymentOption paymentOption;
  final OrderStatus status;
  final DateTime createdAt;
  final List<OrderLineItem> items;
  final double discountAmount;
  final SubstitutionPrompt? substitutionPrompt;

  double get subtotal => items
      .where((i) => !i.unavailable)
      .fold(0.0, (sum, i) => sum + (i.unitPrice * i.quantity));

  double get totalAmount =>
      (subtotal - discountAmount).clamp(0.0, double.infinity);

  int get totalUnits => items.fold(0, (s, i) => s + i.quantity);

  GroceryOrder copyWith({
    OrderStatus? status,
    List<OrderLineItem>? items,
    SubstitutionPrompt? substitutionPrompt,
  }) {
    return GroceryOrder(
      id: id,
      orderNumber: orderNumber,
      storeId: storeId,
      channel: channel,
      fulfillmentType: fulfillmentType,
      scheduledWindow: scheduledWindow,
      substitutionRule: substitutionRule,
      paymentOption: paymentOption,
      status: status ?? this.status,
      createdAt: createdAt,
      items: items ?? this.items,
      discountAmount: discountAmount,
      substitutionPrompt: substitutionPrompt ?? this.substitutionPrompt,
    );
  }
}

@immutable
class PrivacyAndNotificationPrefs {
  const PrivacyAndNotificationPrefs({
    this.personalizationEnabled = false,
    this.promotionalCommsEnabled = false,
    this.locationEnabled = false,
    this.pdvHistoryEnabled = true,
    this.replenishmentAlerts = true,
    this.orderUpdates = true,
    this.scheduledReminders = true,
    this.storeNews = false,
    this.maxWeeklyNotifications = 2,
  });

  final bool personalizationEnabled;
  final bool promotionalCommsEnabled;
  final bool locationEnabled;
  final bool pdvHistoryEnabled;
  final bool replenishmentAlerts;
  final bool orderUpdates;
  final bool scheduledReminders;
  final bool storeNews;
  final int maxWeeklyNotifications;

  PrivacyAndNotificationPrefs copyWith({
    bool? personalizationEnabled,
    bool? promotionalCommsEnabled,
    bool? locationEnabled,
    bool? pdvHistoryEnabled,
    bool? replenishmentAlerts,
    bool? orderUpdates,
    bool? scheduledReminders,
    bool? storeNews,
    int? maxWeeklyNotifications,
  }) {
    return PrivacyAndNotificationPrefs(
      personalizationEnabled:
          personalizationEnabled ?? this.personalizationEnabled,
      promotionalCommsEnabled:
          promotionalCommsEnabled ?? this.promotionalCommsEnabled,
      locationEnabled: locationEnabled ?? this.locationEnabled,
      pdvHistoryEnabled: pdvHistoryEnabled ?? this.pdvHistoryEnabled,
      replenishmentAlerts: replenishmentAlerts ?? this.replenishmentAlerts,
      orderUpdates: orderUpdates ?? this.orderUpdates,
      scheduledReminders: scheduledReminders ?? this.scheduledReminders,
      storeNews: storeNews ?? this.storeNews,
      maxWeeklyNotifications:
          maxWeeklyNotifications ?? this.maxWeeklyNotifications,
    );
  }
}

enum BannerTransitionEffect { parallaxSlide, zoomFade, softCurtain }

/// Configurable editorial promo slide synced with Admin Console (`home` or `offers` slot, up to 5 slides).
@immutable
class AppBannerSlide {
  const AppBannerSlide({
    required this.id,
    required this.slot,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.routeTarget,
    required this.imageUrl,
    this.transitionEffect = BannerTransitionEffect.parallaxSlide,
    this.accentHex = '#C2410C',
    this.active = true,
  });

  final String id;
  final String slot; // 'home' | 'offers'
  final String badge;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String routeTarget;
  final String imageUrl; // Asset path, http(s) URL, or Base64 data:image URI
  final BannerTransitionEffect transitionEffect;
  final String accentHex;
  final bool active;

  static BannerTransitionEffect parseTransition(String? raw) {
    switch (raw) {
      case 'zoom_fade':
        return BannerTransitionEffect.zoomFade;
      case 'soft_curtain':
        return BannerTransitionEffect.softCurtain;
      default:
        return BannerTransitionEffect.parallaxSlide;
    }
  }

  factory AppBannerSlide.fromJson(Map<String, dynamic> json) {
    return AppBannerSlide(
      id: (json['id'] as String?) ?? 'slide_${DateTime.now().millisecondsSinceEpoch}',
      slot: (json['slot'] as String?) ?? 'home',
      badge: (json['badge'] as String?) ?? 'Oferta especial',
      title: (json['title'] as String?) ?? '',
      subtitle: (json['subtitle'] as String?) ?? '',
      ctaLabel: (json['ctaLabel'] as String?) ?? 'Conferir',
      routeTarget: (json['routeTarget'] as String?) ?? '/offers',
      imageUrl: (json['imageUrl'] as String?) ??
          'assets/images/editorial/home_banner_01.jpg',
      transitionEffect: parseTransition(json['transitionEffect'] as String?),
      accentHex: (json['accentHex'] as String?) ?? '#C2410C',
      active: json['active'] as bool? ?? true,
    );
  }
}
