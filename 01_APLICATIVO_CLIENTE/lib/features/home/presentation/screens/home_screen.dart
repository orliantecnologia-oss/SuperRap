import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/intelligence/smart_recommendation_engine.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../../core/widgets/app_navigation_drawer.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/auto_category_banner_slider.dart';
import '../../../../core/widgets/brand_logo_mark.dart';
import '../../../../core/widgets/customer_avatar.dart';
import '../../../../core/widgets/product_card.dart';
import '../../../../core/widgets/promo_banner_carousel.dart';
import '../../../../core/widgets/sliding_category_carousel.dart';
import '../../../auth/domain/app_models.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 07 — Home Inteligente (Tela protagonista do aplicativo).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.scrollController});

  final ScrollController scrollController;

  void _openNotificationsSheet(BuildContext context, AppControllerState state) {
    final pendingSubOrders = state.orders
        .where((o) => o.status == OrderStatus.awaitingSubstitutionApproval)
        .toList();
    final hasReplenishments =
        !state.isColdStartPreview &&
        state.prefs.personalizationEnabled &&
        state.replenishmentSuggestions.isNotEmpty;

    showCraftBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.viewPaddingOf(ctx).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Alertas recentes',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (pendingSubOrders.isEmpty && !hasReplenishments)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Nenhum aviso pendente no momento. Seus pedidos e reposições estão em dia.',
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
              ),
            for (final order in pendingSubOrders)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: context.tokens.warningSoft,
                  child: Icon(
                    LucideIcons.refreshCw,
                    size: 18,
                    color: context.tokens.warning,
                  ),
                ),
                title: Text('Pedido ${order.orderNumber} aguardando escolha'),
                subtitle: const Text(
                  'Um item ficou indisponível na separação. Toque para decidir.',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/orders/${order.id}');
                },
              ),
            if (hasReplenishments)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: context.tokens.brandSoft,
                  child: Icon(
                    LucideIcons.sparkles,
                    size: 18,
                    color: context.tokens.brandDeep,
                  ),
                ),
                title: const Text('Sua próxima compra está pronta'),
                subtitle: Text(
                  '${state.replenishmentSuggestions.length} itens perto da janela de reposição.',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/next-purchase');
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final firstName = state.customerName.split(' ').first;
    final hasAncestorDrawer = Scaffold.maybeOf(context)?.hasDrawer ?? false;
    final suggestions = state.replenishmentSuggestions;
    final offers = state.catalog.where((p) => p.hasActiveOffer).toList();
    final habitual = state.catalog.where((p) => p.isHabitual).toList();
    final bestSellers = List<GroceryProduct>.from(state.catalog)
      ..sort((a, b) => a.salesRank.compareTo(b.salesRank));
    final showColdStart =
        state.isColdStartPreview || !state.prefs.personalizationEnabled;
    final smartRecs = state.cartCompletionRecommendations.isNotEmpty
        ? state.cartCompletionRecommendations
        : state.smartRecommendations;
    final missions = state.smartMissions;
    final pendingSubCount = state.orders
        .where((o) => o.status == OrderStatus.awaitingSubstitutionApproval)
        .length;
    final alertsCount =
        pendingSubCount + (!showColdStart && suggestions.isNotEmpty ? 1 : 0);

    return Scaffold(
      drawer: hasAncestorDrawer ? null : const AppNavigationDrawer(),
      body: SafeArea(
        bottom: false,
        child: TopEdgeFade(
          child: Scrollbar(
            controller: scrollController,
            child: ListView(
              controller: scrollController,
              padding: edgeToEdgeListPadding(
                context,
                horizontal: 0,
                top: 12,
                extraBottom: 96,
              ),
              children: [
                // 1. Modern App Header (Hamburger + Brand Lockup + Bell + Account Avatar) + Greeting
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AppPressable(
                            semanticLabel: 'Abrir menu lateral',
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              HapticFeedback.lightImpact();
                              openAppNavigationDrawer(context);
                            },
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: tokens.borderSubtle),
                                boxShadow: tokens.cardShadow,
                              ),
                              child: Center(
                                child: Icon(
                                  LucideIcons.menu,
                                  size: 21,
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const BrandLogoMark(size: 30),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'SuperRap',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.35,
                                    color: tokens.textPrimary,
                                    height: 1.1,
                                  ),
                                ),
                                Text(
                                  'SMART MARKET',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    letterSpacing: 1.05,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textMuted,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          AppPressable(
                            semanticLabel: alertsCount > 0
                                ? 'Abrir notificações ($alertsCount novas)'
                                : 'Abrir notificações',
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              HapticFeedback.lightImpact();
                              _openNotificationsSheet(context, state);
                            },
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: tokens.borderSubtle),
                                boxShadow: tokens.cardShadow,
                              ),
                              child: Center(
                                child: Badge(
                                  isLabelVisible: alertsCount > 0,
                                  label: Text('$alertsCount'),
                                  backgroundColor: tokens.brandPrimary,
                                  textColor: Colors.white,
                                  child: Icon(
                                    LucideIcons.bell,
                                    size: 20,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          AppPressable(
                            semanticLabel: 'Abrir minha conta',
                            borderRadius: BorderRadius.circular(999),
                            onTap: () {
                              HapticFeedback.lightImpact();
                              context.push('/account');
                            },
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Center(
                                child: CustomerAvatar(
                                  customerName: state.customerName,
                                  photoBase64: state.customerPhotoBase64,
                                  radius: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        header: true,
                        child: Text(
                          'Olá, $firstName',
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Vamos facilitar suas compras?',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 2. Search Bar Pill
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: AppPressable(
                    semanticLabel: 'Buscar produtos, marcas e ofertas',
                    onTap: () => context.push('/search'),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: tokens.borderSubtle),
                        boxShadow: tokens.cardShadow,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.search,
                            size: 20,
                            color: tokens.textMuted,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Buscar produtos, marcas e ofertas...',
                              style: TextStyle(
                                color: tokens.textMuted,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          Icon(
                            LucideIcons.slidersHorizontal,
                            size: 18,
                            color: tokens.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // 2.5 Editorial Home Banner Carousel (Admin-configurable up to 5 slides, every 5s)
                if (state.homeBanners.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: PromoBannerCarousel(
                      slides: state.homeBanners,
                      autoAdvanceSeconds: 5,
                      onSelectSlide: (slide) =>
                          navigateToAppRoute(context, slide.routeTarget),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 2.8 Slow Continuous Department Pill Marquee Carousel ("Ofertas hoje", "Sua próxima", ...)
                SlidingCategoryCarousel<String>(
                  selectedValue: 'ofertas',
                  autoScrollSlow: true,
                  pixelsPerSecond: 24.0,
                  onSelected: (catKey) {
                    if (catKey == 'ofertas') {
                      context.go('/offers');
                    } else if (catKey == 'repor') {
                      context.push('/next-purchase');
                    } else {
                      context.push('/search?cat=$catKey');
                    }
                  },
                  options: [
                    SlidingCarouselOption(
                      value: 'ofertas',
                      label: 'Ofertas hoje',
                      icon: LucideIcons.sparkles,
                      count: offers.length,
                    ),
                    const SlidingCarouselOption(
                      value: 'repor',
                      label: 'Sua próxima',
                      icon: LucideIcons.repeat,
                    ),
                    const SlidingCarouselOption(
                      value: 'hortifruti',
                      label: 'Hortifruti',
                      icon: LucideIcons.apple,
                    ),
                    const SlidingCarouselOption(
                      value: 'acougue',
                      label: 'Açougue',
                      icon: LucideIcons.beef,
                    ),
                    const SlidingCarouselOption(
                      value: 'padaria',
                      label: 'Padaria',
                      icon: LucideIcons.croissant,
                    ),
                    const SlidingCarouselOption(
                      value: 'laticinios',
                      label: 'Laticínios',
                      icon: LucideIcons.milk,
                    ),
                    const SlidingCarouselOption(
                      value: 'mercearia',
                      label: 'Mercearia',
                      icon: LucideIcons.shoppingBasket,
                    ),
                    const SlidingCarouselOption(
                      value: 'bebidas',
                      label: 'Bebidas',
                      icon: LucideIcons.cupSoda,
                    ),
                    const SlidingCarouselOption(
                      value: 'limpeza',
                      label: 'Limpeza',
                      icon: LucideIcons.sprayCan,
                    ),
                    const SlidingCarouselOption(
                      value: 'congelados',
                      label: 'Congelados',
                      icon: LucideIcons.snowflake,
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // 3. Hero Block: "Sua próxima compra" OR Cold Start Welcome
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: showColdStart
                      ? _ColdStartHeroCard(
                          onCreateList: () => context.go('/lists'),
                          onOpenOffers: () => context.go('/offers'),
                        )
                      : _NextPurchaseHeroCard(
                          suggestions: suggestions,
                          onReview: () => context.push('/next-purchase'),
                        ),
                ),

                const SizedBox(height: 24),

                // 3.2 Categorias em Destaque (Auto-Sliding laterally every 5s, Admin-configurable)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Categorias',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/categories'),
                        child: const Text('Ver todas'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                AutoCategoryBannerSlider(
                  categories: state.categories,
                  catalog: state.catalog,
                  autoAdvanceSeconds: 5,
                  onSelectCategory: (cat) =>
                      context.push('/search?cat=${cat.id}'),
                ),

                const SizedBox(height: 24),

                // 3.5. Smart Recommendations ("Completa sua sacola" / Para você)
                if (!showColdStart && smartRecs.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Semantics(
                      header: true,
                      child: Text(
                        state.totalCartItems > 0
                            ? 'Completa sua sacola'
                            : 'Sugestões para você',
                        maxLines: 2,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  HorizontalEdgeFade(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < smartRecs.take(5).length; i++) ...[
                              _SmartRecMiniCard(
                                rec: smartRecs[i],
                                quantityInCart:
                                    state.cartQuantities[smartRecs[i].product.id] ?? 0,
                                onAdd: () {
                                  HapticFeedback.mediumImpact();
                                  notifier.addSuggestedToCart(
                                    smartRecs[i].product.id,
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${smartRecs[i].product.name} adicionado com sua confirmação.',
                                      ),
                                    ),
                                  );
                                },
                                onDismiss: () {
                                  HapticFeedback.selectionClick();
                                  notifier.dismissRecommendation(
                                    smartRecs[i].product.id,
                                  );
                                },
                                onOpenDetail: () => context.push(
                                  '/product/${smartRecs[i].product.id}',
                                ),
                              ),
                              if (i < smartRecs.take(5).length - 1)
                                const SizedBox(width: 12),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // 3.8. Missões Inteligentes de Compra (1 toque para revisar)
                if (missions.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Missões rápidas para sua semana',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  HorizontalEdgeFade(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < missions.length; i++) ...[
                              _SmartMissionCard(
                                mission: missions[i],
                                onTap: () => _openMissionReviewSheet(
                                  context,
                                  ref,
                                  missions[i],
                                ),
                              ),
                              if (i < missions.length - 1)
                                const SizedBox(width: 12),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // 4. Ofertas para você (horizontal scroll reaching viewport edges)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            showColdStart
                                ? 'Ofertas da sua loja'
                                : 'Ofertas para você',
                            maxLines: 2,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => context.go('/offers'),
                        child: const Text('Ver todas'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                HorizontalEdgeFade(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < offers.length; i++) ...[
                            ProductCard(
                              width: 172,
                              product: offers[i],
                              quantityInCart:
                                  state.cartQuantities[offers[i].id] ?? 0,
                              onOpenDetail: () =>
                                  context.push('/product/${offers[i].id}'),
                              onAdd: () => notifier.addToCart(offers[i].id),
                              onDecrement: () =>
                                  notifier.decrementFromCart(offers[i].id),
                            ),
                            if (i < offers.length - 1)
                              const SizedBox(width: 12),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // 5. Compre de novo OR Mais vendidos (Cold start)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            showColdStart
                                ? 'Mais vendidos na região'
                                : 'Compre de novo',
                            maxLines: 2,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => context.push('/buy-again'),
                        child: const Text('Ver todos'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                HorizontalEdgeFade(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0;
                              i <
                                  (showColdStart
                                      ? bestSellers.take(6).length
                                      : habitual.length);
                              i++) ...[
                            ProductCard(
                              width: 172,
                              product: showColdStart
                                  ? bestSellers[i]
                                  : habitual[i],
                              quantityInCart:
                                  state.cartQuantities[
                                    (showColdStart
                                            ? bestSellers[i]
                                            : habitual[i])
                                        .id
                                  ] ??
                                  0,
                              onOpenDetail: () => context.push(
                                '/product/${(showColdStart ? bestSellers[i] : habitual[i]).id}',
                              ),
                              onAdd: () => notifier.addToCart(
                                (showColdStart ? bestSellers[i] : habitual[i])
                                    .id,
                              ),
                              onDecrement: () => notifier.decrementFromCart(
                                (showColdStart ? bestSellers[i] : habitual[i])
                                    .id,
                              ),
                            ),
                            if (i <
                                (showColdStart
                                        ? bestSellers.take(6).length
                                        : habitual.length) -
                                    1)
                              const SizedBox(width: 12),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // 6. Continue de onde parou + Economize cards
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Continue de onde parou',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(height: 10),
                      AppPressable(
                        semanticLabel: state.totalCartItems > 0
                            ? 'Abrir sacola em andamento com ${state.totalCartItems} itens, total ${Formatters.currency(state.cartTotal)}'
                            : 'Abrir lista ${state.lists.first.title} com ${state.lists.first.items.length} itens salvos',
                        onTap: () => state.totalCartItems > 0
                            ? context.go('/cart')
                            : context.go('/lists'),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: tokens.borderSubtle),
                            boxShadow: tokens.cardShadow,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: tokens.brandSoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  state.totalCartItems > 0
                                      ? LucideIcons.shoppingBag
                                      : LucideIcons.listChecks,
                                  color: tokens.brandPrimary,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      state.totalCartItems > 0
                                          ? 'Sacola com ${state.totalCartItems} itens'
                                          : 'Lista: ${state.lists.first.title}',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      state.totalCartItems > 0
                                          ? 'Valor estimado ${Formatters.currency(state.cartTotal)} • Toque para revisar'
                                          : '${state.lists.first.items.length} itens salvos para sua compra',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                LucideIcons.chevronRight,
                                size: 18,
                                color: tokens.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Economize preview
                      AppPressable(
                        semanticLabel: 'Ver economia equivalente',
                        onTap: () => context.push('/smart-savings'),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: tokens.borderSubtle),
                            boxShadow: tokens.cardShadow,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: tokens.warningSoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  LucideIcons.piggyBank,
                                  color: tokens.warning,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Economize com inteligência',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      () {
                                        final a = state.catalog
                                            .where((p) => p.id == 'prod_arroz_a')
                                            .firstOrNull;
                                        final b = state.catalog
                                            .where((p) => p.id == 'prod_arroz_b')
                                            .firstOrNull;
                                        final diff = (a != null && b != null)
                                            ? (a.effectivePrice - b.effectivePrice)
                                                .clamp(0.0, 999.0)
                                            : 4.0;
                                        return 'Alternativa equivalente no Arroz 5 kg: economize ${Formatters.currency(diff)}';
                                      }(),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                LucideIcons.chevronRight,
                                size: 18,
                                color: tokens.textMuted,
                              ),
                            ],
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
      ),
    );
  }
}

class _NextPurchaseHeroCard extends StatelessWidget {
  const _NextPurchaseHeroCard({
    required this.suggestions,
    required this.onReview,
  });

  final List<ReplenishmentSuggestion> suggestions;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final previewItems = suggestions.take(3).toList();
    final estimatedSum = previewItems.fold(
      0.0,
      (sum, s) => sum + s.product.effectivePrice,
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.surface,
            tokens.surface,
            tokens.brandSoft.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(tokens.heroRadius),
        border: Border.all(color: tokens.borderSubtle),
        boxShadow: tokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: tokens.brandSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.sparkles,
                  size: 13,
                  color: tokens.brandPrimary,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    'Baseado no seu histórico de compras',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: tokens.brandPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              'Sua próxima compra',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: tokens.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Alguns produtos podem estar na hora de repor.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.textPrimary.withValues(alpha: 0.8),
            ),
          ),
          if (previewItems.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                for (var i = 0; i < previewItems.length; i++) ...[
                  Expanded(
                    child: Semantics(
                      container: true,
                      excludeSemantics: true,
                      label:
                          '${previewItems[i].product.name}, compra média a cada ${previewItems[i].medianIntervalDays.round()} dias',
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: tokens.canvas,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: tokens.borderSubtle),
                        ),
                        child: Column(
                          children: [
                            AppMediaFrame(
                              assetPath: previewItems[i].product.image,
                              aspectRatio: 1.25,
                              borderRadius: 8,
                              excludeFromSemantics: true,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              previewItems[i].product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '~${previewItems[i].medianIntervalDays.round()}d',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: tokens.textMuted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (i < previewItems.length - 1) const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Valor estimado (${previewItems.length} itens)',
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      Formatters.currency(estimatedSum),
                      style: (theme.textTheme.titleMedium ?? const TextStyle())
                          .copyWith(fontWeight: FontWeight.w700)
                          .tabular,
                    ),
                  ],
                ),
                FilledButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    onReview();
                  },
                  child: const Text('Revisar e adicionar'),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onReview,
                child: const Text('Ver sugestões de reposição'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ColdStartHeroCard extends StatelessWidget {
  const _ColdStartHeroCard({
    required this.onCreateList,
    required this.onOpenOffers,
  });

  final VoidCallback onCreateList;
  final VoidCallback onOpenOffers;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.brandSoft,
        borderRadius: BorderRadius.circular(tokens.heroRadius),
        border: Border.all(
          color: tokens.brandPrimary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sua loja pronta para o primeiro pedido',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Ainda estamos conhecendo sua rotina. Comece montando uma lista rápida ou explorando as ofertas da semana.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.textPrimary.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton(
                onPressed: onCreateList,
                child: const Text('Criar primeira lista'),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(backgroundColor: tokens.surface),
                onPressed: onOpenOffers,
                child: const Text('Ver ofertas'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

void _openMissionReviewSheet(
  BuildContext context,
  WidgetRef ref,
  SmartMissionBundle mission,
) {
  final tokens = context.tokens;
  final theme = Theme.of(context);
  showCraftBottomSheet<void>(
    context: context,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.viewPaddingOf(ctx).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.brandSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  mission.tag,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.brandDeep,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'Est. ${Formatters.currency(mission.totalPrice)}',
                style: theme.textTheme.titleMedium?.tabular,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(mission.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(mission.subtitle, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 14),
          for (final p in mission.products)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: AppMediaFrame(
                      assetPath: p.image,
                      aspectRatio: 1,
                      borderRadius: 10,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: theme.textTheme.titleSmall),
                        Text(
                          p.sizeLabel,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    Formatters.currency(p.effectivePrice),
                    style: theme.textTheme.titleSmall?.tabular,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'Nenhum item entra ou é cobrado sem sua confirmação.',
            style: theme.textTheme.bodySmall?.copyWith(color: tokens.textMuted),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () {
              HapticFeedback.mediumImpact();
              ref.read(appStateProvider.notifier).addMissionToCart(mission);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${mission.products.length} itens de "${mission.title}" adicionados à sacola.',
                  ),
                ),
              );
            },
            icon: const Icon(LucideIcons.checkCheck, size: 18),
            label: Text(
              'Confirmar e adicionar (${mission.products.length} itens)',
            ),
          ),
        ],
      ),
    ),
  );
}

class _SmartRecMiniCard extends StatelessWidget {
  const _SmartRecMiniCard({
    required this.rec,
    required this.quantityInCart,
    required this.onAdd,
    required this.onDismiss,
    required this.onOpenDetail,
  });

  final SmartRecommendation rec;
  final int quantityInCart;
  final VoidCallback onAdd;
  final VoidCallback onDismiss;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final p = rec.product;

    return Container(
      width: 214,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.borderSubtle),
        boxShadow: tokens.cardShadow,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.brandSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        rec.reasonBadge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: tokens.brandDeep,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Dispensar sugestão ${p.name}',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: onDismiss,
                    icon: Icon(
                      LucideIcons.x,
                      size: 16,
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              AppPressable(
                semanticLabel:
                    '${p.name}, ${Formatters.currency(p.effectivePrice)}',
                onTap: onOpenDetail,
                child: Row(
                  children: [
                    SizedBox(
                      width: 58,
                      child: AppMediaFrame(
                        assetPath: p.image,
                        aspectRatio: 1,
                        borderRadius: 12,
                        excludeFromSemantics: true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            Formatters.currency(p.effectivePrice),
                            style: theme.textTheme.titleSmall
                                ?.copyWith(color: tokens.brandDeep)
                                .tabular,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                rec.detailedReason,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(height: 1.3),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: FilledButton(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Text(
                quantityInCart > 0
                    ? 'Na sacola ($quantityInCart) +1'
                    : 'Adicionar',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmartMissionCard extends StatelessWidget {
  const _SmartMissionCard({
    required this.mission,
    required this.onTap,
  });

  final SmartMissionBundle mission;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);

    return AppPressable(
      semanticLabel:
          'Missão ${mission.title}, ${mission.products.length} itens, valor estimado ${Formatters.currency(mission.totalPrice)}',
      onTap: onTap,
      child: Container(
        width: 266,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: tokens.borderSubtle),
          boxShadow: tokens.cardShadow,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.warningSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    mission.tag,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: tokens.warning,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  mission.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  mission.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < mission.products.take(3).length; i++) ...[
                        SizedBox(
                          width: 32,
                          child: AppMediaFrame(
                            assetPath: mission.products[i].image,
                            aspectRatio: 1,
                            borderRadius: 8,
                            excludeFromSemantics: true,
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              Formatters.currency(mission.totalPrice),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.tabular,
                            ),
                            if (mission.totalSavings > 0)
                              Text(
                                'Economia ${Formatters.currency(mission.totalSavings)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.success,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'Revisar ${mission.products.length} itens',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: tokens.brandDeep,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        LucideIcons.chevronRight,
                        size: 16,
                        color: tokens.brandDeep,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
