import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../../core/widgets/product_card.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 10 — Detalhes do Produto (explicabilidade + disponibilidade por loja).
class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _selectedQty = 1;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    final product = state.catalog.firstWhere(
      (p) => p.id == widget.productId,
      orElse: () => state.catalog.first,
    );
    final isFavorite = state.favoriteIds.contains(product.id);
    final complementary = state.catalog
        .where((p) => p.id != product.id && p.isAvailable)
        .take(4)
        .toList();

    final explainText = product.offerReason ??
        (product.isHabitual
            ? 'Você costuma comprar esta marca a cada aproximadamente 30 dias.'
            : 'Disponível na loja ${state.activeStore.name} com preço conferido.');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
        actions: [
          IconButton(
            tooltip: isFavorite
                ? 'Remover dos favoritos'
                : 'Salvar nos favoritos',
            style: IconButton.styleFrom(
              backgroundColor:
                  isFavorite ? tokens.dangerSoft : tokens.surfaceElevated,
            ),
            icon: Icon(
              LucideIcons.heart,
              color: isFavorite ? tokens.danger : tokens.textPrimary,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              notifier.toggleFavorite(product.id);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Scrollbar(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: tokens.borderSubtle),
                      ),
                      child: AppMediaFrame(
                        assetPath: product.image,
                        aspectRatio: 1.15,
                        borderRadius: 16,
                        semanticLabel: '${product.name} ${product.sizeLabel}',
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: product.isAvailable
                                ? tokens.brandSoft
                                : tokens.dangerSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                product.isAvailable
                                    ? LucideIcons.check
                                    : LucideIcons.circleAlert,
                                size: 13,
                                color: product.isAvailable
                                    ? tokens.brandDeep
                                    : tokens.danger,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  product.isAvailable
                                      ? 'Disponível em ${state.activeStore.name}'
                                      : 'Indisponível nesta loja',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: product.isAvailable
                                        ? tokens.brandDeep
                                        : tokens.danger,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          product.name,
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${product.brand} • ${product.sizeLabel}',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.end,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (product.hasActiveOffer)
                                  Text(
                                    Formatters.currency(product.price),
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: tokens.textMuted,
                                      decoration: TextDecoration.lineThrough,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                Text(
                                  Formatters.currency(product.effectivePrice),
                                  style: (theme.textTheme.headlineLarge ??
                                          const TextStyle())
                                      .copyWith(color: tokens.brandDeep)
                                      .tabular,
                                ),
                                Text(
                                  'Preço por medida: ${Formatters.unitPrice(product.effectivePrice, product.unitQuantity, product.unitMeasure)}',
                                  style: theme.textTheme.bodySmall?.tabular,
                                ),
                              ],
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: tokens.borderSubtle),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Diminuir quantidade',
                                    onPressed: _selectedQty > 1
                                        ? () {
                                            HapticFeedback.selectionClick();
                                            setState(() => _selectedQty--);
                                          }
                                        : null,
                                    icon: const Icon(LucideIcons.minus, size: 18),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: Text(
                                      '$_selectedQty',
                                      style: (theme.textTheme.titleMedium ??
                                              const TextStyle())
                                          .tabular,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Aumentar quantidade',
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _selectedQty++);
                                    },
                                    icon: const Icon(LucideIcons.plus, size: 18),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: tokens.brandSoft.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                LucideIcons.sparkles,
                                size: 18,
                                color: tokens.brandDeep,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Por que este produto aparece para você?',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(color: tokens.brandDeep),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      explainText,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (product.equivalenceGroupId != null) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => context.push('/smart-savings'),
                            icon: const Icon(LucideIcons.piggyBank, size: 18),
                            label: const Text('Comparar alternativa equivalente'),
                          ),
                        ],
                        const SizedBox(height: 24),
                        Text(
                          'Você também pode gostar',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                  HorizontalEdgeFade(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < complementary.length; i++) ...[
                              ProductCard(
                                width: 168,
                                product: complementary[i],
                                quantityInCart:
                                    state.cartQuantities[complementary[i].id] ??
                                    0,
                                onOpenDetail: () => context.push(
                                  '/product/${complementary[i].id}',
                                ),
                                onAdd: () =>
                                    notifier.addToCart(complementary[i].id),
                                onDecrement: () => notifier.decrementFromCart(
                                  complementary[i].id,
                                ),
                              ),
                              if (i < complementary.length - 1)
                                const SizedBox(width: 12),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPad + 16),
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(top: BorderSide(color: tokens.borderSubtle)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: product.isAvailable
                    ? () {
                        HapticFeedback.mediumImpact();
                        notifier.addToCart(product.id, qty: _selectedQty);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '$_selectedQty× ${product.name} adicionado à sacola.',
                            ),
                            action: SnackBarAction(
                              label: 'Ver sacola',
                              onPressed: () => context.go('/cart'),
                            ),
                          ),
                        );
                      }
                    : null,
                child: Text(
                  'Adicionar à sacola • ${Formatters.currency(product.effectivePrice * _selectedQty)}',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
