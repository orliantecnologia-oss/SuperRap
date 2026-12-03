import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/state_triad.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 15 — Minhas Listas (Compartilhamento familiar + converter em carrinho).
class ShoppingListsScreen extends ConsumerStatefulWidget {
  const ShoppingListsScreen({super.key, required this.scrollController});

  final ScrollController scrollController;

  @override
  ConsumerState<ShoppingListsScreen> createState() =>
      _ShoppingListsScreenState();
}

class _ShoppingListsScreenState extends ConsumerState<ShoppingListsScreen> {
  String _activeListId = 'list_semana';
  final ScrollController _listStripCtrl = ScrollController();

  @override
  void dispose() {
    _listStripCtrl.dispose();
    super.dispose();
  }

  void _stepListStrip(double delta) {
    if (!_listStripCtrl.hasClients) return;
    HapticFeedback.selectionClick();
    final max = _listStripCtrl.position.maxScrollExtent;
    final target = (_listStripCtrl.offset + delta).clamp(0.0, max);
    _listStripCtrl.animateTo(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _openCreateListDialog(BuildContext context) {
    final controller = TextEditingController();
    var showError = false;
    FocusManager.instance.primaryFocus?.unfocus();
    showDialog<void>(
      context: context,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (dlgCtx, setDlgState) => AlertDialog(
          title: const Text('Nova lista de compras'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (showError) setDlgState(() => showError = false);
            },
            onSubmitted: (_) {
              final title = controller.text.trim();
              if (title.isEmpty) {
                setDlgState(() => showError = true);
                return;
              }
              final createdId =
                  ref.read(appStateProvider.notifier).createShoppingList(title);
              Navigator.pop(dlgCtx);
              if (createdId != null && mounted) {
                setState(() => _activeListId = createdId);
              }
            },
            decoration: InputDecoration(
              labelText: 'Nome da lista',
              hintText: 'Ex.: Café da manhã ou Fim de mês',
              errorText: showError ? 'Informe um nome para a lista.' : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dlgCtx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final title = controller.text.trim();
                if (title.isEmpty) {
                  setDlgState(() => showError = true);
                  return;
                }
                final createdId = ref
                    .read(appStateProvider.notifier)
                    .createShoppingList(title);
                Navigator.pop(dlgCtx);
                if (createdId != null && mounted) {
                  setState(() => _activeListId = createdId);
                }
              },
              child: const Text('Criar lista'),
            ),
          ],
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);

    final activeList = state.lists.firstWhere(
      (l) => l.id == _activeListId,
      orElse: () => state.lists.first,
    );
    final catalogMap = {for (final p in state.catalog) p.id: p};

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Minhas listas',
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _openCreateListDialog(context),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(124, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    icon: const Icon(LucideIcons.plus, size: 17),
                    label: const Text('Nova lista'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Deslize para alternar entre suas listas (${state.lists.length})',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Listas anteriores',
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: () => _stepListStrip(-188),
                    icon: const Icon(LucideIcons.chevronLeft, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Próximas listas',
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: () => _stepListStrip(188),
                    icon: const Icon(LucideIcons.chevronRight, size: 18),
                  ),
                ],
              ),
            ),
            // Smooth draggable horizontal carousel of Shopping Lists
            HorizontalEdgeFade(
              child: SingleChildScrollView(
                controller: _listStripCtrl,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var idx = 0; idx < state.lists.length; idx++) ...[
                        Builder(
                          builder: (itemCtx) {
                            final list = state.lists[idx];
                            final selected = list.id == activeList.id;
                            final total = list.items.length;
                            final done = list.completedCount;
                            final progress = total == 0 ? 0.0 : done / total;
                            final isLight =
                                tokens.canvas.computeLuminance() > 0.5;
                            final iconData = list.id.contains('casa')
                                ? LucideIcons.house
                                : list.id.contains('churrasco')
                                    ? LucideIcons.flame
                                    : list.id.contains('limpeza')
                                        ? LucideIcons.sprayCan
                                        : LucideIcons.listChecks;

                            return AppPressable(
                              semanticLabel:
                                  'Lista ${list.title}, $done de $total itens marcados',
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Scrollable.ensureVisible(
                                  itemCtx,
                                  duration: const Duration(milliseconds: 260),
                                  curve: Curves.easeOutCubic,
                                  alignment: 0.45,
                                );
                                setState(() => _activeListId = list.id);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                width: 184,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? tokens.brandSolid
                                      : tokens.surface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: !selected && !isLight
                                      ? Border.all(color: tokens.borderSubtle)
                                      : null,
                                  boxShadow:
                                      isLight ? tokens.cardShadow : const [],
                                ),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? Colors.white
                                                    .withValues(alpha: 0.16)
                                                : tokens.brandSoft,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Icon(
                                            iconData,
                                            size: 17,
                                            color: selected
                                                ? Colors.white
                                                : tokens.brandPrimary,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '$done/$total itens',
                                            textAlign: TextAlign.right,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: selected
                                                  ? Colors.white
                                                      .withValues(alpha: 0.88)
                                                  : tokens.textMuted,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      list.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                        color: selected
                                            ? Colors.white
                                            : tokens.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Atualizada ${Formatters.shortDate(list.updatedAt)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: selected
                                                ? Colors.white
                                                    .withValues(alpha: 0.80)
                                                : tokens.textMuted,
                                          )
                                          .tabular,
                                    ),
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 5,
                                        backgroundColor: selected
                                            ? Colors.white
                                                .withValues(alpha: 0.22)
                                            : tokens.surfaceElevated,
                                        valueColor: AlwaysStoppedAnimation(
                                          selected
                                              ? Colors.white
                                              : tokens.brandPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        if (idx < state.lists.length - 1)
                          const SizedBox(width: 10),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Scrollbar(
                controller: widget.scrollController,
                child: ListView(
                  controller: widget.scrollController,
                  padding: edgeToEdgeListPadding(
                    context,
                    horizontal: 20,
                    top: 6,
                    extraBottom: 96,
                  ),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            activeList.title,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            Clipboard.setData(
                              ClipboardData(
                                text:
                                    'https://superrap.app/lista/${activeList.shareCode}',
                              ),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Link da lista "${activeList.title}" copiado para compartilhar com a família.',
                                ),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          icon: const Icon(LucideIcons.share2, size: 16),
                          label: const Text('Compartilhar'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (activeList.items.isEmpty)
                      AppEmptyState(
                        icon: LucideIcons.listPlus,
                        title: 'Lista ainda sem itens',
                        subtitle:
                            'Explore o catálogo ou peça ao Assistente IA para preencher esta lista.',
                        ctaLabel: 'Explorar produtos',
                        onCta: () => context.push('/search'),
                      )
                    else ...[
                      for (final item in activeList.items) ...[
                        Builder(
                          builder: (context) {
                            final product = catalogMap[item.productId];
                            if (product == null) return const SizedBox.shrink();
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: tokens.borderSubtle),
                              ),
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: item.checked,
                                    activeColor: tokens.brandDeep,
                                    onChanged: (_) {
                                      HapticFeedback.selectionClick();
                                      notifier.toggleListItem(
                                        activeList.id,
                                        item.productId,
                                      );
                                    },
                                  ),
                                  SizedBox(
                                    width: 46,
                                    child: AppMediaFrame(
                                      assetPath: product.image,
                                      aspectRatio: 1,
                                      borderRadius: 10,
                                      excludeFromSemantics: true,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${item.quantity}× ${product.name}',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            decoration: item.checked
                                                ? TextDecoration.lineThrough
                                                : null,
                                            color: item.checked
                                                ? tokens.textMuted
                                                : tokens.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          '${product.sizeLabel} • ${Formatters.currency(product.effectivePrice)}',
                                          style:
                                              theme.textTheme.bodySmall?.tabular,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (product.hasActiveOffer)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: tokens.brandSoft,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Em oferta',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: tokens.brandDeep,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          final count =
                              notifier.convertListToCart(activeList.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                count > 0
                                    ? '$count unidades adicionadas à sacola.'
                                    : 'Todos os itens desta lista já estão marcados.',
                              ),
                              action: count > 0
                                  ? SnackBarAction(
                                      label: 'Ir à sacola',
                                      onPressed: () => context.go('/cart'),
                                    )
                                  : null,
                            ),
                          );
                        },
                        icon: const Icon(LucideIcons.shoppingBag, size: 18),
                        label: const Text('Adicionar itens pendentes à sacola'),
                      ),
                    ],
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/assistant'),
                      icon: const Icon(LucideIcons.sparkles, size: 18),
                      label: const Text('Pedir sugestão de lista ao Assistente IA'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
