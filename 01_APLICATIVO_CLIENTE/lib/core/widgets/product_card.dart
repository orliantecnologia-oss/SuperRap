import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/auth/domain/app_models.dart';
import '../theme/app_tokens.dart';
import '../utils/formatters.dart';
import 'app_asset_image.dart';
import 'app_pressable.dart';

/// Standard commercial supermarket product card with locked AspectRatio image,
/// tabular pricing, optional offer badge/explanation, and 1-tap add / stepper.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.quantityInCart,
    required this.onOpenDetail,
    required this.onAdd,
    required this.onDecrement,
    this.width,
    this.badgeText,
    this.reasonFootnote,
    this.historicalPriceLabel,
  });

  final GroceryProduct product;
  final int quantityInCart;
  final VoidCallback onOpenDetail;
  final VoidCallback onAdd;
  final VoidCallback onDecrement;
  final double? width;
  final String? badgeText;
  final String? reasonFootnote;
  final String? historicalPriceLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);

    final content = Container(
      width: width,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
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
              AppPressable(
                semanticLabel:
                    'Ver detalhes de ${product.name} ${product.sizeLabel}',
                borderRadius: BorderRadius.circular(14),
                onTap: onOpenDetail,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                  child: Stack(
                    children: [
                      AppMediaFrame(
                        assetPath: product.image,
                        aspectRatio: 1.18,
                        borderRadius: 12,
                        excludeFromSemantics: true,
                      ),
                      if (product.hasActiveOffer)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.brandPrimary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '-${product.discountPercent}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        )
                      else if (badgeText != null)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.brandSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              badgeText!,
                              style: TextStyle(
                                color: tokens.brandDeep,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${product.brand} • ${product.sizeLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                      if (reasonFootnote != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                LucideIcons.sparkles,
                                size: 12,
                                color: tokens.brandDeep,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                reasonFootnote!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 1.25,
                                  fontWeight: FontWeight.w500,
                                  color: tokens.brandDeep,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (product.hasActiveOffer)
                        Semantics(
                          label:
                              'De ${Formatters.currency(product.price)}',
                          excludeSemantics: true,
                          child: Text(
                            Formatters.currency(product.price),
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textMuted,
                              decoration: TextDecoration.lineThrough,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      if (historicalPriceLabel != null)
                        Text(
                          historicalPriceLabel!,
                          style: TextStyle(
                            fontSize: 11,
                            color: tokens.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      Semantics(
                        label: product.hasActiveOffer
                            ? 'Por ${Formatters.currency(product.effectivePrice)}'
                            : Formatters.currency(product.effectivePrice),
                        excludeSemantics: true,
                        child: Text(
                          Formatters.currency(product.effectivePrice),
                          style:
                              (theme.textTheme.titleMedium ??
                                      const TextStyle())
                                  .copyWith(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  )
                                  .tabular,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _QuantityActionPill(
                  quantity: quantityInCart,
                  available: product.isAvailable,
                  productName: product.name,
                  onAdd: onAdd,
                  onDecrement: onDecrement,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return content;
  }
}

class _QuantityActionPill extends StatelessWidget {
  const _QuantityActionPill({
    required this.quantity,
    required this.available,
    required this.productName,
    required this.onAdd,
    required this.onDecrement,
  });

  final int quantity;
  final bool available;
  final String productName;
  final VoidCallback onAdd;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (!available) {
      return Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: tokens.borderSubtle,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'Indisponível',
          style: TextStyle(fontSize: 11.5, color: tokens.textMuted),
        ),
      );
    }

    if (quantity <= 0) {
      return AppPressable(
        onTap: onAdd,
        semanticLabel: 'Adicionar $productName à sacola',
        minSize: const BoxConstraints(minWidth: 48, minHeight: 48),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            color: tokens.brandSolid,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.plus, size: 17, color: Colors.white),
              SizedBox(width: 6),
              Text(
                'Adicionar',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: tokens.brandSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.borderControl),
      ),
      child: Row(
        children: [
          AppPressable(
            onTap: onDecrement,
            semanticLabel: 'Remover uma unidade de $productName',
            minSize: const BoxConstraints(minWidth: 48, minHeight: 48),
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(
                quantity == 1 ? LucideIcons.trash2 : LucideIcons.minus,
                size: 16,
                color: tokens.brandDeep,
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              container: true,
              liveRegion: true,
              label:
                  '$quantity ${quantity == 1 ? 'unidade' : 'unidades'} de $productName na sacola',
              excludeSemantics: true,
              child: Text(
                '$quantity',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: tokens.brandDeep,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          AppPressable(
            onTap: onAdd,
            semanticLabel: 'Adicionar mais uma unidade de $productName',
            minSize: const BoxConstraints(minWidth: 48, minHeight: 48),
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(
                LucideIcons.plus,
                size: 16,
                color: tokens.brandDeep,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
