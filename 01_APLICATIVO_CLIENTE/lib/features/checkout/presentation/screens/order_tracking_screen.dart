import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../auth/domain/app_models.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 20 — Acompanhamento do Pedido (Linha do tempo + Decisão de Substituição).
class OrderTrackingScreen extends ConsumerWidget {
  const OrderTrackingScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);

    final order = state.orders.firstWhere(
      (o) => o.id == orderId,
      orElse: () => state.orders.first,
    );
    final catalogMap = {for (final p in state.catalog) p.id: p};
    final subPrompt = order.substitutionPrompt;
    final unavailableProd = subPrompt != null
        ? catalogMap[subPrompt.unavailableProductId]
        : null;
    final suggestedProd = subPrompt != null
        ? catalogMap[subPrompt.suggestedSubstituteId]
        : null;

    final isSubResolved = subPrompt?.resolved ?? false;
    final steps = [
      ('Pedido recebido', true),
      ('Pagamento aprovado', order.status != OrderStatus.received),
      (
        'Em separação',
        order.status.index >= OrderStatus.picking.index,
      ),
      if (subPrompt != null)
        (
          isSubResolved
              ? 'Substituição definida'
              : 'Substituição aguardando aprovação',
          order.status == OrderStatus.awaitingSubstitutionApproval ||
              isSubResolved ||
              order.status.index >= OrderStatus.readyForPickup.index,
        ),
      (
        order.fulfillmentType == FulfillmentType.pickup
            ? 'Pronto para retirada'
            : 'Saiu para entrega',
        order.status.index >= OrderStatus.readyForPickup.index,
      ),
      ('Entregue', order.status == OrderStatus.delivered),
    ];

    void openChooseOtherSheet() {
      if (subPrompt == null) return;
      showCraftBottomSheet<void>(
        context: context,
        builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Escolha outro substituto',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 12),
                for (final altId in subPrompt.alternativeProductIds)
                  if (catalogMap[altId] != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tokens.canvas,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tokens.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                width: 48,
                                child: AppMediaFrame(
                                  assetPath: catalogMap[altId]!.image,
                                  aspectRatio: 1,
                                  borderRadius: 8,
                                  excludeFromSemantics: true,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      catalogMap[altId]!.name,
                                      style: Theme.of(ctx).textTheme.titleSmall,
                                    ),
                                    Text(
                                      Formatters.currency(
                                        catalogMap[altId]!.effectivePrice,
                                      ),
                                      style: Theme.of(ctx).textTheme.bodySmall
                                          ?.tabular,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Semantics(
                            button: true,
                            label: 'Escolher ${catalogMap[altId]!.name}',
                            excludeSemantics: true,
                            child: FilledButton(
                              onPressed: () {
                                HapticFeedback.mediumImpact();
                                notifier.resolveOrderSubstitution(
                                  orderId: order.id,
                                  decision: 'choose_other',
                                  chosenProductId: altId,
                                );
                                Navigator.pop(ctx);
                              },
                              child: Text(
                                'Escolher ${catalogMap[altId]!.name}',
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
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/orders'),
        ),
        title: const Text('Seu pedido'),
      ),
      body: ListView(
        padding: edgeToEdgeListPadding(context, horizontal: 20, top: 8),
        children: [
          // Header summary + estimated window
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Pedido ${order.orderNumber}',
                      style: theme.textTheme.titleLarge?.tabular,
                    ),
                    Text(
                      Formatters.currency(order.totalAmount),
                      style: (theme.textTheme.titleMedium ?? const TextStyle())
                          .copyWith(color: tokens.brandDeep)
                          .tabular,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Previsão: ${order.scheduledWindow}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),

          // Interactive Substitution Decision Card (Section 10)
          if (subPrompt != null && !subPrompt.resolved && unavailableProd != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tokens.warningSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: tokens.warning.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.triangleAlert,
                        size: 20,
                        color: tokens.warning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Este produto está indisponível.',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Na separação, "${unavailableProd.name}" (${Formatters.currency(unavailableProd.effectivePrice)}) acabou na loja. Sem sua autorização em até 10 min, o item será removido com ajuste de valor.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  if (suggestedProd != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 48,
                            child: AppMediaFrame(
                              assetPath: suggestedProd.image,
                              aspectRatio: 1,
                              borderRadius: 8,
                              excludeFromSemantics: true,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Substituto sugerido: ${suggestedProd.name}',
                                  style: theme.textTheme.titleSmall,
                                ),
                                Text(
                                  () {
                                    final diff = suggestedProd.effectivePrice -
                                        unavailableProd.effectivePrice;
                                    final diffLabel = diff.abs() < 0.01
                                        ? 'mesmo valor'
                                        : diff < 0
                                            ? 'economia de ${Formatters.currency(diff.abs())}'
                                            : '+ ${Formatters.currency(diff)}';
                                    return 'Novo item: ${Formatters.currency(suggestedProd.effectivePrice)} ($diffLabel)';
                                  }(),
                                  style: theme.textTheme.bodySmall?.tabular,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        notifier.resolveOrderSubstitution(
                          orderId: order.id,
                          decision: 'accept_suggested',
                        );
                      },
                      child: const Text('Aceitar substituto'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: tokens.surface,
                          ),
                          onPressed: openChooseOtherSheet,
                          child: const Text(
                            'Escolher outro',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: tokens.surface,
                          ),
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            notifier.resolveOrderSubstitution(
                              orderId: order.id,
                              decision: 'remove',
                            );
                          },
                          child: const Text(
                            'Remover produto',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else if (subPrompt != null && subPrompt.resolved) ...[
            const SizedBox(height: 14),
            Semantics(
              container: true,
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.brandSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        LucideIcons.check,
                        size: 17,
                        color: tokens.brandDeep,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        subPrompt.resolutionLabel ?? 'Escolha registrada.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.brandDeep,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(
              'Andamento do pedido',
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 12),
          // Vertical timeline
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              children: [
                for (var i = 0; i < steps.length; i++) ...[
                  Semantics(
                    container: true,
                    excludeSemantics: true,
                    label:
                        '${steps[i].$1}: ${steps[i].$2 ? 'Concluído' : 'Pendente'}',
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: steps[i].$2
                                    ? theme.colorScheme.primary
                                    : tokens.borderSubtle,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                steps[i].$2
                                    ? LucideIcons.check
                                    : LucideIcons.circleDot,
                                size: 13,
                                color: steps[i].$2
                                    ? theme.colorScheme.onPrimary
                                    : tokens.textMuted,
                              ),
                            ),
                            if (i < steps.length - 1)
                              Container(
                                width: 2,
                                height: 24,
                                color: steps[i].$2
                                    ? theme.colorScheme.primary.withValues(
                                        alpha: 0.4,
                                      )
                                    : tokens.borderSubtle,
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2, bottom: 8),
                            child: Text(
                              steps[i].$1,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: steps[i].$2
                                    ? tokens.textPrimary
                                    : tokens.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text('Resumo dos itens', style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: 10),
          for (final item in order.items) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: AppMediaFrame(
                      assetPath: item.image,
                      aspectRatio: 1,
                      borderRadius: 10,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.quantity}× ${item.name}',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(item.sizeLabel, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  Text(
                    item.unavailable
                        ? 'Indisponível'
                        : Formatters.currency(item.unitPrice * item.quantity),
                    style: (theme.textTheme.titleSmall ?? const TextStyle())
                        .copyWith(
                          color: item.unavailable ? tokens.warning : null,
                        )
                        .tabular,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
