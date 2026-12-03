import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../../core/widgets/product_card.dart';
import '../../../../core/widgets/promo_banner_carousel.dart';
import '../../../../core/widgets/sliding_category_carousel.dart';
import '../../../../core/widgets/state_triad.dart';
import '../../../auth/domain/app_models.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

enum _OfferTab { all, myBrands, frequent, bestPrice }

/// TELA 11 — Ofertas Personalizadas (sem publicidade invasiva, estoque verificado).
class PersonalizedOffersScreen extends ConsumerStatefulWidget {
  const PersonalizedOffersScreen({super.key, required this.scrollController});

  final ScrollController scrollController;

  @override
  ConsumerState<PersonalizedOffersScreen> createState() =>
      _PersonalizedOffersScreenState();
}

class _PersonalizedOffersScreenState
    extends ConsumerState<PersonalizedOffersScreen> {
  _OfferTab _tab = _OfferTab.all;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);

    final allOffers = state.catalog
        .where((p) => p.hasActiveOffer && p.isAvailable)
        .toList();
    final myBrandsCount = allOffers.where((p) => p.isHabitual).length;
    final frequentCount = allOffers.where((p) => p.isFrequentOffer).length;

    var offers = List<GroceryProduct>.from(allOffers);
    switch (_tab) {
      case _OfferTab.all:
        break;
      case _OfferTab.myBrands:
        offers = offers.where((p) => p.isHabitual).toList();
      case _OfferTab.frequent:
        offers = offers.where((p) => p.isFrequentOffer).toList();
      case _OfferTab.bestPrice:
        offers.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
    }

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final screenW = MediaQuery.sizeOf(context).width;
    final crossCount = screenW >= 780 ? 3 : 2;
    final cardExtent = (376.0 + ((textScale - 1.0) * 200.0)).clamp(376.0, 468.0);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: TopEdgeFade(
          child: Scrollbar(
            controller: widget.scrollController,
            child: ListView(
              controller: widget.scrollController,
              padding: edgeToEdgeListPadding(
                context,
                horizontal: 16,
                top: 12,
                extraBottom: 96,
              ),
              children: [
                Text('Ofertas para você', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Selecionamos oportunidades que combinam com suas compras na loja ${state.activeStore.name}.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                // Admin-configurable multi-slide editorial offers banner (up to 5 slides)
                PromoBannerCarousel(
                  slides: state.offersBanners,
                  compact: true,
                  onSelectSlide: (slide) {
                    if (slide.routeTarget == '/offers') {
                      setState(() => _tab = _OfferTab.bestPrice);
                    } else {
                      navigateToAppRoute(context, slide.routeTarget);
                    }
                  },
                ),
                const SizedBox(height: 16),
                // Sliding category filter carousel (touch + mouse drag)
                SlidingCategoryCarousel<_OfferTab>(
                  padding: EdgeInsets.zero,
                  selectedValue: _tab,
                  onSelected: (next) => setState(() => _tab = next),
                  options: [
                    SlidingCarouselOption(
                      value: _OfferTab.all,
                      label: 'Todas',
                      icon: LucideIcons.layoutGrid,
                      count: allOffers.length,
                    ),
                    SlidingCarouselOption(
                      value: _OfferTab.myBrands,
                      label: 'Minhas marcas',
                      icon: LucideIcons.heart,
                      count: myBrandsCount,
                    ),
                    SlidingCarouselOption(
                      value: _OfferTab.frequent,
                      label: 'Produtos frequentes',
                      icon: LucideIcons.repeat,
                      count: frequentCount,
                    ),
                    SlidingCarouselOption(
                      value: _OfferTab.bestPrice,
                      label: 'Melhor preço',
                      icon: LucideIcons.tag,
                      count: allOffers.length,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (offers.isEmpty)
                  AppEmptyState(
                    icon: LucideIcons.tag,
                    title: 'Nenhuma oferta neste filtro',
                    subtitle:
                        'Veja todas as promoções ativas hoje na loja ${state.activeStore.name}.',
                    ctaLabel: 'Ver todas as ofertas',
                    onCta: () => setState(() => _tab = _OfferTab.all),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: offers.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossCount,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: cardExtent,
                    ),
                    itemBuilder: (context, index) {
                      final item = offers[index];
                      return ProductCard(
                        product: item,
                        quantityInCart: state.cartQuantities[item.id] ?? 0,
                        reasonFootnote: item.offerReason ?? 'Disponível na sua loja.',
                        onOpenDetail: () => context.push('/product/${item.id}'),
                        onAdd: () => notifier.addToCart(item.id),
                        onDecrement: () => notifier.decrementFromCart(item.id),
                      );
                    },
                  ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(LucideIcons.info, size: 15, color: tokens.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Mostramos apenas ofertas vigentes e com estoque disponível na loja selecionada.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
