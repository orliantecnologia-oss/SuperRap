import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/intelligence/search_matcher.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../../core/widgets/sliding_category_carousel.dart';
import '../../../../core/widgets/state_triad.dart';
import '../../../auth/domain/app_models.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

enum _SearchFilter { all, lowestPrice, bestSellers, onOffer }

/// TELA 08 — Busca Inteligente com tolerância a erro de digitação e sinônimos.
class SmartSearchScreen extends ConsumerStatefulWidget {
  const SmartSearchScreen({
    super.key,
    this.initialQuery = '',
    this.categoryId,
  });

  final String initialQuery;
  final String? categoryId;

  @override
  ConsumerState<SmartSearchScreen> createState() => _SmartSearchScreenState();
}

class _SmartSearchScreenState extends ConsumerState<SmartSearchScreen> {
  late final TextEditingController _queryController = TextEditingController(
    text: widget.categoryId != null ? '' : widget.initialQuery,
  );
  _SearchFilter _filter = _SearchFilter.all;
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.categoryId;
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);

    final query = _queryController.text.trim();
    var results = SmartSearchMatcher.search(state.catalog, query);
    if (_selectedCategory != null) {
      results = results
          .where((p) => p.categoryId == _selectedCategory)
          .toList();
    }

    switch (_filter) {
      case _SearchFilter.all:
        break;
      case _SearchFilter.lowestPrice:
        results = List<GroceryProduct>.from(results)
          ..sort((a, b) => a.effectivePrice.compareTo(b.effectivePrice));
      case _SearchFilter.bestSellers:
        results = List<GroceryProduct>.from(results)
          ..sort((a, b) => a.salesRank.compareTo(b.salesRank));
      case _SearchFilter.onOffer:
        results = results.where((p) => p.hasActiveOffer).toList();
    }

    const suggestions = [
      'Leite sem lactose',
      'Leite desnatado',
      'Leite em pó',
      'Café',
      'Arroz 5 kg',
    ];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _queryController,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Buscar produtos, marcas ou categorias',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              prefixIcon: const Icon(LucideIcons.search, size: 18),
              suffixIcon: query.isNotEmpty || _selectedCategory != null
                  ? IconButton(
                      tooltip: 'Limpar busca',
                      icon: const Icon(LucideIcons.x, size: 18),
                      onPressed: () {
                        _queryController.clear();
                        setState(() => _selectedCategory = null);
                      },
                    )
                  : null,
            ),
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sliding filter carousel (touch + mouse drag)
          SlidingCategoryCarousel<_SearchFilter>(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            selectedValue: _filter,
            onSelected: (next) => setState(() => _filter = next),
            options: const [
              SlidingCarouselOption(
                value: _SearchFilter.all,
                label: 'Todos',
                icon: LucideIcons.layoutGrid,
              ),
              SlidingCarouselOption(
                value: _SearchFilter.lowestPrice,
                label: 'Menor preço',
                icon: LucideIcons.arrowDownNarrowWide,
              ),
              SlidingCarouselOption(
                value: _SearchFilter.bestSellers,
                label: 'Mais vendidos',
                icon: LucideIcons.flame,
              ),
              SlidingCarouselOption(
                value: _SearchFilter.onOffer,
                label: 'Em oferta',
                icon: LucideIcons.tag,
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Related suggestions
          HorizontalEdgeFade(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (var idx = 0; idx < suggestions.length; idx++) ...[
                    ActionChip(
                      label: Text(
                        suggestions[idx],
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _queryController.text = suggestions[idx];
                        setState(() => _selectedCategory = null);
                      },
                    ),
                    if (idx < suggestions.length - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Resultados encontrados (${results.length})',
                  style: theme.textTheme.titleSmall,
                ),
                if (_selectedCategory != null)
                  InputChip(
                    label: Text(
                      state.categories
                          .where((c) => c.id == _selectedCategory)
                          .map((c) => c.name)
                          .firstOrNull ??
                          _selectedCategory!,
                    ),
                    onDeleted: () => setState(() => _selectedCategory = null),
                  ),
              ],
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? AppEmptyState(
                    icon: LucideIcons.searchX,
                    title: query.isEmpty
                        ? 'Nenhum produto encontrado com esses filtros'
                        : 'Nenhum resultado para "$query"',
                    subtitle:
                        'Tente termos mais curtos ou limpe os filtros para ver todo o catálogo da loja.',
                    ctaLabel: 'Limpar filtros',
                    onCta: () {
                      _queryController.clear();
                      setState(() {
                        _selectedCategory = null;
                        _filter = _SearchFilter.all;
                      });
                    },
                  )
                : Scrollbar(
                    child: ListView.separated(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: edgeToEdgeListPadding(context),
                      itemCount: results.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final product = results[index];
                        final qty = state.cartQuantities[product.id] ?? 0;
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () =>
                              context.push('/product/${product.id}'),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tokens.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: tokens.borderSubtle),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 72,
                                  child: AppMediaFrame(
                                    assetPath: product.image,
                                    aspectRatio: 1,
                                    borderRadius: 12,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        product.name,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      Text(
                                        '${product.brand} • ${product.sizeLabel}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 2,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            Formatters.currency(
                                              product.effectivePrice,
                                            ),
                                            style: (theme.textTheme
                                                        .titleMedium ??
                                                    const TextStyle())
                                                .copyWith(
                                                  fontWeight: FontWeight.w700,
                                                )
                                                .tabular,
                                          ),
                                          if (product.hasActiveOffer)
                                            Text(
                                              Formatters.currency(
                                                product.price,
                                              ),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: tokens.textMuted,
                                                decoration:
                                                    TextDecoration.lineThrough,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (!product.isAvailable)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.borderSubtle,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'Indisponível',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                  )
                                else if (qty == 0)
                                  FilledButton(
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      notifier.addToCart(product.id);
                                    },
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(88, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                    child: const Text('Adicionar'),
                                  )
                                else
                                  Container(
                                    decoration: BoxDecoration(
                                      color: tokens.brandSoft,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Diminuir quantidade',
                                          constraints: const BoxConstraints(
                                            minWidth: 44,
                                            minHeight: 44,
                                          ),
                                          onPressed: () =>
                                              notifier.decrementFromCart(
                                            product.id,
                                          ),
                                          icon: const Icon(
                                            LucideIcons.minus,
                                            size: 16,
                                          ),
                                        ),
                                        Text(
                                          '$qty',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: tokens.brandDeep,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Aumentar quantidade',
                                          constraints: const BoxConstraints(
                                            minWidth: 44,
                                            minHeight: 44,
                                          ),
                                          onPressed: () =>
                                              notifier.addToCart(product.id),
                                          icon: const Icon(
                                            LucideIcons.plus,
                                            size: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
