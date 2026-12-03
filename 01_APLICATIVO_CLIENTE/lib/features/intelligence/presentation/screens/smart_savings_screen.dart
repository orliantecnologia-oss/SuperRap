import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 16 — Economize com Inteligência (comparação honesta de equivalentes).
class SmartSavingsScreen extends ConsumerWidget {
  const SmartSavingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);

    final habitual = state.catalog.firstWhere(
      (p) => p.id == 'prod_arroz_a',
      orElse: () => state.catalog.first,
    );
    final alternative = state.catalog.firstWhere(
      (p) => p.id == 'prod_arroz_b',
      orElse: () => state.catalog.last,
    );
    final savings =
        (habitual.effectivePrice - alternative.effectivePrice).clamp(0.0, 999.0);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: const Text('Você pode economizar'),
      ),
      body: ListView(
        padding: edgeToEdgeListPadding(context, horizontal: 20, top: 6),
        children: [
          Text(
            'Encontramos alternativas com melhor custo-benefício.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.brandSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.piggyBank,
                        size: 15,
                        color: tokens.brandDeep,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Você economiza ${Formatters.currency(savings)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: tokens.brandDeep,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Mesma categoria e mesma quantidade.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Habitual brand
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tokens.canvas,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: tokens.borderSubtle),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Seu habitual',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                  const SizedBox(height: 8),
                                  AppMediaFrame(
                                    assetPath: habitual.image,
                                    aspectRatio: 1.0,
                                    borderRadius: 10,
                                    excludeFromSemantics: true,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    habitual.name,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  Text(
                                    habitual.sizeLabel,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      Formatters.currency(
                                        habitual.effectivePrice,
                                      ),
                                      style: (theme.textTheme.titleMedium ??
                                              const TextStyle())
                                          .tabular,
                                    ),
                                    Text(
                                      Formatters.unitPrice(
                                        habitual.effectivePrice,
                                        habitual.unitQuantity,
                                        habitual.unitMeasure,
                                      ),
                                      style: theme.textTheme.bodySmall?.tabular,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Equivalent cheaper brand
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tokens.brandSoft.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: tokens.brandPrimary,
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Alternativa equivalente',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: tokens.brandDeep,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  AppMediaFrame(
                                    assetPath: alternative.image,
                                    aspectRatio: 1.0,
                                    borderRadius: 10,
                                    excludeFromSemantics: true,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    alternative.name,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  Text(
                                    alternative.sizeLabel,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      Formatters.currency(
                                        alternative.effectivePrice,
                                      ),
                                      style: (theme.textTheme.titleMedium ??
                                              const TextStyle())
                                          .copyWith(
                                            color: tokens.brandDeep,
                                            fontWeight: FontWeight.w700,
                                          )
                                          .tabular,
                                    ),
                                    Text(
                                      Formatters.unitPrice(
                                        alternative.effectivePrice,
                                        alternative.unitQuantity,
                                        alternative.unitMeasure,
                                      ),
                                      style: theme.textTheme.bodySmall?.tabular,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      notifier.swapEquivalentInCart(
                        fromProductId: habitual.id,
                        toProductId: alternative.id,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${alternative.name} adicionado à sacola com economia de ${Formatters.currency(savings)}.',
                          ),
                          action: SnackBarAction(
                            label: 'Ver sacola',
                            onPressed: () => context.go('/cart'),
                          ),
                        ),
                      );
                    },
                    child: const Text('Escolher alternativa'),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      notifier.addToCart(habitual.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${habitual.name} mantido na sacola.'),
                        ),
                      );
                    },
                    child: const Text('Manter minha marca habitual'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
