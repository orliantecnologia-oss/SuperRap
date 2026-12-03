import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/intelligence/smart_recommendation_engine.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../../core/widgets/state_triad.dart';
import '../../../auth/domain/app_models.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 17 — Carrinho ("Minha sacola").
class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({
    super.key,
    this.embeddedInShell = false,
    this.scrollController,
  });

  final bool embeddedInShell;
  final ScrollController? scrollController;

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  final _couponController = TextEditingController();

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;
    final hasFloatingDock =
        widget.embeddedInShell && MediaQuery.sizeOf(context).width < 600;

    final catalogMap = {for (final p in state.catalog) p.id: p};
    final cartEntries = state.cartQuantities.entries
        .where((e) => e.value > 0 && catalogMap.containsKey(e.key))
        .toList();
    final complements = state.cartCompletionRecommendations;

    (GroceryProduct, GroceryProduct, double)? savingsSwap;
    for (final entry in cartEntries) {
      final curr = catalogMap[entry.key];
      if (curr == null || curr.equivalenceGroupId == null) continue;
      final alts = state.catalog
          .where(
            (p) =>
                p.id != curr.id &&
                p.equivalenceGroupId == curr.equivalenceGroupId &&
                p.isAvailable &&
                p.effectivePrice < curr.effectivePrice,
          )
          .toList()
        ..sort((a, b) => a.effectivePrice.compareTo(b.effectivePrice));
      if (alts.isNotEmpty) {
        final best = alts.first;
        savingsSwap = (
          curr,
          best,
          (curr.effectivePrice - best.effectivePrice) * entry.value,
        );
        break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embeddedInShell,
        leading: widget.embeddedInShell
            ? null
            : IconButton(
                tooltip: 'Voltar',
                icon: const Icon(LucideIcons.arrowLeft),
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go('/home'),
              ),
        title: const Text('Minha sacola'),
      ),
      body: cartEntries.isEmpty
          ? Padding(
              padding: EdgeInsets.only(bottom: hasFloatingDock ? 88 : 0),
              child: AppEmptyState(
                icon: LucideIcons.shoppingBag,
                title: 'Sua sacola está vazia',
                subtitle:
                    'Veja suas sugestões de reposição ou aproveite as ofertas da sua loja.',
                ctaLabel: 'Ver ofertas da loja',
                onCta: () => context.go('/offers'),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: Scrollbar(
                    controller: widget.scrollController,
                    child: ListView(
                      controller: widget.scrollController,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                      children: [
                        for (final entry in cartEntries) ...[
                          Builder(
                            builder: (context) {
                              final p = catalogMap[entry.key]!;
                              final qty = entry.value;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: tokens.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: tokens.borderSubtle,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 68,
                                      child: AppMediaFrame(
                                        assetPath: p.image,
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
                                            p.name,
                                            style: theme.textTheme.titleSmall,
                                          ),
                                          Text(
                                            '${p.sizeLabel} • ${Formatters.currency(p.effectivePrice)}/un',
                                            style: theme.textTheme.bodySmall
                                                ?.tabular,
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 6,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            alignment:
                                                WrapAlignment.spaceBetween,
                                            children: [
                                              Container(
                                                decoration: BoxDecoration(
                                                  color: tokens.brandSoft,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    IconButton(
                                                      tooltip:
                                                          'Diminuir quantidade',
                                                      constraints:
                                                          const BoxConstraints(
                                                        minWidth: 44,
                                                        minHeight: 44,
                                                      ),
                                                      onPressed: () {
                                                        HapticFeedback
                                                            .selectionClick();
                                                        notifier
                                                            .decrementFromCart(
                                                          p.id,
                                                        );
                                                      },
                                                      icon: const Icon(
                                                        LucideIcons.minus,
                                                        size: 16,
                                                      ),
                                                    ),
                                                    Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 4,
                                                      ),
                                                      child: Text(
                                                        '$qty',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontFeatures: [
                                                            FontFeature
                                                                .tabularFigures(),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                    IconButton(
                                                      tooltip:
                                                          'Aumentar quantidade',
                                                      constraints:
                                                          const BoxConstraints(
                                                        minWidth: 44,
                                                        minHeight: 44,
                                                      ),
                                                      onPressed: () {
                                                        HapticFeedback
                                                            .selectionClick();
                                                        notifier.addToCart(p.id);
                                                      },
                                                      icon: const Icon(
                                                        LucideIcons.plus,
                                                        size: 16,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    Formatters.currency(
                                                      p.effectivePrice * qty,
                                                    ),
                                                    style: (theme.textTheme
                                                                .titleSmall ??
                                                            const TextStyle())
                                                        .tabular,
                                                  ),
                                                  IconButton(
                                                    tooltip: 'Remover ${p.name}',
                                                    onPressed: () {
                                                      HapticFeedback
                                                          .mediumImpact();
                                                      notifier.removeFromCart(
                                                        p.id,
                                                      );
                                                      ScaffoldMessenger.of(
                                                        context,
                                                      ).showSnackBar(
                                                        SnackBar(
                                                          content: Text(
                                                            '${p.name} removido da sacola.',
                                                          ),
                                                          action: SnackBarAction(
                                                            label: 'Desfazer',
                                                            onPressed: () =>
                                                                notifier
                                                                    .addToCart(
                                                              p.id,
                                                              qty: qty,
                                                            ),
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                    icon: Icon(
                                                      LucideIcons.trash2,
                                                      size: 17,
                                                      color: tokens.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: 6),
                        if (savingsSwap != null) ...[
                          Builder(
                            builder: (context) {
                              final swap = savingsSwap!;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: tokens.warningSoft,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: tokens.warning.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          LucideIcons.piggyBank,
                                          size: 18,
                                          color: tokens.warning,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Economize ${Formatters.currency(swap.$3)} agora',
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(color: tokens.warning)
                                                .tabular,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Troque ${swap.$1.name} por ${swap.$2.name} (${swap.$2.sizeLabel}) mantendo o mesmo porte.',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 10),
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        HapticFeedback.mediumImpact();
                                        notifier.swapEquivalentInCart(
                                          fromProductId: swap.$1.id,
                                          toProductId: swap.$2.id,
                                        );
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Trocado para ${swap.$2.name} (-${Formatters.currency(swap.$3)}).',
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(
                                        LucideIcons.arrowLeftRight,
                                        size: 16,
                                      ),
                                      label: const Text('Trocar e economizar'),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                        if (complements.isNotEmpty) ...[
                          Text(
                            'Combina com sua sacola',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Itens que combinam com os produtos da sua sacola.',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 10),
                          HorizontalEdgeFade(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    for (var i = 0; i < complements.length; i++) ...[
                                      _CartComplementCard(
                                        rec: complements[i],
                                        onAdd: () {
                                          HapticFeedback.mediumImpact();
                                          notifier.addSuggestedToCart(
                                            complements[i].product.id,
                                          );
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                '${complements[i].product.name} adicionado à sacola.',
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                      if (i < complements.length - 1)
                                        const SizedBox(width: 10),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        // Coupon row
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _couponController,
                                textInputAction: TextInputAction.done,
                                decoration: const InputDecoration(
                                  labelText: 'Adicionar cupom',
                                  hintText: 'Ex.: SUPERRAP10',
                                  prefixIcon: Icon(
                                    LucideIcons.ticketPercent,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton(
                              onPressed: () {
                                FocusManager.instance.primaryFocus?.unfocus();
                                final ok = notifier.applyCoupon(
                                  _couponController.text,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'Cupom SUPERRAP10 (10%) aplicado!'
                                          : 'Cupom inválido. Experimente SUPERRAP10.',
                                    ),
                                  ),
                                );
                              },
                              child: const Text('Aplicar'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        // Modality selector (only show available modes)
                        Text(
                          'Como deseja receber?',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (state.activeStore.supportsPickup)
                              Expanded(
                                child: _ModeTile(
                                  icon: LucideIcons.store,
                                  label: 'Retirar na loja',
                                  subtitle:
                                      '~${state.activeStore.slaPrepMinutes} min',
                                  selected: state.fulfillmentType ==
                                      FulfillmentType.pickup,
                                  onTap: () => notifier.setFulfillmentType(
                                    FulfillmentType.pickup,
                                  ),
                                ),
                              ),
                            if (state.activeStore.supportsPickup &&
                                state.activeStore.supportsDelivery)
                              const SizedBox(width: 10),
                            if (state.activeStore.supportsDelivery)
                              Expanded(
                                child: _ModeTile(
                                  icon: LucideIcons.truck,
                                  label: 'Receber em casa',
                                  subtitle: 'Entrega da loja',
                                  selected: state.fulfillmentType ==
                                      FulfillmentType.delivery,
                                  onTap: () => notifier.setFulfillmentType(
                                    FulfillmentType.delivery,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        // Financial summary
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: tokens.borderSubtle),
                          ),
                          child: Column(
                            children: [
                              _SummaryRow(
                                label: 'Subtotal',
                                value: Formatters.currency(state.cartSubtotal),
                              ),
                              const SizedBox(height: 8),
                              _SummaryRow(
                                label: 'Descontos aplicados',
                                value:
                                    '- ${Formatters.currency(state.cartDiscount)}',
                                valueColor: state.cartDiscount > 0
                                    ? tokens.brandDeep
                                    : null,
                              ),
                              Divider(height: 22, color: tokens.borderSubtle),
                              _SummaryRow(
                                label: 'Valor estimado total',
                                value: Formatters.currency(state.cartTotal),
                                bold: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    bottomPad + (hasFloatingDock ? 94.0 : 16.0),
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    border: Border(top: BorderSide(color: tokens.borderSubtle)),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        context.push('/checkout');
                      },
                      child: const Text('Continuar para finalizar'),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? tokens.brandSoft : tokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? tokens.brandPrimary : tokens.borderSubtle,
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 19,
              color: selected ? tokens.brandDeep : tokens.textMuted,
            ),
            const SizedBox(height: 8),
            Text(label, style: Theme.of(context).textTheme.titleSmall),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: style)),
        const SizedBox(width: 12),
        Text(
          value,
          style: (style ?? const TextStyle())
              .copyWith(
                color: valueColor,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              )
              .tabular,
        ),
      ],
    );
  }
}

class _CartComplementCard extends StatelessWidget {
  const _CartComplementCard({
    required this.rec,
    required this.onAdd,
  });

  final SmartRecommendation rec;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final p = rec.product;

    return Container(
      width: 212,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderSubtle),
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
                  SizedBox(
                    width: 46,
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
                        Text(
                          p.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          Formatters.currency(p.effectivePrice),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(
                                color: tokens.brandDeep,
                                fontWeight: FontWeight.w700,
                              )
                              .tabular,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                rec.reasonBadge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.textMuted,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: OutlinedButton(
              onPressed: onAdd,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text('Adicionar'),
            ),
          ),
        ],
      ),
    );
  }
}
