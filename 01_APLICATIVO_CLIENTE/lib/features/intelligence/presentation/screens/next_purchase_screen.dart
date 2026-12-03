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
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 13 — Sua Próxima Compra (Motor de Reposição Explicável).
class NextPurchaseScreen extends ConsumerWidget {
  const NextPurchaseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final suggestions = state.replenishmentSuggestions;
    final smartById = {
      for (final r in state.smartRecommendations) r.product.id: r,
    };
    final paceItems = state.pantryPaceItems.take(4).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: const Text('Sua próxima compra'),
        actions: [
          IconButton(
            tooltip: 'Assistente SuperRap',
            icon: const Icon(LucideIcons.sparkles),
            onPressed: () => context.push('/assistant'),
          ),
        ],
      ),
      body: ListView(
        padding: edgeToEdgeListPadding(context, horizontal: 20, top: 6),
        children: [
          Text(
            'Sugestões baseadas no ritmo das suas compras — nenhum item entra na sacola sem sua confirmação.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          if (state.prefs.personalizationEnabled && paceItems.isNotEmpty) ...[
            Semantics(
              header: true,
              child: Text(
                'Ritmo estimado da sua despensa',
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Previsão aproximada conforme seus últimos pedidos.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: tokens.borderSubtle),
                boxShadow: tokens.cardShadow,
              ),
              child: Column(
                children: [
                  for (var i = 0; i < paceItems.length; i++) ...[
                    _PantryPaceRow(item: paceItems[i]),
                    if (i < paceItems.length - 1) const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Pode estar na hora de repor',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              TextButton.icon(
                onPressed: () => context.push('/scheduled-purchases'),
                icon: const Icon(LucideIcons.calendarClock, size: 16),
                label: const Text('Programar'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!state.prefs.personalizationEnabled)
            AppEmptyState(
              icon: LucideIcons.shield,
              title: 'Personalização desativada',
              subtitle:
                  'Ative a personalização de compras em Privacidade para ver lembretes baseados no seu histórico.',
              ctaLabel: 'Ir para Privacidade',
              onCta: () => context.push('/account/privacy'),
            )
          else if (suggestions.isEmpty)
            AppEmptyState(
              icon: LucideIcons.checkCheck,
              title: 'Tudo revisado por aqui',
              subtitle:
                  'Você já adicionou ou adiou todas as sugestões desta janela de reposição.',
              ctaLabel: 'Explorar ofertas da loja',
              onCta: () => context.go('/offers'),
            )
          else
            for (final s in suggestions) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 72,
                          child: AppMediaFrame(
                            assetPath: s.product.image,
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
                                  '${s.confidenceLabel} • ${Formatters.relativeDaysLabel(s.medianIntervalDays.round())}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.brandDeep,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${s.product.name} • ${s.product.sizeLabel}',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                Formatters.currency(s.product.effectivePrice),
                                style: (theme.textTheme.titleSmall ??
                                        const TextStyle())
                                    .copyWith(color: tokens.brandDeep)
                                    .tabular,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Você costuma comprar este produto nesse intervalo (${s.purchaseCount} compras).',
                      style: theme.textTheme.bodySmall,
                    ),
                    if (smartById[s.product.id] != null) ...[
                      const SizedBox(height: 8),
                      _SmartSignalBreakdownRow(rec: smartById[s.product.id]!),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilledButton(
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            notifier.addSuggestedToCart(s.product.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${s.product.name} adicionado à sacola.',
                                ),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(116, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                          ),
                          child: const Text('Adicionar'),
                        ),
                        OutlinedButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            notifier.markStillHave(s.product.id);
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(96, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          child: const Text('Ainda tenho'),
                        ),
                        OutlinedButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            notifier.postponeSuggestion(s.product.id);
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(74, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          child: const Text('Adiar'),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          notifier.muteSuggestion(s.product.id);
                        },
                        child: Text(
                          'Parar sugestões deste item',
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted,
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
    );
  }
}

class _PantryPaceRow extends StatelessWidget {
  const _PantryPaceRow({required this.item});

  final PantryPaceItem item;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final isDue = item.estimatedDaysLeft <= 1;
    final fillColor = isDue ? tokens.brandPrimary : tokens.success;
    final normProgress = item.cycleProgress.clamp(0.05, 1.0);

    return Row(
      children: [
        SizedBox(
          width: 40,
          child: AppMediaFrame(
            assetPath: item.product.image,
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
                item.product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                item.paceStatusLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isDue ? tokens.brandDeep : tokens.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 6),
              Semantics(
                label:
                    '${item.product.name}: ${item.paceStatusLabel}, ciclo estimado de ${item.medianDays} dias',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: normProgress,
                    minHeight: 7,
                    backgroundColor: tokens.surfaceElevated,
                    valueColor: AlwaysStoppedAnimation<Color>(fillColor),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SmartSignalBreakdownRow extends StatelessWidget {
  const _SmartSignalBreakdownRow({required this.rec});

  final SmartRecommendation rec;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final urg = rec.signalBreakdown['urgencia'] ?? 0;
    final aff = rec.signalBreakdown['afinidade'] ?? 0;
    final eco = rec.signalBreakdown['economia'] ?? 0;

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _SignalPill(
          label: rec.reasonBadge,
          bg: tokens.brandSoft,
          fg: tokens.brandDeep,
        ),
        if (urg >= 70)
          _SignalPill(
            label: 'Prioridade alta',
            bg: tokens.surfaceElevated,
            fg: tokens.textPrimary,
          ),
        if (aff >= 60)
          _SignalPill(
            label: 'Combina com sua cesta',
            bg: tokens.surfaceElevated,
            fg: tokens.textPrimary,
          ),
        if (eco > 0)
          _SignalPill(
            label: 'Em oferta hoje',
            bg: tokens.successSoft,
            fg: tokens.success,
          ),
      ],
    );
  }
}

class _SignalPill extends StatelessWidget {
  const _SignalPill({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
