import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:superrap_smart_market/core/intelligence/replenishment_engine.dart';
import 'package:superrap_smart_market/core/intelligence/search_matcher.dart';
import 'package:superrap_smart_market/core/intelligence/smart_recommendation_engine.dart';
import 'package:superrap_smart_market/core/router/app_router.dart';
import 'package:superrap_smart_market/core/theme/app_theme.dart';
import 'package:superrap_smart_market/core/theme/app_tokens.dart';
import 'package:superrap_smart_market/features/account/presentation/screens/account_screen.dart';
import 'package:superrap_smart_market/features/account/presentation/screens/notification_prefs_screen.dart';
import 'package:superrap_smart_market/features/account/presentation/screens/privacy_security_screen.dart';
import 'package:superrap_smart_market/features/auth/domain/app_models.dart';
import 'package:superrap_smart_market/features/auth/presentation/controllers/app_state_controller.dart';
import 'package:superrap_smart_market/features/auth/presentation/screens/initial_privacy_screen.dart';
import 'package:superrap_smart_market/features/auth/presentation/screens/login_screen.dart';
import 'package:superrap_smart_market/features/auth/presentation/screens/onboarding_screen.dart';
import 'package:superrap_smart_market/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:superrap_smart_market/features/auth/presentation/screens/store_selection_screen.dart';
import 'package:superrap_smart_market/features/catalog/presentation/screens/buy_again_screen.dart';
import 'package:superrap_smart_market/features/catalog/presentation/screens/categories_screen.dart';
import 'package:superrap_smart_market/features/catalog/presentation/screens/personalized_offers_screen.dart';
import 'package:superrap_smart_market/features/catalog/presentation/screens/product_detail_screen.dart';
import 'package:superrap_smart_market/features/catalog/presentation/screens/smart_search_screen.dart';
import 'package:superrap_smart_market/features/checkout/presentation/screens/cart_screen.dart';
import 'package:superrap_smart_market/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:superrap_smart_market/features/checkout/presentation/screens/order_confirmed_screen.dart';
import 'package:superrap_smart_market/features/checkout/presentation/screens/order_tracking_screen.dart';
import 'package:superrap_smart_market/features/checkout/presentation/screens/purchase_history_screen.dart';
import 'package:superrap_smart_market/features/home/presentation/screens/home_screen.dart';
import 'package:superrap_smart_market/features/intelligence/presentation/screens/ai_assistant_screen.dart';
import 'package:superrap_smart_market/features/intelligence/presentation/screens/next_purchase_screen.dart';
import 'package:superrap_smart_market/features/intelligence/presentation/screens/scheduled_purchase_screen.dart';
import 'package:superrap_smart_market/features/intelligence/presentation/screens/shopping_lists_screen.dart';
import 'package:superrap_smart_market/features/intelligence/presentation/screens/smart_savings_screen.dart';

Widget _harness({
  required Widget screen,
  required ThemeData theme,
  double textScale = 1.0,
}) {
  return ProviderScope(
    key: ValueKey('scope_${theme.brightness}_$textScale'),
    overrides: [enableRemoteBootstrapProvider.overrideWithValue(false)],
    child: MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 844),
        textScaler: TextScaler.linear(textScale),
        padding: const EdgeInsets.only(top: 44, bottom: 28),
        viewPadding: const EdgeInsets.only(top: 44, bottom: 28),
      ),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: screen,
      ),
    ),
  );
}

Future<void> _loadBundledInterFont() async {
  final loader = FontLoader('Inter');
  for (final weight in [400, 500, 600, 700, 800]) {
    final bytes = File('assets/fonts/Inter-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<void> _precacheTestImages(
  WidgetTester tester,
  BuildContext context,
) async {
  const assets = [
    'assets/images/editorial/onboarding_bag.jpg',
    'assets/images/editorial/offers_banner.jpg',
    'assets/images/editorial/home_banner_01.jpg',
    'assets/images/editorial/home_banner_02.jpg',
    'assets/images/editorial/home_banner_03.jpg',
    'assets/images/editorial/home_banner_04.jpg',
    'assets/images/editorial/home_banner_05.jpg',
    'assets/images/editorial/offers_banner_01.jpg',
    'assets/images/editorial/offers_banner_02.jpg',
    'assets/images/editorial/offers_banner_03.jpg',
    'assets/images/products/leite_integral.jpg',
    'assets/images/products/leite_sem_lactose.jpg',
    'assets/images/products/cafe_tradicional.jpg',
    'assets/images/products/arroz_marca_a.jpg',
    'assets/images/products/arroz_marca_b.jpg',
    'assets/images/products/feijao_carioca.jpg',
    'assets/images/products/pao_forma.jpg',
    'assets/images/products/azeite_oliva.jpg',
    'assets/images/products/banana_prata.jpg',
    'assets/images/products/suco_laranja.jpg',
    'assets/images/products/sabao_liquido.jpg',
    'assets/images/products/iogurte_natural.jpg',
    'assets/images/products/contrafile_bovino.jpg',
    'assets/images/products/frango_file.jpg',
    'assets/images/products/ovos_brancos.jpg',
    'assets/images/products/queijo_mussarela.jpg',
    'assets/images/products/tomate_italiano.jpg',
    'assets/images/products/brocolis_ninja.jpg',
    'assets/images/products/maca_fuji.jpg',
    'assets/images/products/agua_gas.jpg',
    'assets/images/products/macarrao_espaguete.jpg',
    'assets/images/products/molho_tomate.jpg',
    'assets/images/products/croissant_manteiga.jpg',
    'assets/images/products/granola_artesanal.jpg',
    'assets/images/products/lasanha_congelada.jpg',
    'assets/images/products/detergente_neutro.jpg',
    'assets/images/products/creme_dental.jpg',
    'assets/images/products/sabonete_liquido.jpg',
    'assets/images/products/racao_caes.jpg',
    'assets/images/categories/cat_acougue.jpg',
    'assets/images/categories/cat_bebidas.jpg',
    'assets/images/categories/cat_congelados.jpg',
    'assets/images/categories/cat_cuidados.jpg',
    'assets/images/categories/cat_higiene.jpg',
    'assets/images/categories/cat_hortifruti.jpg',
    'assets/images/categories/cat_laticinios.jpg',
    'assets/images/categories/cat_limpeza.jpg',
    'assets/images/categories/cat_mercearia.jpg',
    'assets/images/categories/cat_padaria.jpg',
    'assets/images/categories/cat_pet.jpg',
    'assets/images/categories/cat_saudavel.jpg',
  ];
  await tester.runAsync(() async {
    for (final path in assets) {
      await precacheImage(AssetImage(path), context);
    }
  });
}

Future<void> _verifyScreenGate({
  required WidgetTester tester,
  required String name,
  required Widget Function() builder,
  required ThemeData lightTheme,
  required ThemeData darkTheme,
  bool captureGoldens = false,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final handle = tester.ensureSemantics();
  try {
    // 1. Light 1.0x + A11y Guidelines
    await tester.pumpWidget(_harness(screen: builder(), theme: lightTheme));
    await _precacheTestImages(tester, tester.element(find.byType(MaterialApp)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '$name Light failed');
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    if (captureGoldens) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/${name}_light.png'),
      );
    }

    // 2. Dark 1.0x + Contrast & Tap Targets
    await tester.pumpWidget(_harness(screen: builder(), theme: darkTheme));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '$name Dark failed');
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    if (captureGoldens) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/${name}_dark.png'),
      );
    }

    // 3. Font Scale 1.35x (No overflow / clipping + Tap Targets)
    await tester.pumpWidget(
      _harness(screen: builder(), theme: lightTheme, textScale: 1.35),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '$name 1.35x scale failed');
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    if (captureGoldens) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/${name}_scale130.png'),
      );
    }
  } finally {
    handle.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    await _loadBundledInterFont();
  });

  group('Intelligence Unit Tests', () {
    test('Replenishment engine enforces >=3 purchases and computes median interval', () {
      const engine = ClientReplenishmentEngine();
      final now = DateTime(2026, 12, 3);
      const leite = GroceryProduct(
        id: 'p1',
        ean: '789',
        name: 'Leite Integral',
        brand: 'Fazenda',
        sizeLabel: '1 L',
        unitMeasure: 'L',
        unitQuantity: 1,
        categoryId: 'laticinios',
        image: 'assets/images/products/leite_integral.jpg',
        price: 5.50,
        stockQty: 20,
      );
      final suggestions = engine.compute(
        catalog: const [leite],
        history: [
          PurchaseHistoryEvent(
            productId: 'p1',
            purchasedAt: now.subtract(const Duration(days: 21)),
            channel: 'pdv',
            unitPrice: 5.5,
          ),
          PurchaseHistoryEvent(
            productId: 'p1',
            purchasedAt: now.subtract(const Duration(days: 14)),
            channel: 'app',
            unitPrice: 5.5,
          ),
          PurchaseHistoryEvent(
            productId: 'p1',
            purchasedAt: now.subtract(const Duration(days: 7)),
            channel: 'pdv',
            unitPrice: 5.5,
          ),
        ],
        now: now,
        stillHaveIds: const {},
        mutedIds: const {},
        postponedUntil: const {},
      );
      expect(suggestions, hasLength(1));
      expect(suggestions.first.medianIntervalDays, 7.0);
    });

    test('SmartSearchMatcher handles typos and synonyms', () {
      const catalog = [
        GroceryProduct(
          id: 'p_leite',
          ean: '1',
          name: 'Leite integral UHT',
          brand: 'Fazenda Clara',
          sizeLabel: '1 L',
          unitMeasure: 'L',
          unitQuantity: 1,
          categoryId: 'laticinios',
          image: 'assets/images/products/leite_integral.jpg',
          price: 4.99,
          stockQty: 10,
        ),
        GroceryProduct(
          id: 'p_sabao',
          ean: '2',
          name: 'Lava-roupas líquido',
          brand: 'Brisa',
          sizeLabel: '3 L',
          unitMeasure: 'L',
          unitQuantity: 3,
          categoryId: 'limpeza',
          image: 'assets/images/products/sabao_liquido.jpg',
          price: 28.90,
          stockQty: 10,
        ),
      ];

      expect(SmartSearchMatcher.search(catalog, 'leiti').first.id, 'p_leite');
      expect(SmartSearchMatcher.search(catalog, 'sabao').first.id, 'p_sabao');
    });

    test('SmartRank v2 scores Basket-DNA complements, Pantry Pace & respects dismissal', () {
      const engine = SmartRecommendationEngine();
      final now = DateTime(2026, 12, 3, 19);
      const catalog = [
        GroceryProduct(
          id: 'prod_macarrao',
          ean: '1',
          name: 'Macarrão espaguete',
          brand: 'Bella Massa',
          sizeLabel: '500 g',
          unitMeasure: 'kg',
          unitQuantity: 0.5,
          categoryId: 'mercearia',
          image: 'assets/images/products/macarrao_espaguete.jpg',
          price: 7.49,
          stockQty: 20,
        ),
        GroceryProduct(
          id: 'prod_molho_tomate',
          ean: '2',
          name: 'Passata de tomate',
          brand: 'Bella Massa',
          sizeLabel: '340 g',
          unitMeasure: 'kg',
          unitQuantity: 0.34,
          categoryId: 'mercearia',
          image: 'assets/images/products/molho_tomate.jpg',
          price: 8.90,
          promoPrice: 6.90,
          stockQty: 20,
        ),
        GroceryProduct(
          id: 'prod_queijo_mussarela',
          ean: '3',
          name: 'Queijo mussarela',
          brand: 'Fazenda Clara',
          sizeLabel: '300 g',
          unitMeasure: 'kg',
          unitQuantity: 0.3,
          categoryId: 'laticinios',
          image: 'assets/images/products/queijo_mussarela.jpg',
          price: 19.90,
          stockQty: 15,
        ),
        GroceryProduct(
          id: 'prod_azeite',
          ean: '4',
          name: 'Azeite extra virgem',
          brand: 'Quinta Verde',
          sizeLabel: '500 ml',
          unitMeasure: 'L',
          unitQuantity: 0.5,
          categoryId: 'mercearia',
          image: 'assets/images/products/azeite_oliva.jpg',
          price: 38.90,
          promoPrice: 32.90,
          stockQty: 10,
        ),
      ];

      final history = [
        PurchaseHistoryEvent(
          productId: 'prod_molho_tomate',
          purchasedAt: now.subtract(const Duration(days: 28)),
          channel: 'pdv',
          unitPrice: 7.5,
        ),
        PurchaseHistoryEvent(
          productId: 'prod_molho_tomate',
          purchasedAt: now.subtract(const Duration(days: 14)),
          channel: 'app',
          unitPrice: 7.5,
        ),
      ];

      final complements = engine.recommendCartComplements(
        catalog: catalog,
        history: history,
        orders: const [],
        cartQuantities: const {'prod_macarrao': 1},
        now: now,
        stillHaveIds: const {},
        mutedIds: const {},
        dismissedIds: const {},
        postponedUntil: const {},
      );
      expect(complements, isNotEmpty);
      expect(complements.first.product.id, 'prod_molho_tomate');
      expect(complements.first.score, greaterThan(45));

      final afterDismiss = engine.recommendCartComplements(
        catalog: catalog,
        history: history,
        orders: const [],
        cartQuantities: const {'prod_macarrao': 1},
        now: now,
        stillHaveIds: const {},
        mutedIds: const {},
        dismissedIds: const {'prod_molho_tomate'},
        postponedUntil: const {},
      );
      expect(
        afterDismiss.any((r) => r.product.id == 'prod_molho_tomate'),
        isFalse,
      );

      final pace = engine.estimatePantryPace(
        catalog: catalog,
        history: history,
        now: now,
      );
      expect(pace, hasLength(1));
      expect(pace.first.medianDays, 14);
      expect(pace.first.estimatedDaysLeft, 0);

      final missions = engine.buildSmartMissions(catalog: catalog, now: now);
      expect(missions.any((m) => m.id == 'mission_massa'), isTrue);
    });
  });

  group('Visual & Accessibility Gate (Light / Dark / 1.3x)', () {
    late ThemeData light;
    late ThemeData dark;
    setUpAll(() {
      light = AppTheme.light(TenantThemeConfig.superRapDefault);
      dark = AppTheme.dark(TenantThemeConfig.superRapDefault);
    });
    final updateGoldens =
        Platform.environment['UPDATE_GOLDENS'] == 'true' ||
        Directory('test/goldens').existsSync();

    testWidgets('Onboarding screen passes Light/Dark/1.3x + A11y', (tester) async {
      await _verifyScreenGate(
        tester: tester,
        name: 'onboarding',
        builder: () => const OnboardingScreen(),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('Onboarding fits compact 390x620 viewport without clipping CTAs', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 620));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _harness(screen: const OnboardingScreen(), theme: light),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Começar agora'), findsOneWidget);
      expect(find.text('Já tenho uma conta'), findsOneWidget);
      expect(find.text('Ofertas'), findsOneWidget);
      expect(find.text('Reposição'), findsOneWidget);
      expect(find.text('Economia'), findsOneWidget);
      // Verify all three bento cards and bottom CTAs sit strictly within 620dp height
      final ecoRect = tester.getRect(find.text('Economia'));
      final ctaRect = tester.getRect(find.text('Começar agora'));
      expect(ecoRect.bottom, lessThan(ctaRect.top));
    });

    testWidgets('Home Inteligente passes Light/Dark/1.3x + A11y', (tester) async {
      final sc = ScrollController();
      addTearDown(sc.dispose);
      await _verifyScreenGate(
        tester: tester,
        name: 'home',
        builder: () => HomeScreen(scrollController: sc),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('Sua Próxima Compra passes Light/Dark/1.3x + A11y', (tester) async {
      await _verifyScreenGate(
        tester: tester,
        name: 'next_purchase',
        builder: () => const NextPurchaseScreen(),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('Checkout passes Light/Dark/1.3x + A11y', (tester) async {
      await _verifyScreenGate(
        tester: tester,
        name: 'checkout',
        builder: () => const CheckoutScreen(),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('Order Tracking + Substitution passes Light/Dark/1.3x + A11y', (tester) async {
      await _verifyScreenGate(
        tester: tester,
        name: 'order_tracking',
        builder: () => const OrderTrackingScreen(orderId: 'ord_48290'),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('Home below-fold ProductCards & Categories pass A11y at 1.35x', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final handle = tester.ensureSemantics();
      final sc = ScrollController();
      addTearDown(sc.dispose);
      try {
        await tester.pumpWidget(
          _harness(
            screen: HomeScreen(scrollController: sc),
            theme: light,
            textScale: 1.35,
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).first, const Offset(0, -650));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        await tester.drag(find.byType(ListView).first, const Offset(0, -650));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } finally {
        handle.dispose();
      }

      // Render Categorias AutoCategoryBannerSlider at 1.0x Light & inspect
      final scCat = ScrollController();
      addTearDown(scCat.dispose);
      await tester.pumpWidget(
        _harness(screen: HomeScreen(scrollController: scCat), theme: light),
      );
      await _precacheTestImages(tester, tester.element(find.byType(MaterialApp)));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Categorias'),
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pumpAndSettle();
      if (updateGoldens) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/home_categories_light.png'),
        );
      }
    });

    testWidgets('Order substitution sheet & resolution pass A11y', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _harness(
            screen: const OrderTrackingScreen(orderId: 'ord_48290'),
            theme: light,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Escolher outro'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        final sheetButton = find.byType(FilledButton).last;
        await tester.tap(sheetButton);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('Substituição definida'), findsOneWidget);
      } finally {
        handle.dispose();
      }
    });

    testWidgets('Cart Screen passes Light/Dark/1.35x + A11y', (tester) async {
      await _verifyScreenGate(
        tester: tester,
        name: 'cart',
        builder: () => const CartScreen(),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('AI Assistant passes Light/Dark/1.35x + A11y', (tester) async {
      await _verifyScreenGate(
        tester: tester,
        name: 'ai_assistant',
        builder: () => const AiAssistantScreen(),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('Scheduled Purchase passes Light/Dark/1.35x + A11y', (
      tester,
    ) async {
      await _verifyScreenGate(
        tester: tester,
        name: 'scheduled_purchase',
        builder: () => const ScheduledPurchaseScreen(),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('Smart Savings passes Light/Dark/1.35x + A11y', (
      tester,
    ) async {
      await _verifyScreenGate(
        tester: tester,
        name: 'smart_savings',
        builder: () => const SmartSavingsScreen(),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('Account Screen passes Light/Dark/1.35x + A11y', (
      tester,
    ) async {
      final sc = ScrollController();
      addTearDown(sc.dispose);
      await _verifyScreenGate(
        tester: tester,
        name: 'account',
        builder: () => AccountScreen(scrollController: sc),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('Offers Slide Banner & Carousel pass Light/Dark/1.35x + A11y', (
      tester,
    ) async {
      final sc = ScrollController();
      addTearDown(sc.dispose);
      await _verifyScreenGate(
        tester: tester,
        name: 'offers',
        builder: () => PersonalizedOffersScreen(scrollController: sc),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('Shopping Lists Sliding Carousel passes Light/Dark/1.35x + A11y', (
      tester,
    ) async {
      final sc = ScrollController();
      addTearDown(sc.dispose);
      await _verifyScreenGate(
        tester: tester,
        name: 'shopping_lists',
        builder: () => ShoppingListsScreen(scrollController: sc),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets('Purchase History Orders Screen passes Light/Dark/1.35x + A11y', (
      tester,
    ) async {
      final sc = ScrollController();
      addTearDown(sc.dispose);
      await _verifyScreenGate(
        tester: tester,
        name: 'purchase_history',
        builder: () => PurchaseHistoryScreen(scrollController: sc),
        lightTheme: light,
        darkTheme: dark,
        captureGoldens: updateGoldens,
      );
    });

    testWidgets(
      'Modern Footer Dock & Animated Tab Switch pass Light/Dark/1.35x + A11y',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        Future<void> pumpShell({
          required ThemeData theme,
          double textScale = 1.0,
          String? goldenName,
          bool testTabSwitch = false,
        }) async {
          final container = ProviderContainer(
            overrides: [enableRemoteBootstrapProvider.overrideWithValue(false)],
          );
          addTearDown(container.dispose);

          final router = container.read(goRouterProvider);
          router.go('/home');

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MediaQuery(
                data: MediaQueryData(
                  size: const Size(390, 844),
                  textScaler: TextScaler.linear(textScale),
                  padding: const EdgeInsets.only(top: 44, bottom: 28),
                  viewPadding: const EdgeInsets.only(top: 44, bottom: 28),
                ),
                child: MaterialApp.router(
                  debugShowCheckedModeBanner: false,
                  theme: theme,
                  routerConfig: router,
                ),
              ),
            ),
          );

          final rootContext = tester.element(find.byType(Scaffold).first);
          await _precacheTestImages(tester, rootContext);
          await tester.pumpAndSettle();

          final exception = tester.takeException();
          expect(exception, isNull);
          expect(find.text('Sacola'), findsOneWidget);
          expect(find.text('Conta'), findsNothing);
          expect(find.textContaining('Minha sacola ('), findsNothing);

          if (goldenName != null) {
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('goldens/$goldenName.png'),
            );
          }

          if (textScale == 1.0) {
            final handle = tester.ensureSemantics();
            await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            handle.dispose();
          }

          if (testTabSwitch) {
            await tester.tap(find.text('Ofertas').last);
            await tester.pump(const Duration(milliseconds: 120));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }

        await pumpShell(
          theme: light,
          goldenName: updateGoldens ? 'home_shell_light' : null,
          testTabSwitch: true,
        );
        await pumpShell(
          theme: dark,
          goldenName: updateGoldens ? 'home_shell_dark' : null,
        );
        await pumpShell(
          theme: light,
          textScale: 1.35,
        );
      },
    );

    testWidgets(
      'Modern Header & Hamburger Side Drawer pass Light/Dark/1.35x + A11y',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        Future<void> verifyDrawer({
          required ThemeData theme,
          double textScale = 1.0,
          String? goldenName,
        }) async {
          final container = ProviderContainer(
            overrides: [enableRemoteBootstrapProvider.overrideWithValue(false)],
          );
          addTearDown(container.dispose);

          final router = container.read(goRouterProvider);
          router.go('/home');

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MediaQuery(
                data: MediaQueryData(
                  size: const Size(390, 844),
                  textScaler: TextScaler.linear(textScale),
                  padding: const EdgeInsets.only(top: 44, bottom: 28),
                  viewPadding: const EdgeInsets.only(top: 44, bottom: 28),
                ),
                child: MaterialApp.router(
                  debugShowCheckedModeBanner: false,
                  theme: theme,
                  routerConfig: router,
                ),
              ),
            ),
          );

          final rootContext = tester.element(find.byType(Scaffold).first);
          await _precacheTestImages(tester, rootContext);
          await tester.pumpAndSettle();

          // Confirm clutter buttons were removed from Home header
          expect(find.text('SuperRap Matriz Centro'), findsNothing);
          expect(find.text('Assistente'), findsNothing);
          expect(find.bySemanticsLabel('Abrir menu lateral'), findsOneWidget);

          // Open Hamburger Side Drawer
          await tester.tap(find.bySemanticsLabel('Abrir menu lateral'));
          await tester.pumpAndSettle();

          expect(find.text('Loja selecionada'), findsOneWidget);
          expect(find.text('SuperRap Matriz Centro'), findsOneWidget);
          expect(find.text('Assistente de compras IA'), findsOneWidget);
          expect(tester.takeException(), isNull);

          if (goldenName != null && updateGoldens) {
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('goldens/$goldenName.png'),
            );
          }

          if (textScale == 1.0) {
            final handle = tester.ensureSemantics();
            await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            handle.dispose();
          }

          await tester.scrollUntilVisible(
            find.text('Modo escuro'),
            200,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.pumpAndSettle();
          expect(find.text('Modo escuro'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        await verifyDrawer(theme: light, goldenName: 'home_drawer_light');
        await verifyDrawer(theme: dark, goldenName: 'home_drawer_dark');
        await verifyDrawer(theme: light, textScale: 1.35);
      },
    );

    testWidgets(
      'Profile Photo Picker Sheet opens Camera & Gallery options + updates Avatar with A11y',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final container = ProviderContainer(
          overrides: [enableRemoteBootstrapProvider.overrideWithValue(false)],
        );
        addTearDown(container.dispose);

        final sc = ScrollController();
        addTearDown(sc.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 844),
                padding: EdgeInsets.only(top: 44, bottom: 28),
                viewPadding: EdgeInsets.only(top: 44, bottom: 28),
              ),
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: light,
                home: AccountScreen(scrollController: sc),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Foto do perfil'), findsOneWidget);
        expect(find.text('Câmera ou galeria'), findsOneWidget);
        expect(find.text('RA'), findsOneWidget);

        // Save valid encoded photo and verify Avatar swaps to Image.memory without exceptions
        const tinyPngB64 =
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC';
        await container
            .read(appStateProvider.notifier)
            .updateCustomerPhotoBase64(tinyPngB64);
        await tester.pumpAndSettle();

        expect(find.text('Foto salva'), findsOneWidget);
        expect(find.text('RA'), findsNothing);
        expect(tester.takeException(), isNull);

        // Open bottom sheet and confirm Camera, Gallery, and Remove options + A11y
        await tester.tap(find.text('Foto do perfil'));
        await tester.pumpAndSettle();

        expect(find.text('Tirar foto agora'), findsOneWidget);
        expect(find.text('Carregar do aparelho'), findsOneWidget);
        expect(find.text('Remover foto atual'), findsOneWidget);
        expect(tester.takeException(), isNull);

        final handle = tester.ensureSemantics();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();

        await tester.tap(find.text('Remover foto atual'));
        await tester.pumpAndSettle();
        expect(find.text('RA'), findsOneWidget);
      },
    );

    testWidgets(
      'Remaining Auth, Catalog & Account sub-screens pass Light/Dark/1.35x + TapTargets',
      (tester) async {
        final screens = <(String, Widget Function())>[
          ('categories', () => const CategoriesScreen()),
          ('search', () => const SmartSearchScreen()),
          ('buy_again', () => const BuyAgainScreen()),
          (
            'product_detail',
            () => const ProductDetailScreen(productId: 'prod_cafe_500'),
          ),
          ('store_selection', () => const StoreSelectionScreen()),
          ('login', () => const LoginScreen()),
          (
            'otp_verification',
            () => const OtpVerificationScreen(contact: '(11) 98742-3109'),
          ),
          ('initial_privacy', () => const InitialPrivacyScreen()),
          (
            'order_confirmed',
            () => const OrderConfirmedScreen(orderId: 'ord_48290'),
          ),
          ('notifications_prefs', () => const NotificationPrefsScreen()),
          ('privacy_security', () => const PrivacySecurityScreen()),
        ];

        for (final entry in screens) {
          await _verifyScreenGate(
            tester: tester,
            name: entry.$1,
            builder: entry.$2,
            lightTheme: light,
            darkTheme: dark,
            captureGoldens: false,
          );
        }
      },
    );

    testWidgets(
      'Compact 320px OTP & OrderConfirmed + Route navigation (/scheduled redirect & /cart tab) work cleanly',
      (tester) async {
        // 320px viewport + 1.35x text scale check on dense forms/cards
        await tester.binding.setSurfaceSize(const Size(320, 620));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          _harness(
            screen: const OtpVerificationScreen(contact: '(11) 98742-3109'),
            theme: light,
            textScale: 1.35,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _harness(
            screen: const OrderConfirmedScreen(orderId: 'ord_48290'),
            theme: light,
            textScale: 1.35,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Full GoRouter check: Drawer -> /scheduled-purchases resolves cleanly without crash
        await tester.binding.setSurfaceSize(const Size(390, 844));
        final container = ProviderContainer(
          overrides: [enableRemoteBootstrapProvider.overrideWithValue(false)],
        );
        addTearDown(container.dispose);

        final router = container.read(goRouterProvider);
        router.go('/home');

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: light,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Abrir menu lateral'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Compras programadas'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Programe suas compras'), findsOneWidget);
      },
    );
  });
}
