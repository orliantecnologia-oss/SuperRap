import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../../core/widgets/sliding_category_carousel.dart';
import '../../../../core/widgets/state_triad.dart';
import '../../../auth/domain/app_models.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

enum _HistoryFilter { all, inProgress, recent, completed, cancelled }

/// TELA 21 — Histórico de Compras (App + PDV unificado + Comprar novamente).
class PurchaseHistoryScreen extends ConsumerStatefulWidget {
  const PurchaseHistoryScreen({super.key, required this.scrollController});

  final ScrollController scrollController;

  @override
  ConsumerState<PurchaseHistoryScreen> createState() =>
      _PurchaseHistoryScreenState();
}

class _PurchaseHistoryScreenState extends ConsumerState<PurchaseHistoryScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);

    final allOrders = state.orders;
    final inProgressCount = allOrders
        .where(
          (o) =>
              o.status != OrderStatus.delivered &&
              o.status != OrderStatus.cancelled,
        )
        .length;
    final recentCount = allOrders
        .where((o) => DateTime.now().difference(o.createdAt).inDays <= 14)
        .length;
    final completedCount =
        allOrders.where((o) => o.status == OrderStatus.delivered).length;
    final cancelledCount =
        allOrders.where((o) => o.status == OrderStatus.cancelled).length;

    final filtered = allOrders.where((o) {
      switch (_filter) {
        case _HistoryFilter.all:
          return true;
        case _HistoryFilter.inProgress:
          return o.status != OrderStatus.delivered &&
              o.status != OrderStatus.cancelled;
        case _HistoryFilter.recent:
          return DateTime.now().difference(o.createdAt).inDays <= 14;
        case _HistoryFilter.completed:
          return o.status == OrderStatus.delivered;
        case _HistoryFilter.cancelled:
          return o.status == OrderStatus.cancelled;
      }
    }).toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
              child: Text(
                'Minhas compras',
                style: theme.textTheme.headlineMedium,
              ),
            ),
            SlidingCategoryCarousel<_HistoryFilter>(
              selectedValue: _filter,
              onSelected: (next) => setState(() => _filter = next),
              options: [
                SlidingCarouselOption(
                  value: _HistoryFilter.all,
                  label: 'Todas',
                  icon: LucideIcons.receiptText,
                  count: allOrders.length,
                ),
                SlidingCarouselOption(
                  value: _HistoryFilter.inProgress,
                  label: 'Em andamento',
                  icon: LucideIcons.clock3,
                  count: inProgressCount,
                ),
                SlidingCarouselOption(
                  value: _HistoryFilter.recent,
                  label: 'Recentes',
                  icon: LucideIcons.sparkles,
                  count: recentCount,
                ),
                SlidingCarouselOption(
                  value: _HistoryFilter.completed,
                  label: 'Concluídas',
                  icon: LucideIcons.checkCheck,
                  count: completedCount,
                ),
                SlidingCarouselOption(
                  value: _HistoryFilter.cancelled,
                  label: 'Canceladas',
                  icon: LucideIcons.ban,
                  count: cancelledCount,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: filtered.isEmpty
                  ? AppEmptyState(
                      icon: LucideIcons.receiptText,
                      title: 'Nenhum pedido neste filtro',
                      subtitle:
                          'Alterne o filtro acima para visualizar suas compras no app ou na loja física.',
                      ctaLabel: 'Ver todas',
                      onCta: () => setState(() => _filter = _HistoryFilter.all),
                    )
                  : Scrollbar(
                      controller: widget.scrollController,
                      child: ListView.separated(
                        controller: widget.scrollController,
                        padding: edgeToEdgeListPadding(
                          context,
                          horizontal: 20,
                          top: 12,
                          extraBottom: 96,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final order = filtered[index];
                          final isPendingSub = order.status ==
                              OrderStatus.awaitingSubstitutionApproval;
                          final isDelivered =
                              order.status == OrderStatus.delivered;
                          final badgeColor = isPendingSub
                              ? tokens.warning
                              : (isDelivered
                                  ? tokens.brandDeep
                                  : tokens.brandPrimary);
                          final badgeBg = isPendingSub
                              ? tokens.warningSoft
                              : tokens.brandSoft;
                          final statusLabel = switch (order.status) {
                            OrderStatus.awaitingSubstitutionApproval =>
                              'Aguardando aprovação',
                            OrderStatus.delivered => 'Concluída',
                            OrderStatus.cancelled => 'Cancelada',
                            OrderStatus.paymentApproved => 'Preparando pedido',
                            _ => 'Em andamento',
                          };

                          final isLight =
                              tokens.canvas.computeLuminance() > 0.5;
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: tokens.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: isLight
                                  ? null
                                  : Border.all(color: tokens.borderSubtle),
                              boxShadow:
                                  isLight ? tokens.cardShadow : const [],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          order.channel == 'pdv'
                                              ? LucideIcons.store
                                              : LucideIcons.smartphone,
                                          size: 15,
                                          color: tokens.brandPrimary,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            '${order.orderNumber} • ${order.channel == "pdv" ? "Loja física (PDV)" : "App"}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleSmall
                                                ?.tabular,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: badgeBg,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isPendingSub
                                                ? LucideIcons.triangleAlert
                                                : LucideIcons.check,
                                            size: 12,
                                            color: badgeColor,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            statusLabel,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: badgeColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${Formatters.dateTimeShort(order.createdAt)} • ${order.totalUnits} itens',
                                  style: theme.textTheme.bodySmall?.tabular,
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    for (final item
                                        in order.items.take(4)) ...[
                                      SizedBox(
                                        width: 38,
                                        child: AppMediaFrame(
                                          assetPath: item.image,
                                          aspectRatio: 1,
                                          borderRadius: 9,
                                          excludeFromSemantics: true,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    if (order.items.length > 4)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: tokens.surfaceElevated,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '+${order.items.length - 4}',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: tokens.textMuted,
                                          ),
                                        ),
                                      ),
                                    const Spacer(),
                                    Text(
                                      Formatters.currency(order.totalAmount),
                                      style: (theme.textTheme.titleMedium ??
                                              const TextStyle())
                                          .copyWith(fontWeight: FontWeight.w700)
                                          .tabular,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                LayoutBuilder(
                                  builder: (context, btnConstraints) {
                                    final compactButtons =
                                        btnConstraints.maxWidth < 310 ||
                                        MediaQuery.textScalerOf(context)
                                                .scale(1.0) >
                                            1.2;
                                    if (compactButtons) {
                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          FilledButton(
                                            onPressed: () => context
                                                .push('/orders/${order.id}'),
                                            style: FilledButton.styleFrom(
                                              minimumSize: const Size(0, 48),
                                            ),
                                            child: const Text('Ver detalhes'),
                                          ),
                                          const SizedBox(height: 8),
                                          OutlinedButton(
                                            onPressed: () {
                                              HapticFeedback.lightImpact();
                                              notifier
                                                  .repeatOrderToCart(order);
                                              context.go('/cart');
                                            },
                                            style: OutlinedButton.styleFrom(
                                              minimumSize: const Size(0, 48),
                                            ),
                                            child:
                                                const Text('Comprar novamente'),
                                          ),
                                        ],
                                      );
                                    }
                                    return Row(
                                      children: [
                                        Expanded(
                                          child: FilledButton(
                                            onPressed: () => context
                                                .push('/orders/${order.id}'),
                                            style: FilledButton.styleFrom(
                                              minimumSize: const Size(0, 48),
                                            ),
                                            child: const Text('Ver detalhes'),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () {
                                              HapticFeedback.lightImpact();
                                              notifier
                                                  .repeatOrderToCart(order);
                                              context.go('/cart');
                                            },
                                            style: OutlinedButton.styleFrom(
                                              minimumSize: const Size(0, 48),
                                            ),
                                            child:
                                                const Text('Comprar novamente'),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
