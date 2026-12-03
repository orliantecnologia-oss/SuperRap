import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../../core/widgets/state_triad.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 12 — Compre de Novo (Recompra rápida + seleção múltipla de favoritos).
class BuyAgainScreen extends ConsumerStatefulWidget {
  const BuyAgainScreen({super.key});

  @override
  ConsumerState<BuyAgainScreen> createState() => _BuyAgainScreenState();
}

class _BuyAgainScreenState extends ConsumerState<BuyAgainScreen> {
  final Set<String> _selectedIds = {'prod_cafe_500', 'prod_leite_int'};
  String _selectedCategory = 'all';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    final habitual = state.catalog.where((p) {
      final catOk =
          _selectedCategory == 'all' || p.categoryId == _selectedCategory;
      return p.isHabitual && catOk;
    }).toList();

    final favorites = state.catalog
        .where((p) => state.favoriteIds.contains(p.id) || p.isHabitual)
        .toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: const Text('Compre de novo'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Seus produtos habituais, sempre à mão.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                HorizontalEdgeFade(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Todos'),
                          selected: _selectedCategory == 'all',
                          onSelected: (_) =>
                              setState(() => _selectedCategory = 'all'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Mercearia'),
                          selected: _selectedCategory == 'mercearia',
                          onSelected: (_) =>
                              setState(() => _selectedCategory = 'mercearia'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Laticínios'),
                          selected: _selectedCategory == 'laticinios',
                          onSelected: (_) =>
                              setState(() => _selectedCategory = 'laticinios'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Padaria'),
                          selected: _selectedCategory == 'padaria',
                          onSelected: (_) =>
                              setState(() => _selectedCategory = 'padaria'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Scrollbar(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  Text(
                    'Comprados recentemente',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  if (habitual.isEmpty)
                    AppEmptyState(
                      icon: LucideIcons.packageSearch,
                      title: 'Nenhum item habitual nesta categoria',
                      subtitle:
                          'Mostre todos os corredores para ver seus itens mais comprados.',
                      ctaLabel: 'Ver todos',
                      onCta: () => setState(() => _selectedCategory = 'all'),
                    )
                  else
                    for (final p in habitual) ...[
                      Builder(
                        builder: (context) {
                          final qtyInCart = state.cartQuantities[p.id] ?? 0;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tokens.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: qtyInCart > 0
                                    ? tokens.brandPrimary.withValues(alpha: 0.45)
                                    : tokens.borderSubtle,
                              ),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 62,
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
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.name,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      Text(
                                        '${p.sizeLabel} • Último preço pago: ${Formatters.currency(p.historyLastPaidPrice ?? p.price)}',
                                        style: theme.textTheme.bodySmall?.tabular,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Hoje na loja: ${Formatters.currency(p.effectivePrice)}',
                                        style: (theme.textTheme.titleSmall ??
                                                const TextStyle())
                                            .copyWith(color: tokens.brandDeep)
                                            .tabular,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (qtyInCart > 0)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: tokens.brandSoft,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Diminuir ${p.name}',
                                          constraints: const BoxConstraints(
                                            minWidth: 44,
                                            minHeight: 44,
                                          ),
                                          onPressed: () {
                                            HapticFeedback.selectionClick();
                                            notifier.decrementFromCart(p.id);
                                          },
                                          icon: const Icon(
                                            LucideIcons.minus,
                                            size: 16,
                                          ),
                                        ),
                                        Text(
                                          '$qtyInCart',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: tokens.brandDeep,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Adicionar ${p.name}',
                                          constraints: const BoxConstraints(
                                            minWidth: 44,
                                            minHeight: 44,
                                          ),
                                          onPressed: () {
                                            HapticFeedback.lightImpact();
                                            notifier.addToCart(p.id);
                                          },
                                          icon: const Icon(
                                            LucideIcons.plus,
                                            size: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  IconButton.filledTonal(
                                    tooltip: 'Adicionar ${p.name}',
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      notifier.addToCart(p.id);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '${p.name} adicionado à sacola.',
                                          ),
                                          action: SnackBarAction(
                                            label: 'Ver sacola',
                                            onPressed: () =>
                                                context.go('/cart'),
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(LucideIcons.plus, size: 18),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  const SizedBox(height: 18),
                  Text(
                    'Seus favoritos de compra',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Marque vários itens para montar a cesta em segundos.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  for (final fav in favorites) ...[
                    CheckboxListTile(
                      value: _selectedIds.contains(fav.id),
                      activeColor: tokens.brandDeep,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: tokens.borderSubtle),
                      ),
                      tileColor: tokens.surface,
                      title: Text('${fav.name} (${fav.sizeLabel})'),
                      subtitle: Text(
                        Formatters.currency(fav.effectivePrice),
                        style: const TextStyle(
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      onChanged: (checked) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          if (checked ?? false) {
                            _selectedIds.add(fav.id);
                          } else {
                            _selectedIds.remove(fav.id);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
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
                onPressed: _selectedIds.isEmpty
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        for (final id in _selectedIds) {
                          notifier.addToCart(id);
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${_selectedIds.length} itens adicionados à sacola.',
                            ),
                            action: SnackBarAction(
                              label: 'Ver sacola',
                              onPressed: () => context.go('/cart'),
                            ),
                          ),
                        );
                      },
                child: Text('Adicionar selecionados (${_selectedIds.length})'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
