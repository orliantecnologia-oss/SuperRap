import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:superrap_smart_market/core/ai/openrouter_ai_service.dart';
import 'package:superrap_smart_market/core/intelligence/replenishment_engine.dart';
import 'package:superrap_smart_market/core/intelligence/smart_recommendation_engine.dart';
import 'package:superrap_smart_market/core/theme/app_tokens.dart';
import '../../domain/app_models.dart';

@immutable
class AppControllerState {
  const AppControllerState({
    required this.isAuthenticated,
    required this.hasCompletedOnboarding,
    required this.isColdStartPreview,
    required this.customerName,
    required this.customerPhone,
    required this.customerEmail,
    this.customerPhotoBase64,
    required this.selectedStoreId,
    required this.stores,
    required this.categories,
    required this.catalog,
    required this.history,
    required this.stillHaveIds,
    required this.mutedIds,
    required this.postponedUntil,
    required this.favoriteIds,
    required this.cartQuantities,
    required this.appliedCouponCode,
    required this.fulfillmentType,
    required this.deliveryAddress,
    required this.lists,
    required this.scheduledRoutines,
    required this.orders,
    required this.prefs,
    required this.tenantTheme,
    required this.themeMode,
    required this.aiConfig,
    required this.aiMessages,
    required this.isAiLoading,
    required this.hasOpenRouterKey,
    this.isCatalogLoading = false,
    this.dismissedRecIds = const {},
    this.smartWeights = const SmartRankWeights(),
    this.recImpressions = 18,
    this.recClicks = 7,
    this.recAdds = 4,
    this.onboardingBanners = _defaultOnboardingBanners,
    this.homeBanners = _defaultHomeBanners,
    this.offersBanners = _defaultOffersBanners,
  });

  static const List<AppBannerSlide> _defaultOnboardingBanners = [
    AppBannerSlide(
      id: 'onb_slide_1',
      slot: 'onboarding',
      badge: 'Assistente IA SuperRap',
      title: 'Sua próxima compra quase pronta.',
      subtitle: 'Aprendemos seus hábitos e avisamos na hora certa de repor.',
      ctaLabel: 'Explorar loja',
      routeTarget: '/home',
      imageUrl: 'assets/images/editorial/onboarding_bag.jpg',
      transitionEffect: BannerTransitionEffect.parallaxSlide,
    ),
    AppBannerSlide(
      id: 'onb_slide_2',
      slot: 'onboarding',
      badge: 'Economia transparente',
      title: 'Ofertas que importam para sua casa.',
      subtitle: 'Somente descontos úteis nos corredores que você já consome.',
      ctaLabel: 'Ver ofertas',
      routeTarget: '/offers',
      imageUrl: 'assets/images/editorial/home_banner_01.jpg',
      transitionEffect: BannerTransitionEffect.zoomFade,
    ),
    AppBannerSlide(
      id: 'onb_slide_3',
      slot: 'onboarding',
      badge: 'Controle total • Zero surpresa',
      title: 'Nada entra sem confirmação.',
      subtitle: 'Você revisa toda sugestão antes de fechar seu pedido.',
      ctaLabel: 'Conhecer recursos',
      routeTarget: '/home',
      imageUrl: 'assets/images/editorial/home_banner_04.jpg',
      transitionEffect: BannerTransitionEffect.softCurtain,
    ),
    AppBannerSlide(
      id: 'onb_slide_4',
      slot: 'onboarding',
      badge: 'Hortifruti & Frescor',
      title: 'Da colheita direto para sua despensa.',
      subtitle: 'Estoque conferido na unidade com entrega ou retirada rápida.',
      ctaLabel: 'Explorar corredores',
      routeTarget: '/home',
      imageUrl: 'assets/images/editorial/home_banner_02.jpg',
      transitionEffect: BannerTransitionEffect.parallaxSlide,
    ),
    AppBannerSlide(
      id: 'onb_slide_5',
      slot: 'onboarding',
      badge: 'Assistente IA • 24h',
      title: 'Monte sua lista em segundos.',
      subtitle: 'Peça receitas e itens faltantes direto por mensagem no app.',
      ctaLabel: 'Abrir assistente',
      routeTarget: '/assistant',
      imageUrl: 'assets/images/editorial/home_banner_05.jpg',
      transitionEffect: BannerTransitionEffect.zoomFade,
    ),
  ];

  static const List<AppBannerSlide> _defaultHomeBanners = [
    AppBannerSlide(
      id: 'home_slide_1',
      slot: 'home',
      badge: 'SuperRap IA • Sua cesta pronta',
      title: 'Seu supermercado entende o que você precisa.',
      subtitle:
          'Aprendemos seu ritmo de compra e deixamos sua lista quase pronta em 1 toque.',
      ctaLabel: 'Sua próxima compra',
      routeTarget: '/next-purchase',
      imageUrl: 'assets/images/editorial/home_banner_01.jpg',
      transitionEffect: BannerTransitionEffect.parallaxSlide,
    ),
    AppBannerSlide(
      id: 'home_slide_2',
      slot: 'home',
      badge: 'Controle total • Zero surpresa',
      title: 'Ofertas que fazem sentido para a sua casa.',
      subtitle:
          'Sugestões de economia, estoque real na loja e nada cobrado sem seu aval.',
      ctaLabel: 'Explorar ofertas',
      routeTarget: '/offers',
      imageUrl: 'assets/images/editorial/home_banner_02.jpg',
      transitionEffect: BannerTransitionEffect.zoomFade,
    ),
    AppBannerSlide(
      id: 'home_slide_3',
      slot: 'home',
      badge: 'Compra em família • ~40 min',
      title: 'Listas compartilhadas e retirada sem filas.',
      subtitle:
          'Organize a reposição da semana em grupo e retire ou receba em ~40 minutos.',
      ctaLabel: 'Abrir minhas listas',
      routeTarget: '/lists',
      imageUrl: 'assets/images/editorial/home_banner_03.jpg',
      transitionEffect: BannerTransitionEffect.softCurtain,
    ),
    AppBannerSlide(
      id: 'home_slide_4',
      slot: 'home',
      badge: 'Economia inteligente • Comparador',
      title: 'Economize comparando marcas equivalentes.',
      subtitle:
          'Encontramos opções equivalentes com melhor preço para a sua cesta.',
      ctaLabel: 'Ver economia',
      routeTarget: '/smart-savings',
      imageUrl: 'assets/images/editorial/home_banner_04.jpg',
      transitionEffect: BannerTransitionEffect.parallaxSlide,
    ),
    AppBannerSlide(
      id: 'home_slide_5',
      slot: 'home',
      badge: 'Assistente IA • 24h',
      title: 'Monte sua lista por texto em segundos.',
      subtitle:
          'Peça receitas ao assistente e leve os itens faltantes direto para a sacola.',
      ctaLabel: 'Conversar com IA',
      routeTarget: '/assistant',
      imageUrl: 'assets/images/editorial/home_banner_05.jpg',
      transitionEffect: BannerTransitionEffect.zoomFade,
    ),
  ];

  static const List<AppBannerSlide> _defaultOffersBanners = [
    AppBannerSlide(
      id: 'offers_slide_1',
      slot: 'offers',
      badge: 'Economia real verificada',
      title: 'Ofertas que combinam com a sua cesta.',
      subtitle: 'Somente itens vigentes e com estoque confirmado nesta unidade.',
      ctaLabel: 'Ver melhores descontos',
      routeTarget: '/offers',
      imageUrl: 'assets/images/editorial/offers_banner_01.jpg',
      transitionEffect: BannerTransitionEffect.parallaxSlide,
    ),
    AppBannerSlide(
      id: 'offers_slide_2',
      slot: 'offers',
      badge: 'Açougue especial',
      title: 'Cortes bovinos & proteínas em promoção.',
      subtitle: 'Contrafilé, filé de frango e acompanhamentos frescos.',
      ctaLabel: 'Ir para açougue',
      routeTarget: '/search?cat=acougue',
      imageUrl: 'assets/images/editorial/offers_banner_02.jpg',
      transitionEffect: BannerTransitionEffect.zoomFade,
    ),
    AppBannerSlide(
      id: 'offers_slide_3',
      slot: 'offers',
      badge: 'Padaria & café',
      title: 'Fornada artesanal + café com desconto.',
      subtitle: 'Ideal para deixar o café da manhã completo em segundos.',
      ctaLabel: 'Explorar padaria',
      routeTarget: '/search?cat=padaria',
      imageUrl: 'assets/images/editorial/offers_banner_03.jpg',
      transitionEffect: BannerTransitionEffect.softCurtain,
    ),
  ];

  final bool isAuthenticated;
  final bool hasCompletedOnboarding;
  final bool isColdStartPreview;
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final String? customerPhotoBase64;
  final String selectedStoreId;
  final List<StoreLocation> stores;
  final List<ProductCategory> categories;
  final List<GroceryProduct> catalog;
  final List<PurchaseHistoryEvent> history;
  final Set<String> stillHaveIds;
  final Set<String> mutedIds;
  final Map<String, DateTime> postponedUntil;
  final Set<String> favoriteIds;
  final Map<String, int> cartQuantities;
  final String? appliedCouponCode;
  final FulfillmentType fulfillmentType;
  final String deliveryAddress;
  final List<ShoppingListModel> lists;
  final List<ScheduledRoutine> scheduledRoutines;
  final List<GroceryOrder> orders;
  final PrivacyAndNotificationPrefs prefs;
  final TenantThemeConfig tenantTheme;
  final ThemeMode themeMode;
  final AiAdminConnectionConfig aiConfig;
  final List<AiAssistantMessage> aiMessages;
  final bool isAiLoading;
  final bool hasOpenRouterKey;
  final bool isCatalogLoading;
  final Set<String> dismissedRecIds;
  final SmartRankWeights smartWeights;
  final int recImpressions;
  final int recClicks;
  final int recAdds;
  final List<AppBannerSlide> onboardingBanners;
  final List<AppBannerSlide> homeBanners;
  final List<AppBannerSlide> offersBanners;

  StoreLocation get activeStore => stores.firstWhere(
        (s) => s.id == selectedStoreId,
        orElse: () => stores.first,
      );

  int get totalCartItems =>
      cartQuantities.values.fold(0, (sum, qty) => sum + qty);

  double get cartSubtotal {
    final byId = {for (final p in catalog) p.id: p};
    var sum = 0.0;
    cartQuantities.forEach((id, qty) {
      final p = byId[id];
      if (p != null) {
        sum += p.effectivePrice * qty;
      }
    });
    return sum;
  }

  double get cartDiscount {
    final baseDiscount = (appliedCouponCode?.toUpperCase() == 'SUPERRAP10')
        ? cartSubtotal * 0.10
        : 0.0;
    return double.parse(baseDiscount.toStringAsFixed(2));
  }

  double get cartTotal =>
      (cartSubtotal - cartDiscount).clamp(0.0, double.infinity);

  List<ReplenishmentSuggestion> get replenishmentSuggestions {
    if (!prefs.personalizationEnabled || isColdStartPreview) {
      return const [];
    }
    const engine = ClientReplenishmentEngine();
    return engine.compute(
      catalog: catalog,
      history: history,
      now: DateTime.now(),
      stillHaveIds: stillHaveIds,
      mutedIds: mutedIds,
      postponedUntil: postponedUntil,
    );
  }

  List<SmartRecommendation> get smartRecommendations {
    if (!prefs.personalizationEnabled || isColdStartPreview) {
      return const [];
    }
    final engine = SmartRecommendationEngine(weights: smartWeights);
    return engine.recommendForUser(
      catalog: catalog,
      history: history,
      orders: orders,
      cartQuantities: cartQuantities,
      now: DateTime.now(),
      stillHaveIds: stillHaveIds,
      mutedIds: mutedIds,
      dismissedIds: dismissedRecIds,
      postponedUntil: postponedUntil,
      excludeItemsInCart: false,
      limit: 8,
    );
  }

  List<SmartRecommendation> get cartCompletionRecommendations {
    if (!prefs.personalizationEnabled || isColdStartPreview) {
      return const [];
    }
    final engine = SmartRecommendationEngine(weights: smartWeights);
    return engine.recommendCartComplements(
      catalog: catalog,
      history: history,
      orders: orders,
      cartQuantities: cartQuantities,
      now: DateTime.now(),
      stillHaveIds: stillHaveIds,
      mutedIds: mutedIds,
      dismissedIds: dismissedRecIds,
      postponedUntil: postponedUntil,
      limit: 5,
    );
  }

  List<PantryPaceItem> get pantryPaceItems {
    if (!prefs.personalizationEnabled || isColdStartPreview) {
      return const [];
    }
    final engine = SmartRecommendationEngine(weights: smartWeights);
    return engine.estimatePantryPace(
      catalog: catalog,
      history: history,
      now: DateTime.now(),
    );
  }

  List<SmartMissionBundle> get smartMissions {
    final engine = SmartRecommendationEngine(weights: smartWeights);
    return engine.buildSmartMissions(
      catalog: catalog,
      now: DateTime.now(),
    );
  }

  List<(String, String, int)> get topAffinityPairs {
    final engine = SmartRecommendationEngine(weights: smartWeights);
    return engine.topAffinityPairs(catalog: catalog, orders: orders);
  }

  AppControllerState copyWith({
    bool? isAuthenticated,
    bool? hasCompletedOnboarding,
    bool? isColdStartPreview,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? customerPhotoBase64,
    bool clearCustomerPhoto = false,
    String? selectedStoreId,
    List<GroceryProduct>? catalog,
    Set<String>? stillHaveIds,
    Set<String>? mutedIds,
    Map<String, DateTime>? postponedUntil,
    Set<String>? favoriteIds,
    Map<String, int>? cartQuantities,
    String? appliedCouponCode,
    bool clearCoupon = false,
    FulfillmentType? fulfillmentType,
    String? deliveryAddress,
    List<ShoppingListModel>? lists,
    List<ScheduledRoutine>? scheduledRoutines,
    List<GroceryOrder>? orders,
    PrivacyAndNotificationPrefs? prefs,
    TenantThemeConfig? tenantTheme,
    ThemeMode? themeMode,
    AiAdminConnectionConfig? aiConfig,
    List<AiAssistantMessage>? aiMessages,
    bool? isAiLoading,
    bool? hasOpenRouterKey,
    bool? isCatalogLoading,
    Set<String>? dismissedRecIds,
    SmartRankWeights? smartWeights,
    int? recImpressions,
    int? recClicks,
    int? recAdds,
    List<ProductCategory>? categories,
    List<AppBannerSlide>? onboardingBanners,
    List<AppBannerSlide>? homeBanners,
    List<AppBannerSlide>? offersBanners,
  }) {
    return AppControllerState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      isColdStartPreview: isColdStartPreview ?? this.isColdStartPreview,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerEmail: customerEmail ?? this.customerEmail,
      customerPhotoBase64: clearCustomerPhoto
          ? null
          : (customerPhotoBase64 ?? this.customerPhotoBase64),
      selectedStoreId: selectedStoreId ?? this.selectedStoreId,
      stores: stores,
      categories: categories ?? this.categories,
      catalog: catalog ?? this.catalog,
      history: history,
      stillHaveIds: stillHaveIds ?? this.stillHaveIds,
      mutedIds: mutedIds ?? this.mutedIds,
      postponedUntil: postponedUntil ?? this.postponedUntil,
      favoriteIds: favoriteIds ?? this.favoriteIds,
      cartQuantities: cartQuantities ?? this.cartQuantities,
      appliedCouponCode:
          clearCoupon ? null : (appliedCouponCode ?? this.appliedCouponCode),
      fulfillmentType: fulfillmentType ?? this.fulfillmentType,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      lists: lists ?? this.lists,
      scheduledRoutines: scheduledRoutines ?? this.scheduledRoutines,
      orders: orders ?? this.orders,
      prefs: prefs ?? this.prefs,
      tenantTheme: tenantTheme ?? this.tenantTheme,
      themeMode: themeMode ?? this.themeMode,
      aiConfig: aiConfig ?? this.aiConfig,
      aiMessages: aiMessages ?? this.aiMessages,
      isAiLoading: isAiLoading ?? this.isAiLoading,
      hasOpenRouterKey: hasOpenRouterKey ?? this.hasOpenRouterKey,
      isCatalogLoading: isCatalogLoading ?? this.isCatalogLoading,
      dismissedRecIds: dismissedRecIds ?? this.dismissedRecIds,
      smartWeights: smartWeights ?? this.smartWeights,
      recImpressions: recImpressions ?? this.recImpressions,
      recClicks: recClicks ?? this.recClicks,
      recAdds: recAdds ?? this.recAdds,
      onboardingBanners: onboardingBanners ?? this.onboardingBanners,
      homeBanners: homeBanners ?? this.homeBanners,
      offersBanners: offersBanners ?? this.offersBanners,
    );
  }
}

class AppStateController extends Notifier<AppControllerState> {
  final OpenRouterAiService _aiService = OpenRouterAiService();

  @override
  AppControllerState build() {
    if (ref.read(enableRemoteBootstrapProvider)) {
      Future.microtask(_restorePersistedPreferences);
    }
    return _buildInitialSeedState();
  }

  Future<void> _restorePersistedPreferences() async {
    final key = await _aiService.readConfiguredKey();
    final syncedConfig = await _aiService.syncAdminConfig(state.aiConfig);
    final syncedWeights = await _aiService.syncSmartRankWeights(
      state.smartWeights,
      syncedConfig.backendApiUrl,
    );
    final syncedBanners = await _aiService.syncPromoBanners(
      syncedConfig.backendApiUrl,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedStore = prefs.getString('selected_store_id');
      final savedPersonalization = prefs.getBool('consent_personalization');
      final savedPromo = prefs.getBool('consent_promo');
      final savedAvatar = prefs.getString('customer_avatar_b64');
      state = state.copyWith(
        hasOpenRouterKey: key != null && key.isNotEmpty,
        aiConfig: syncedConfig,
        smartWeights: syncedWeights,
        categories: syncedBanners != null && syncedBanners.categories.isNotEmpty
            ? syncedBanners.categories
            : null,
        onboardingBanners:
            syncedBanners != null && syncedBanners.onboarding.isNotEmpty
                ? syncedBanners.onboarding
                : null,
        homeBanners: syncedBanners != null && syncedBanners.home.isNotEmpty
            ? syncedBanners.home
            : null,
        offersBanners: syncedBanners != null && syncedBanners.offers.isNotEmpty
            ? syncedBanners.offers
            : null,
        selectedStoreId: savedStore ?? state.selectedStoreId,
        customerPhotoBase64:
            (savedAvatar != null && savedAvatar.isNotEmpty) ? savedAvatar : null,
        prefs: state.prefs.copyWith(
          personalizationEnabled:
              savedPersonalization ?? state.prefs.personalizationEnabled,
          promotionalCommsEnabled:
              savedPromo ?? state.prefs.promotionalCommsEnabled,
        ),
      );
    } catch (_) {
      state = state.copyWith(
        hasOpenRouterKey: key != null && key.isNotEmpty,
        aiConfig: syncedConfig,
        smartWeights: syncedWeights,
        categories: syncedBanners != null && syncedBanners.categories.isNotEmpty
            ? syncedBanners.categories
            : null,
        onboardingBanners:
            syncedBanners != null && syncedBanners.onboarding.isNotEmpty
                ? syncedBanners.onboarding
                : null,
        homeBanners: syncedBanners != null && syncedBanners.home.isNotEmpty
            ? syncedBanners.home
            : null,
        offersBanners: syncedBanners != null && syncedBanners.offers.isNotEmpty
            ? syncedBanners.offers
            : null,
      );
    }
  }

  Future<void> refreshRemoteBanners() async {
    final syncedBanners = await _aiService.syncPromoBanners(
      state.aiConfig.backendApiUrl,
    );
    if (syncedBanners != null) {
      state = state.copyWith(
        categories: syncedBanners.categories.isNotEmpty
            ? syncedBanners.categories
            : null,
        onboardingBanners: syncedBanners.onboarding.isNotEmpty
            ? syncedBanners.onboarding
            : null,
        homeBanners: syncedBanners.home.isNotEmpty ? syncedBanners.home : null,
        offersBanners:
            syncedBanners.offers.isNotEmpty ? syncedBanners.offers : null,
      );
    }
  }

  void completeLogin({String? phoneOrEmail}) {
    state = state.copyWith(
      isAuthenticated: true,
      hasCompletedOnboarding: true,
      customerEmail: (phoneOrEmail != null && phoneOrEmail.contains('@'))
          ? phoneOrEmail
          : state.customerEmail,
    );
  }

  void signOut() {
    state = state.copyWith(isAuthenticated: false);
  }

  Future<void> selectStore(String storeId) async {
    final delta = storeId == 'store_jardins'
        ? 1.05
        : (storeId == 'store_vila' ? 0.97 : 1.0);
    final updatedCatalog = _baseCatalogSeed().map((p) {
      return p.copyWith(
        price: double.parse((p.price * delta).toStringAsFixed(2)),
        promoPrice: p.promoPrice == null
            ? null
            : double.parse((p.promoPrice! * delta).toStringAsFixed(2)),
      );
    }).toList();

    final targetStore = state.stores.firstWhere(
      (s) => s.id == storeId,
      orElse: () => state.stores.first,
    );
    final safeFulfillment = !targetStore.supportsDelivery
        ? FulfillmentType.pickup
        : state.fulfillmentType;

    state = state.copyWith(
      selectedStoreId: storeId,
      catalog: updatedCatalog,
      fulfillmentType: safeFulfillment,
    );
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString('selected_store_id', storeId);
    } catch (_) {}
  }

  Future<void> updatePrivacyPrefs(PrivacyAndNotificationPrefs next) async {
    state = state.copyWith(prefs: next);
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setBool('consent_personalization', next.personalizationEnabled);
      await sp.setBool('consent_promo', next.promotionalCommsEnabled);
    } catch (_) {}
  }

  void revokeAllConsents() {
    updatePrivacyPrefs(
      state.prefs.copyWith(
        personalizationEnabled: false,
        promotionalCommsEnabled: false,
        locationEnabled: false,
        pdvHistoryEnabled: false,
        storeNews: false,
      ),
    );
  }

  void toggleColdStartPreview(bool value) {
    state = state.copyWith(isColdStartPreview: value);
  }

  void setTenantTheme(TenantThemeConfig tenant) {
    state = state.copyWith(tenantTheme: tenant);
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  Future<void> updateCustomerPhotoBase64(String? base64Data) async {
    final normalized = base64Data?.trim();
    final isClear = normalized == null || normalized.isEmpty;
    state = state.copyWith(
      customerPhotoBase64: isClear ? null : normalized,
      clearCustomerPhoto: isClear,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      if (isClear) {
        await prefs.remove('customer_avatar_b64');
      } else {
        await prefs.setString('customer_avatar_b64', normalized);
      }
    } catch (_) {}
  }

  void toggleFavorite(String productId) {
    final next = Set<String>.from(state.favoriteIds);
    if (next.contains(productId)) {
      next.remove(productId);
    } else {
      next.add(productId);
    }
    state = state.copyWith(favoriteIds: next);
  }

  void addToCart(String productId, {int qty = 1}) {
    final next = Map<String, int>.from(state.cartQuantities);
    next[productId] = (next[productId] ?? 0) + qty;
    state = state.copyWith(cartQuantities: next);
  }

  void decrementFromCart(String productId) {
    final next = Map<String, int>.from(state.cartQuantities);
    final current = next[productId] ?? 0;
    if (current <= 1) {
      next.remove(productId);
    } else {
      next[productId] = current - 1;
    }
    state = state.copyWith(cartQuantities: next);
  }

  void removeFromCart(String productId) {
    final next = Map<String, int>.from(state.cartQuantities)..remove(productId);
    state = state.copyWith(cartQuantities: next);
  }

  bool applyCoupon(String code) {
    final trimmed = code.trim().toUpperCase();
    if (trimmed == 'SUPERRAP10' || trimmed == 'PRIMEIRACOMPRA') {
      state = state.copyWith(appliedCouponCode: 'SUPERRAP10');
      return true;
    }
    return false;
  }

  void clearCoupon() {
    state = state.copyWith(clearCoupon: true);
  }

  void setFulfillmentType(FulfillmentType type) {
    state = state.copyWith(fulfillmentType: type);
  }

  void markStillHave(String productId) {
    final next = Set<String>.from(state.stillHaveIds)..add(productId);
    state = state.copyWith(stillHaveIds: next);
  }

  void postponeSuggestion(String productId, {int days = 5}) {
    final next = Map<String, DateTime>.from(state.postponedUntil);
    next[productId] = DateTime.now().add(Duration(days: days));
    state = state.copyWith(postponedUntil: next);
  }

  void muteSuggestion(String productId) {
    final next = Set<String>.from(state.mutedIds)..add(productId);
    state = state.copyWith(mutedIds: next);
  }

  void dismissRecommendation(String productId) {
    final next = Set<String>.from(state.dismissedRecIds)..add(productId);
    state = state.copyWith(
      dismissedRecIds: next,
      recClicks: state.recClicks + 1,
    );
  }

  void trackRecommendationClick() {
    state = state.copyWith(recClicks: state.recClicks + 1);
  }

  void addSuggestedToCart(String productId, {int qty = 1}) {
    final next = Map<String, int>.from(state.cartQuantities);
    next[productId] = (next[productId] ?? 0) + qty;
    state = state.copyWith(
      cartQuantities: next,
      recClicks: state.recClicks + 1,
      recAdds: state.recAdds + 1,
    );
  }

  void addMissionToCart(SmartMissionBundle mission) {
    final next = Map<String, int>.from(state.cartQuantities);
    for (final p in mission.products) {
      next[p.id] = (next[p.id] ?? 0) + 1;
    }
    state = state.copyWith(
      cartQuantities: next,
      recClicks: state.recClicks + 1,
      recAdds: state.recAdds + mission.products.length,
    );
  }

  void updateSmartWeights(SmartRankWeights next) {
    state = state.copyWith(smartWeights: next);
  }

  void swapEquivalentInCart({
    required String fromProductId,
    required String toProductId,
  }) {
    final next = Map<String, int>.from(state.cartQuantities);
    final qty = next.remove(fromProductId) ?? 1;
    next[toProductId] = (next[toProductId] ?? 0) + qty;
    state = state.copyWith(cartQuantities: next);
  }

  String? createShoppingList(String title) {
    final clean = title.trim();
    if (clean.isEmpty) return null;
    final id = 'list_${DateTime.now().millisecondsSinceEpoch}';
    final newList = ShoppingListModel(
      id: id,
      title: clean,
      updatedAt: DateTime.now(),
      shareCode: 'SR-${DateTime.now().millisecond + 1000}',
      items: const [
        ShoppingListItemModel(productId: 'prod_leite_int', quantity: 2),
        ShoppingListItemModel(productId: 'prod_cafe_500', quantity: 1),
      ],
    );
    state = state.copyWith(lists: [newList, ...state.lists]);
    return id;
  }

  void toggleListItem(String listId, String productId) {
    final nextLists = state.lists.map((list) {
      if (list.id != listId) return list;
      final items = list.items.map((item) {
        if (item.productId != productId) return item;
        return item.copyWith(checked: !item.checked);
      }).toList();
      return list.copyWith(items: items, updatedAt: DateTime.now());
    }).toList();
    state = state.copyWith(lists: nextLists);
  }

  int convertListToCart(String listId) {
    final list = state.lists.firstWhere((l) => l.id == listId);
    final next = Map<String, int>.from(state.cartQuantities);
    var addedCount = 0;
    for (final item in list.items.where((i) => !i.checked)) {
      next[item.productId] = (next[item.productId] ?? 0) + item.quantity;
      addedCount += item.quantity;
    }
    state = state.copyWith(cartQuantities: next);
    return addedCount;
  }

  void saveScheduledRoutine({
    required String id,
    required ScheduleFrequency frequency,
    required int customDays,
    required String weekday,
    required bool isPaused,
  }) {
    final daysAhead = switch (frequency) {
      ScheduleFrequency.weekly => 7,
      ScheduleFrequency.biweekly => 14,
      ScheduleFrequency.monthly => 30,
      ScheduleFrequency.custom => customDays.clamp(3, 60),
    };
    final next = state.scheduledRoutines.map((r) {
      if (r.id != id) return r;
      return r.copyWith(
        frequency: frequency,
        customDays: customDays,
        preferredWeekday: weekday,
        storeId: state.selectedStoreId,
        nextReminderAt: DateTime.now().add(Duration(days: daysAhead)),
        isPaused: isPaused,
      );
    }).toList();
    state = state.copyWith(scheduledRoutines: next);
  }

  GroceryOrder confirmOrder({
    required FulfillmentType fulfillmentType,
    required String scheduledWindow,
    required SubstitutionRule substitutionRule,
    required PaymentOption paymentOption,
  }) {
    final catalogMap = {for (final p in state.catalog) p.id: p};
    final orderItems = <OrderLineItem>[];
    state.cartQuantities.forEach((pid, qty) {
      final p = catalogMap[pid];
      if (p != null && qty > 0) {
        orderItems.add(
          OrderLineItem(
            productId: p.id,
            name: p.name,
            sizeLabel: p.sizeLabel,
            image: p.image,
            quantity: qty,
            unitPrice: p.effectivePrice,
          ),
        );
      }
    });

    final order = GroceryOrder(
      id: 'ord_${DateTime.now().millisecondsSinceEpoch}',
      orderNumber: '#SR-${48300 + state.orders.length}',
      storeId: state.selectedStoreId,
      channel: 'app',
      fulfillmentType: fulfillmentType,
      scheduledWindow: scheduledWindow,
      substitutionRule: substitutionRule,
      paymentOption: paymentOption,
      status: OrderStatus.paymentApproved,
      createdAt: DateTime.now(),
      items: orderItems,
      discountAmount: state.cartDiscount,
    );

    state = state.copyWith(
      orders: [order, ...state.orders],
      cartQuantities: const {},
      clearCoupon: true,
    );
    return order;
  }

  void resolveOrderSubstitution({
    required String orderId,
    required String decision, // 'accept_suggested' | 'choose_other' | 'remove'
    String? chosenProductId,
  }) {
    final catalogMap = {for (final p in state.catalog) p.id: p};
    final nextOrders = state.orders.map((order) {
      if (order.id != orderId || order.substitutionPrompt == null) return order;
      final prompt = order.substitutionPrompt!;
      var updatedItems = List<OrderLineItem>.from(order.items);
      var resolution = 'Item removido com ajuste de valor.';

      if (decision == 'accept_suggested' || decision == 'choose_other') {
        final targetId = chosenProductId ?? prompt.suggestedSubstituteId;
        final subProd = catalogMap[targetId];
        if (subProd != null) {
          updatedItems = updatedItems.map((it) {
            if (it.productId != prompt.unavailableProductId) return it;
            return OrderLineItem(
              productId: subProd.id,
              name: '${subProd.name} (substituto aprovado)',
              sizeLabel: subProd.sizeLabel,
              image: subProd.image,
              quantity: it.quantity,
              unitPrice: subProd.effectivePrice,
              unavailable: false,
            );
          }).toList();
          resolution = 'Substituição aprovada para ${subProd.name}.';
        }
      } else {
        updatedItems = updatedItems
            .where((it) => it.productId != prompt.unavailableProductId)
            .toList();
      }

      return order.copyWith(
        status: OrderStatus.picking,
        items: updatedItems,
        substitutionPrompt: prompt.copyWith(
          resolved: true,
          resolutionLabel: resolution,
        ),
      );
    }).toList();

    state = state.copyWith(orders: nextOrders);
  }

  void repeatOrderToCart(GroceryOrder order) {
    final next = Map<String, int>.from(state.cartQuantities);
    for (final it in order.items.where((i) => !i.unavailable)) {
      next[it.productId] = (next[it.productId] ?? 0) + it.quantity;
    }
    state = state.copyWith(cartQuantities: next);
  }

  Future<void> saveOpenRouterKey(String key) async {
    await _aiService.saveKey(key);
    final configured = await _aiService.readConfiguredKey();
    state = state.copyWith(
      hasOpenRouterKey: configured != null && configured.isNotEmpty,
    );
  }

  void updateAiAdminConfig(AiAdminConnectionConfig next) {
    state = state.copyWith(aiConfig: next);
  }

  Future<void> askAiAssistant(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty || state.isAiLoading) return;

    final userMsg = AiAssistantMessage(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      isUser: true,
      text: trimmed,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      aiMessages: [...state.aiMessages, userMsg],
      isAiLoading: true,
    );

    final byId = {for (final p in state.catalog) p.id: p};
    final cartSummary = state.cartQuantities.entries
        .map((e) {
          final p = byId[e.key];
          if (p == null) return null;
          return '${e.value}x ${p.name} (${p.sizeLabel})';
        })
        .whereType<String>()
        .toList();

    final reply = await _aiService.ask(
      prompt: trimmed,
      store: state.activeStore,
      catalog: state.catalog,
      replenishments: state.replenishmentSuggestions,
      adminConfig: state.aiConfig,
      restrictions: const [],
      smartRecommendations: state.smartRecommendations,
      missions: state.smartMissions,
      cartSummary: cartSummary,
    );

    state = state.copyWith(
      aiMessages: [...state.aiMessages, reply],
      isAiLoading: false,
      recImpressions: state.recImpressions + (reply.suggestedProducts.isNotEmpty ? 1 : 0),
    );
  }

  static AppControllerState _buildInitialSeedState() {
    final isTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    final now = isTestBinding ? DateTime(2026, 12, 3, 14, 30) : DateTime.now();
    final catalog = _baseCatalogSeed();
    return AppControllerState(
      isAuthenticated: false,
      hasCompletedOnboarding: false,
      isColdStartPreview: false,
      customerName: 'Rodrigo Almeida',
      customerPhone: '(11) 98742-3109',
      customerEmail: 'rodrigo.almeida@exemplo.com.br',
      selectedStoreId: 'store_centro',
      stores: const [
        StoreLocation(
          id: 'store_centro',
          name: 'SuperRap Matriz Centro',
          address: 'Av. Paulista, 1420 — Bela Vista',
          city: 'São Paulo',
          distanceKm: 1.2,
          facadeImage: 'assets/images/editorial/store_centro.jpg',
          supportsPickup: true,
          supportsDelivery: true,
          supportsOnlinePayment: true,
          supportsPayOnPickup: true,
          slaPrepMinutes: 40,
        ),
        StoreLocation(
          id: 'store_jardins',
          name: 'SuperRap Jardins Select',
          address: 'Rua Haddock Lobo, 890 — Jardins',
          city: 'São Paulo',
          distanceKm: 2.6,
          facadeImage: 'assets/images/editorial/store_jardins.jpg',
          supportsPickup: true,
          supportsDelivery: true,
          supportsOnlinePayment: true,
          supportsPayOnPickup: false,
          slaPrepMinutes: 55,
        ),
        StoreLocation(
          id: 'store_vila',
          name: 'SuperRap Vila Mariana',
          address: 'Rua Domingos de Morais, 2110 — Vila Mariana',
          city: 'São Paulo',
          distanceKm: 3.9,
          facadeImage: 'assets/images/editorial/store_centro.jpg',
          supportsPickup: true,
          supportsDelivery: false,
          supportsOnlinePayment: true,
          supportsPayOnPickup: true,
          slaPrepMinutes: 30,
        ),
      ],
      categories: const [
        ProductCategory(
          id: 'hortifruti',
          name: 'Hortifruti',
          image: 'assets/images/categories/cat_hortifruti.jpg',
        ),
        ProductCategory(
          id: 'acougue',
          name: 'Açougue',
          image: 'assets/images/categories/cat_acougue.jpg',
        ),
        ProductCategory(
          id: 'padaria',
          name: 'Padaria',
          image: 'assets/images/categories/cat_padaria.jpg',
        ),
        ProductCategory(
          id: 'mercearia',
          name: 'Mercearia',
          image: 'assets/images/categories/cat_mercearia.jpg',
        ),
        ProductCategory(
          id: 'bebidas',
          name: 'Bebidas',
          image: 'assets/images/categories/cat_bebidas.jpg',
        ),
        ProductCategory(
          id: 'laticinios',
          name: 'Laticínios',
          image: 'assets/images/categories/cat_laticinios.jpg',
        ),
        ProductCategory(
          id: 'higiene',
          name: 'Higiene',
          image: 'assets/images/categories/cat_higiene.jpg',
        ),
        ProductCategory(
          id: 'limpeza',
          name: 'Limpeza',
          image: 'assets/images/categories/cat_limpeza.jpg',
        ),
        ProductCategory(
          id: 'congelados',
          name: 'Congelados',
          image: 'assets/images/categories/cat_congelados.jpg',
        ),
        ProductCategory(
          id: 'pet',
          name: 'Pet Shop',
          image: 'assets/images/categories/cat_pet.jpg',
        ),
        ProductCategory(
          id: 'cuidados',
          name: 'Cuidados pessoais',
          image: 'assets/images/categories/cat_cuidados.jpg',
        ),
        ProductCategory(
          id: 'saudavel',
          name: 'Mercearia saudável',
          image: 'assets/images/categories/cat_saudavel.jpg',
        ),
      ],
      catalog: catalog,
      history: [
        // Leite integral ~7d cycle (due now)
        PurchaseHistoryEvent(
          productId: 'prod_leite_int',
          purchasedAt: now.subtract(const Duration(days: 28)),
          channel: 'pdv',
          unitPrice: 5.49,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_leite_int',
          purchasedAt: now.subtract(const Duration(days: 21)),
          channel: 'app',
          unitPrice: 5.49,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_leite_int',
          purchasedAt: now.subtract(const Duration(days: 14)),
          channel: 'pdv',
          unitPrice: 5.29,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_leite_int',
          purchasedAt: now.subtract(const Duration(days: 7)),
          channel: 'app',
          unitPrice: 5.29,
        ),
        // Café ~30d cycle (due now)
        PurchaseHistoryEvent(
          productId: 'prod_cafe_500',
          purchasedAt: now.subtract(const Duration(days: 91)),
          channel: 'pdv',
          unitPrice: 17.90,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_cafe_500',
          purchasedAt: now.subtract(const Duration(days: 61)),
          channel: 'pdv',
          unitPrice: 17.50,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_cafe_500',
          purchasedAt: now.subtract(const Duration(days: 30)),
          channel: 'app',
          unitPrice: 16.90,
        ),
        // Arroz 5kg ~45d cycle (due now)
        PurchaseHistoryEvent(
          productId: 'prod_arroz_a',
          purchasedAt: now.subtract(const Duration(days: 136)),
          channel: 'pdv',
          unitPrice: 28.90,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_arroz_a',
          purchasedAt: now.subtract(const Duration(days: 91)),
          channel: 'pdv',
          unitPrice: 29.50,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_arroz_a',
          purchasedAt: now.subtract(const Duration(days: 45)),
          channel: 'app',
          unitPrice: 29.90,
        ),
        // Lava-roupas ~31d cycle (due now)
        PurchaseHistoryEvent(
          productId: 'prod_sabao_liq',
          purchasedAt: now.subtract(const Duration(days: 94)),
          channel: 'pdv',
          unitPrice: 33.90,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_sabao_liq',
          purchasedAt: now.subtract(const Duration(days: 63)),
          channel: 'pdv',
          unitPrice: 32.90,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_sabao_liq',
          purchasedAt: now.subtract(const Duration(days: 31)),
          channel: 'app',
          unitPrice: 31.90,
        ),
        // Ovos brancos ~10d cycle (2d left)
        PurchaseHistoryEvent(
          productId: 'prod_ovos_brancos',
          purchasedAt: now.subtract(const Duration(days: 28)),
          channel: 'pdv',
          unitPrice: 15.90,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_ovos_brancos',
          purchasedAt: now.subtract(const Duration(days: 18)),
          channel: 'app',
          unitPrice: 15.50,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_ovos_brancos',
          purchasedAt: now.subtract(const Duration(days: 8)),
          channel: 'pdv',
          unitPrice: 14.90,
        ),
        // Queijo mussarela ~12d cycle
        PurchaseHistoryEvent(
          productId: 'prod_queijo_mussarela',
          purchasedAt: now.subtract(const Duration(days: 24)),
          channel: 'app',
          unitPrice: 18.90,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_queijo_mussarela',
          purchasedAt: now.subtract(const Duration(days: 12)),
          channel: 'app',
          unitPrice: 17.90,
        ),
        // Macarrão & passata ~14d cycle
        PurchaseHistoryEvent(
          productId: 'prod_macarrao',
          purchasedAt: now.subtract(const Duration(days: 28)),
          channel: 'pdv',
          unitPrice: 6.49,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_macarrao',
          purchasedAt: now.subtract(const Duration(days: 14)),
          channel: 'app',
          unitPrice: 6.29,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_molho_tomate',
          purchasedAt: now.subtract(const Duration(days: 28)),
          channel: 'pdv',
          unitPrice: 7.50,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_molho_tomate',
          purchasedAt: now.subtract(const Duration(days: 14)),
          channel: 'app',
          unitPrice: 7.29,
        ),
        // Detergente ~20d cycle
        PurchaseHistoryEvent(
          productId: 'prod_detergente',
          purchasedAt: now.subtract(const Duration(days: 38)),
          channel: 'pdv',
          unitPrice: 2.99,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_detergente',
          purchasedAt: now.subtract(const Duration(days: 18)),
          channel: 'pdv',
          unitPrice: 2.89,
        ),
      ],
      stillHaveIds: const {},
      mutedIds: const {},
      postponedUntil: const {},
      favoriteIds: const {
        'prod_cafe_500',
        'prod_leite_int',
        'prod_azeite',
        'prod_macarrao',
        'prod_frango_file',
      },
      cartQuantities: const {'prod_cafe_500': 1, 'prod_leite_int': 2},
      appliedCouponCode: null,
      fulfillmentType: FulfillmentType.pickup,
      deliveryAddress: 'Rua Augusta, 2480 — Ap 64, Cerqueira César',
      lists: [
        ShoppingListModel(
          id: 'list_semana',
          title: 'Compra da semana',
          updatedAt: now.subtract(const Duration(hours: 3)),
          shareCode: 'SR-SEM-8492',
          items: const [
            ShoppingListItemModel(productId: 'prod_leite_int', quantity: 4),
            ShoppingListItemModel(productId: 'prod_cafe_500', quantity: 1),
            ShoppingListItemModel(
              productId: 'prod_pao_forma',
              quantity: 1,
              checked: true,
            ),
            ShoppingListItemModel(productId: 'prod_banana', quantity: 1),
          ],
        ),
        ShoppingListModel(
          id: 'list_casa',
          title: 'Casa',
          updatedAt: now.subtract(const Duration(days: 2)),
          shareCode: 'SR-CAS-3102',
          items: const [
            ShoppingListItemModel(productId: 'prod_arroz_b', quantity: 1),
            ShoppingListItemModel(productId: 'prod_feijao', quantity: 2),
            ShoppingListItemModel(productId: 'prod_azeite', quantity: 1),
          ],
        ),
        ShoppingListModel(
          id: 'list_churrasco',
          title: 'Churrasco',
          updatedAt: now.subtract(const Duration(days: 5)),
          shareCode: 'SR-CHU-5519',
          items: const [
            ShoppingListItemModel(productId: 'prod_suco_laranja', quantity: 2),
            ShoppingListItemModel(productId: 'prod_pao_forma', quantity: 2),
          ],
        ),
        ShoppingListModel(
          id: 'list_limpeza',
          title: 'Higiene e limpeza',
          updatedAt: now.subtract(const Duration(days: 8)),
          shareCode: 'SR-LIM-9021',
          items: const [
            ShoppingListItemModel(productId: 'prod_sabao_liq', quantity: 1),
          ],
        ),
      ],
      scheduledRoutines: [
        ScheduledRoutine(
          id: 'sched_01',
          title: 'Cesta Essencial da Semana',
          frequency: ScheduleFrequency.biweekly,
          customDays: 14,
          preferredWeekday: 'Sábado',
          storeId: 'store_centro',
          nextReminderAt: now.add(const Duration(days: 4)),
          productIds: const [
            'prod_leite_int',
            'prod_cafe_500',
            'prod_pao_forma',
            'prod_banana',
          ],
        ),
      ],
      orders: [
        GroceryOrder(
          id: 'ord_48290',
          orderNumber: '#SR-48290',
          storeId: 'store_centro',
          channel: 'app',
          fulfillmentType: FulfillmentType.pickup,
          scheduledWindow: 'Hoje, 16h00 – 17h00',
          substitutionRule: SubstitutionRule.chooseCaseByCase,
          paymentOption: PaymentOption.pix,
          status: OrderStatus.awaitingSubstitutionApproval,
          createdAt: now.subtract(const Duration(minutes: 42)),
          discountAmount: 0.0,
          items: const [
            OrderLineItem(
              productId: 'prod_cafe_500',
              name: 'Café tradicional',
              sizeLabel: '500 g',
              image: 'assets/images/products/cafe_tradicional.jpg',
              quantity: 1,
              unitPrice: 15.90,
            ),
            OrderLineItem(
              productId: 'prod_leite_int',
              name: 'Leite integral UHT',
              sizeLabel: '1 L',
              image: 'assets/images/products/leite_integral.jpg',
              quantity: 4,
              unitPrice: 4.99,
            ),
            OrderLineItem(
              productId: 'prod_arroz_a',
              name: 'Arroz tipo 1 Marca A',
              sizeLabel: '5 kg',
              image: 'assets/images/products/arroz_marca_a.jpg',
              quantity: 1,
              unitPrice: 29.90,
              unavailable: true,
            ),
          ],
          substitutionPrompt: SubstitutionPrompt(
            unavailableProductId: 'prod_arroz_a',
            suggestedSubstituteId: 'prod_arroz_b',
            alternativeProductIds: const ['prod_arroz_b', 'prod_feijao'],
            expiresAt: now.add(const Duration(minutes: 9)),
          ),
        ),
        GroceryOrder(
          id: 'ord_48112',
          orderNumber: '#SR-48112',
          storeId: 'store_centro',
          channel: 'pdv',
          fulfillmentType: FulfillmentType.pickup,
          scheduledWindow: 'Compra na loja física (CPF)',
          substitutionRule: SubstitutionRule.removeUnavailable,
          paymentOption: PaymentOption.card,
          status: OrderStatus.delivered,
          createdAt: now.subtract(const Duration(days: 7)),
          discountAmount: 0.0,
          items: const [
            OrderLineItem(
              productId: 'prod_leite_int',
              name: 'Leite integral UHT',
              sizeLabel: '1 L',
              image: 'assets/images/products/leite_integral.jpg',
              quantity: 4,
              unitPrice: 5.49,
            ),
            OrderLineItem(
              productId: 'prod_pao_forma',
              name: 'Pão de forma integral',
              sizeLabel: '450 g',
              image: 'assets/images/products/pao_forma.jpg',
              quantity: 2,
              unitPrice: 8.99,
            ),
            OrderLineItem(
              productId: 'prod_banana',
              name: 'Banana prata selecionada',
              sizeLabel: '1 kg',
              image: 'assets/images/products/banana_prata.jpg',
              quantity: 2,
              unitPrice: 7.90,
            ),
            OrderLineItem(
              productId: 'prod_ovos_brancos',
              name: 'Ovos brancos grandes',
              sizeLabel: '20 un',
              image: 'assets/images/products/ovos_brancos.jpg',
              quantity: 1,
              unitPrice: 14.90,
            ),
          ],
        ),
        GroceryOrder(
          id: 'ord_48044',
          orderNumber: '#SR-48044',
          storeId: 'store_centro',
          channel: 'app',
          fulfillmentType: FulfillmentType.pickup,
          scheduledWindow: 'Compra anterior · App',
          substitutionRule: SubstitutionRule.chooseCaseByCase,
          paymentOption: PaymentOption.pix,
          status: OrderStatus.delivered,
          createdAt: now.subtract(const Duration(days: 14)),
          discountAmount: 0.0,
          items: const [
            OrderLineItem(
              productId: 'prod_macarrao',
              name: 'Macarrão espaguete grano duro',
              sizeLabel: '500 g',
              image: 'assets/images/products/macarrao_espaguete.jpg',
              quantity: 2,
              unitPrice: 5.99,
            ),
            OrderLineItem(
              productId: 'prod_molho_tomate',
              name: 'Passata de tomate italiana',
              sizeLabel: '340 g',
              image: 'assets/images/products/molho_tomate.jpg',
              quantity: 2,
              unitPrice: 6.90,
            ),
            OrderLineItem(
              productId: 'prod_queijo_mussarela',
              name: 'Queijo mussarela fatiado',
              sizeLabel: '300 g',
              image: 'assets/images/products/queijo_mussarela.jpg',
              quantity: 1,
              unitPrice: 16.90,
            ),
            OrderLineItem(
              productId: 'prod_azeite',
              name: 'Azeite extra virgem',
              sizeLabel: '500 ml',
              image: 'assets/images/products/azeite_oliva.jpg',
              quantity: 1,
              unitPrice: 32.90,
            ),
          ],
        ),
        GroceryOrder(
          id: 'ord_47980',
          orderNumber: '#SR-47980',
          storeId: 'store_centro',
          channel: 'pdv',
          fulfillmentType: FulfillmentType.pickup,
          scheduledWindow: 'Compra na loja física (CPF)',
          substitutionRule: SubstitutionRule.removeUnavailable,
          paymentOption: PaymentOption.card,
          status: OrderStatus.delivered,
          createdAt: now.subtract(const Duration(days: 21)),
          discountAmount: 0.0,
          items: const [
            OrderLineItem(
              productId: 'prod_arroz_b',
              name: 'Arroz tipo 1 Marca B',
              sizeLabel: '5 kg',
              image: 'assets/images/products/arroz_marca_b.jpg',
              quantity: 1,
              unitPrice: 25.90,
            ),
            OrderLineItem(
              productId: 'prod_feijao',
              name: 'Feijão carioca tipo 1',
              sizeLabel: '1 kg',
              image: 'assets/images/products/feijao_carioca.jpg',
              quantity: 2,
              unitPrice: 8.49,
            ),
            OrderLineItem(
              productId: 'prod_contrafile',
              name: 'Contrafilé bovino resfriado',
              sizeLabel: '1 kg',
              image: 'assets/images/products/contrafile_bovino.jpg',
              quantity: 1,
              unitPrice: 42.90,
            ),
            OrderLineItem(
              productId: 'prod_tomate_italiano',
              name: 'Tomate italiano selecionado',
              sizeLabel: '1 kg',
              image: 'assets/images/products/tomate_italiano.jpg',
              quantity: 1,
              unitPrice: 7.49,
            ),
            OrderLineItem(
              productId: 'prod_brocolis',
              name: 'Brócolis ninja fresco',
              sizeLabel: '300 g',
              image: 'assets/images/products/brocolis_ninja.jpg',
              quantity: 2,
              unitPrice: 5.49,
            ),
          ],
        ),
      ],
      prefs: const PrivacyAndNotificationPrefs(
        personalizationEnabled: true,
        promotionalCommsEnabled: true,
      ),
      tenantTheme: TenantThemeConfig.superRapDefault,
      themeMode: ThemeMode.light,
      aiConfig: const AiAdminConnectionConfig(),
      aiMessages: [
        AiAssistantMessage(
          id: 'welcome_ai',
          isUser: false,
          text:
              'Olá, Rodrigo! Posso montar sua lista da semana, mostrar o que pode estar na hora de repor ou encontrar equivalentes mais econômicos na sua loja.',
          createdAt: now,
          disclaimer:
              'Conectado à base verificada da loja. Nenhum item entra na sacola sem sua confirmação.',
        ),
      ],
      isAiLoading: false,
      hasOpenRouterKey: false,
    );
  }

  static List<GroceryProduct> _baseCatalogSeed() => const [
        GroceryProduct(
          id: 'prod_cafe_500',
          ean: '7891000010011',
          name: 'Café tradicional',
          brand: 'Serra Dourada',
          sizeLabel: '500 g',
          unitMeasure: 'kg',
          unitQuantity: 0.5,
          categoryId: 'mercearia',
          image: 'assets/images/products/cafe_tradicional.jpg',
          price: 18.90,
          promoPrice: 15.90,
          stockQty: 42,
          isHabitual: true,
          isFrequentOffer: true,
          offerReason: 'Sua marca habitual está em oferta.',
          historyLastPaidPrice: 16.90,
          salesRank: 2,
        ),
        GroceryProduct(
          id: 'prod_leite_int',
          ean: '7891000010028',
          name: 'Leite integral UHT',
          brand: 'Fazenda Clara',
          sizeLabel: '1 L',
          unitMeasure: 'L',
          unitQuantity: 1.0,
          categoryId: 'laticinios',
          image: 'assets/images/products/leite_integral.jpg',
          price: 5.79,
          promoPrice: 4.99,
          stockQty: 120,
          equivalenceGroupId: 'eq_leite_1l',
          isHabitual: true,
          isFrequentOffer: true,
          offerReason: 'Você costuma comprar este produto.',
          historyLastPaidPrice: 5.29,
          salesRank: 1,
        ),
        GroceryProduct(
          id: 'prod_leite_zero',
          ean: '7891000010035',
          name: 'Leite zero lactose',
          brand: 'Fazenda Clara',
          sizeLabel: '1 L',
          unitMeasure: 'L',
          unitQuantity: 1.0,
          categoryId: 'laticinios',
          image: 'assets/images/products/leite_sem_lactose.jpg',
          price: 6.89,
          stockQty: 34,
          historyLastPaidPrice: 6.89,
          salesRank: 6,
        ),
        GroceryProduct(
          id: 'prod_arroz_a',
          ean: '7891000010042',
          name: 'Arroz tipo 1 Marca A',
          brand: 'Marca A Seleção',
          sizeLabel: '5 kg',
          unitMeasure: 'kg',
          unitQuantity: 5.0,
          categoryId: 'mercearia',
          image: 'assets/images/products/arroz_marca_a.jpg',
          price: 29.90,
          stockQty: 28,
          equivalenceGroupId: 'eq_arroz_5kg',
          isHabitual: true,
          historyLastPaidPrice: 29.90,
          salesRank: 3,
        ),
        GroceryProduct(
          id: 'prod_arroz_b',
          ean: '7891000010059',
          name: 'Arroz tipo 1 Marca B',
          brand: 'Marca B Campo',
          sizeLabel: '5 kg',
          unitMeasure: 'kg',
          unitQuantity: 5.0,
          categoryId: 'mercearia',
          image: 'assets/images/products/arroz_marca_b.jpg',
          price: 26.90,
          promoPrice: 25.90,
          stockQty: 56,
          equivalenceGroupId: 'eq_arroz_5kg',
          offerReason: 'Disponível na sua loja com economia.',
          historyLastPaidPrice: 25.90,
          salesRank: 4,
        ),
        GroceryProduct(
          id: 'prod_pao_forma',
          ean: '7891000010066',
          name: 'Pão de forma integral',
          brand: 'Forno Vivo',
          sizeLabel: '450 g',
          unitMeasure: 'kg',
          unitQuantity: 0.45,
          categoryId: 'padaria',
          image: 'assets/images/products/pao_forma.jpg',
          price: 9.49,
          promoPrice: 7.99,
          stockQty: 19,
          isHabitual: true,
          isFrequentOffer: true,
          offerReason: 'Você costuma comprar este produto.',
          historyLastPaidPrice: 8.99,
          salesRank: 5,
        ),
        GroceryProduct(
          id: 'prod_azeite',
          ean: '7891000010073',
          name: 'Azeite extra virgem',
          brand: 'Quinta Verde',
          sizeLabel: '500 ml',
          unitMeasure: 'L',
          unitQuantity: 0.5,
          categoryId: 'mercearia',
          image: 'assets/images/products/azeite_oliva.jpg',
          price: 38.90,
          promoPrice: 32.90,
          stockQty: 14,
          isHabitual: true,
          offerReason: 'Disponível na sua loja.',
          historyLastPaidPrice: 34.90,
          salesRank: 7,
        ),
        GroceryProduct(
          id: 'prod_sabao_liq',
          ean: '7891000010080',
          name: 'Lava-roupas líquido',
          brand: 'Brisa Limpa',
          sizeLabel: '3 L',
          unitMeasure: 'L',
          unitQuantity: 3.0,
          categoryId: 'limpeza',
          image: 'assets/images/products/sabao_liquido.jpg',
          price: 34.90,
          promoPrice: 28.90,
          stockQty: 22,
          isHabitual: true,
          isFrequentOffer: true,
          offerReason: 'Sua marca habitual está em oferta.',
          historyLastPaidPrice: 31.90,
          salesRank: 8,
        ),
        GroceryProduct(
          id: 'prod_banana',
          ean: '7891000010097',
          name: 'Banana prata selecionada',
          brand: 'Horta Direta',
          sizeLabel: '1 kg',
          unitMeasure: 'kg',
          unitQuantity: 1.0,
          categoryId: 'hortifruti',
          image: 'assets/images/products/banana_prata.jpg',
          price: 7.90,
          stockQty: 65,
          isHabitual: true,
          historyLastPaidPrice: 7.90,
          salesRank: 9,
        ),
        GroceryProduct(
          id: 'prod_suco_laranja',
          ean: '7891000010103',
          name: 'Suco de laranja integral',
          brand: 'Pomar Nobre',
          sizeLabel: '900 ml',
          unitMeasure: 'L',
          unitQuantity: 0.9,
          categoryId: 'bebidas',
          image: 'assets/images/products/suco_laranja.jpg',
          price: 11.90,
          promoPrice: 9.90,
          stockQty: 31,
          offerReason: 'Disponível na sua loja.',
          historyLastPaidPrice: 11.90,
          salesRank: 10,
        ),
        GroceryProduct(
          id: 'prod_feijao',
          ean: '7891000010110',
          name: 'Feijão carioca tipo 1',
          brand: 'Terra Boa',
          sizeLabel: '1 kg',
          unitMeasure: 'kg',
          unitQuantity: 1.0,
          categoryId: 'mercearia',
          image: 'assets/images/products/feijao_carioca.jpg',
          price: 8.49,
          stockQty: 48,
          isHabitual: true,
          historyLastPaidPrice: 8.29,
          salesRank: 11,
        ),
        GroceryProduct(
          id: 'prod_iogurte',
          ean: '7891000010127',
          name: 'Iogurte natural integral',
          brand: 'Fazenda Clara',
          sizeLabel: '170 g',
          unitMeasure: 'kg',
          unitQuantity: 0.17,
          categoryId: 'laticinios',
          image: 'assets/images/products/iogurte_natural.jpg',
          price: 3.99,
          stockQty: 52,
          historyLastPaidPrice: 3.99,
          salesRank: 12,
        ),
        GroceryProduct(
          id: 'prod_contrafile',
          ean: '7891000010134',
          name: 'Contrafilé bovino resfriado',
          brand: 'Estância Nobre',
          sizeLabel: '1 kg',
          unitMeasure: 'kg',
          unitQuantity: 1.0,
          categoryId: 'acougue',
          image: 'assets/images/products/contrafile_bovino.jpg',
          price: 49.90,
          promoPrice: 42.90,
          stockQty: 18,
          isHabitual: true,
          isFrequentOffer: true,
          offerReason: 'Corte favorito para fim de semana em oferta.',
          historyLastPaidPrice: 46.90,
          salesRank: 13,
        ),
        GroceryProduct(
          id: 'prod_frango_file',
          ean: '7891000010141',
          name: 'Filé de peito de frango',
          brand: 'Sabor do Campo',
          sizeLabel: '1 kg',
          unitMeasure: 'kg',
          unitQuantity: 1.0,
          categoryId: 'acougue',
          image: 'assets/images/products/frango_file.jpg',
          price: 22.90,
          promoPrice: 18.90,
          stockQty: 38,
          isHabitual: true,
          isFrequentOffer: true,
          offerReason: 'Proteína da semana com estoque fresco.',
          historyLastPaidPrice: 21.90,
          salesRank: 14,
        ),
        GroceryProduct(
          id: 'prod_ovos_brancos',
          ean: '7891000010158',
          name: 'Ovos brancos grandes',
          brand: 'Granja Aurora',
          sizeLabel: '20 un',
          unitMeasure: 'un',
          unitQuantity: 20.0,
          categoryId: 'hortifruti',
          image: 'assets/images/products/ovos_brancos.jpg',
          price: 17.90,
          promoPrice: 14.90,
          stockQty: 44,
          isHabitual: true,
          isFrequentOffer: true,
          offerReason: 'Item frequente com queda de preço nesta loja.',
          historyLastPaidPrice: 15.90,
          salesRank: 15,
        ),
        GroceryProduct(
          id: 'prod_queijo_mussarela',
          ean: '7891000010165',
          name: 'Queijo mussarela fatiado',
          brand: 'Fazenda Clara',
          sizeLabel: '300 g',
          unitMeasure: 'kg',
          unitQuantity: 0.3,
          categoryId: 'laticinios',
          image: 'assets/images/products/queijo_mussarela.jpg',
          price: 19.90,
          promoPrice: 16.90,
          stockQty: 27,
          isHabitual: true,
          offerReason: 'Combina com sua cesta de massas e padaria.',
          historyLastPaidPrice: 18.90,
          salesRank: 16,
        ),
        GroceryProduct(
          id: 'prod_tomate_italiano',
          ean: '7891000010172',
          name: 'Tomate italiano selecionado',
          brand: 'Horta Direta',
          sizeLabel: '1 kg',
          unitMeasure: 'kg',
          unitQuantity: 1.0,
          categoryId: 'hortifruti',
          image: 'assets/images/products/tomate_italiano.jpg',
          price: 9.49,
          promoPrice: 7.49,
          stockQty: 54,
          offerReason: 'Colheita da semana em promoção na loja.',
          historyLastPaidPrice: 8.99,
          salesRank: 17,
        ),
        GroceryProduct(
          id: 'prod_brocolis',
          ean: '7891000010189',
          name: 'Brócolis ninja fresco',
          brand: 'Horta Direta',
          sizeLabel: '300 g',
          unitMeasure: 'kg',
          unitQuantity: 0.3,
          categoryId: 'hortifruti',
          image: 'assets/images/products/brocolis_ninja.jpg',
          price: 6.99,
          promoPrice: 5.49,
          stockQty: 29,
          offerReason: 'Fresco hoje no hortifruti da loja.',
          historyLastPaidPrice: 6.49,
          salesRank: 18,
        ),
        GroceryProduct(
          id: 'prod_maca_fuji',
          ean: '7891000010196',
          name: 'Maçã Fuji selecionada',
          brand: 'Pomar Sul',
          sizeLabel: '1 kg',
          unitMeasure: 'kg',
          unitQuantity: 1.0,
          categoryId: 'hortifruti',
          image: 'assets/images/products/maca_fuji.jpg',
          price: 12.90,
          promoPrice: 9.90,
          stockQty: 41,
          offerReason: 'Fruta da estação com desconto ativo.',
          historyLastPaidPrice: 11.90,
          salesRank: 19,
        ),
        GroceryProduct(
          id: 'prod_agua_gas',
          ean: '7891000010202',
          name: 'Água mineral com gás pack',
          brand: 'Fonte Serena',
          sizeLabel: '6 x 510 ml',
          unitMeasure: 'L',
          unitQuantity: 3.06,
          categoryId: 'bebidas',
          image: 'assets/images/products/agua_gas.jpg',
          price: 14.90,
          promoPrice: 11.90,
          stockQty: 60,
          offerReason: 'Pack econômico para toda a semana.',
          historyLastPaidPrice: 13.90,
          salesRank: 20,
        ),
        GroceryProduct(
          id: 'prod_macarrao',
          ean: '7891000010219',
          name: 'Macarrão espaguete grano duro',
          brand: 'Bella Massa',
          sizeLabel: '500 g',
          unitMeasure: 'kg',
          unitQuantity: 0.5,
          categoryId: 'mercearia',
          image: 'assets/images/products/macarrao_espaguete.jpg',
          price: 7.49,
          promoPrice: 5.99,
          stockQty: 46,
          isHabitual: true,
          offerReason: 'Item recorrente com par de passata de tomate.',
          historyLastPaidPrice: 6.49,
          salesRank: 21,
        ),
        GroceryProduct(
          id: 'prod_molho_tomate',
          ean: '7891000010226',
          name: 'Passata de tomate italiana',
          brand: 'Bella Massa',
          sizeLabel: '340 g',
          unitMeasure: 'kg',
          unitQuantity: 0.34,
          categoryId: 'mercearia',
          image: 'assets/images/products/molho_tomate.jpg',
          price: 8.90,
          promoPrice: 6.90,
          stockQty: 39,
          isHabitual: true,
          offerReason: 'Combina perfeitamente com macarrão espaguete.',
          historyLastPaidPrice: 7.50,
          salesRank: 22,
        ),
        GroceryProduct(
          id: 'prod_croissant',
          ean: '7891000010233',
          name: 'Croissant de manteiga artesanal',
          brand: 'Forno Vivo',
          sizeLabel: '4 un · 240 g',
          unitMeasure: 'kg',
          unitQuantity: 0.24,
          categoryId: 'padaria',
          image: 'assets/images/products/croissant_manteiga.jpg',
          price: 14.90,
          promoPrice: 11.90,
          stockQty: 16,
          offerReason: 'Fornada da manhã em oferta na loja.',
          historyLastPaidPrice: 13.90,
          salesRank: 23,
        ),
        GroceryProduct(
          id: 'prod_granola',
          ean: '7891000010240',
          name: 'Cereal matinal integral aveia & mel',
          brand: 'Campo & Fibra',
          sizeLabel: '350 g',
          unitMeasure: 'kg',
          unitQuantity: 0.35,
          categoryId: 'saudavel',
          image: 'assets/images/products/granola_artesanal.jpg',
          price: 16.90,
          promoPrice: 13.49,
          stockQty: 33,
          offerReason: 'Combina com leite e iogurte natural.',
          historyLastPaidPrice: 15.90,
          salesRank: 24,
        ),
        GroceryProduct(
          id: 'prod_lasanha_cong',
          ean: '7891000010257',
          name: 'Lasanha à bolonhesa pronta',
          brand: 'Mesa Prática',
          sizeLabel: '600 g',
          unitMeasure: 'kg',
          unitQuantity: 0.6,
          categoryId: 'congelados',
          image: 'assets/images/products/lasanha_congelada.jpg',
          price: 18.90,
          promoPrice: 14.90,
          stockQty: 24,
          offerReason: 'Opção rápida para noites corridas.',
          historyLastPaidPrice: 17.90,
          salesRank: 25,
        ),
        GroceryProduct(
          id: 'prod_detergente',
          ean: '7891000010264',
          name: 'Detergente líquido neutro',
          brand: 'Brisa Limpa',
          sizeLabel: '500 ml',
          unitMeasure: 'L',
          unitQuantity: 0.5,
          categoryId: 'limpeza',
          image: 'assets/images/products/detergente_neutro.jpg',
          price: 3.49,
          promoPrice: 2.69,
          stockQty: 85,
          isHabitual: true,
          offerReason: 'Reposição recorrente de limpeza doméstica.',
          historyLastPaidPrice: 2.99,
          salesRank: 26,
        ),
        GroceryProduct(
          id: 'prod_creme_dental',
          ean: '7891000010271',
          name: 'Creme dental proteção completa',
          brand: 'Sorriso Vivo',
          sizeLabel: '90 g',
          unitMeasure: 'kg',
          unitQuantity: 0.09,
          categoryId: 'higiene',
          image: 'assets/images/products/creme_dental.jpg',
          price: 6.49,
          promoPrice: 4.99,
          stockQty: 58,
          offerReason: 'Essencial de higiene com oferta nesta unidade.',
          historyLastPaidPrice: 5.99,
          salesRank: 27,
        ),
        GroceryProduct(
          id: 'prod_sabonete_liq',
          ean: '7891000010288',
          name: 'Sabonete líquido hidratante',
          brand: 'Pele Suave',
          sizeLabel: '250 ml',
          unitMeasure: 'L',
          unitQuantity: 0.25,
          categoryId: 'cuidados',
          image: 'assets/images/products/sabonete_liquido.jpg',
          price: 13.90,
          promoPrice: 10.90,
          stockQty: 30,
          offerReason: 'Cuidado diário com desconto exclusivo na loja.',
          historyLastPaidPrice: 12.90,
          salesRank: 28,
        ),
        GroceryProduct(
          id: 'prod_racao_caes',
          ean: '7891000010295',
          name: 'Ração premium cães adultos carne',
          brand: 'Amigo Fiel',
          sizeLabel: '3 kg',
          unitMeasure: 'kg',
          unitQuantity: 3.0,
          categoryId: 'pet',
          image: 'assets/images/products/racao_caes.jpg',
          price: 54.90,
          promoPrice: 46.90,
          stockQty: 15,
          offerReason: 'Pacote econômico 3 kg em promoção.',
          historyLastPaidPrice: 52.90,
          salesRank: 29,
        ),
      ];
}

final enableRemoteBootstrapProvider = Provider<bool>((ref) => true);

final appStateProvider =
    NotifierProvider<AppStateController, AppControllerState>(
  AppStateController.new,
);
