import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 09 — Categorias (Grade de 2 colunas com fotografias individuais).
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final screenW = MediaQuery.sizeOf(context).width;
    final crossCount = screenW >= 780 ? 3 : 2;
    final tileExtent = (168.0 + ((textScale - 1.0) * 56.0)).clamp(168.0, 212.0);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: const Text('Explore nossos produtos'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: AppPressable(
              semanticLabel: 'Buscar produtos por nome ou categoria',
              onTap: () => context.push('/search'),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.search, size: 18, color: tokens.textMuted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Buscar produtos, marcas e ofertas...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: tokens.textMuted, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Scrollbar(
              child: GridView.builder(
                padding: edgeToEdgeListPadding(context, horizontal: 16, top: 4),
                itemCount: state.categories.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossCount,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: tileExtent,
                ),
                itemBuilder: (context, index) {
                  final cat = state.categories[index];
                  return AppPressable(
                    semanticLabel: 'Abrir categoria ${cat.name}',
                    onTap: () => context.push('/search?cat=${cat.id}'),
                    child: Container(
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: tokens.borderSubtle),
                      ),
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppMediaFrame(
                              assetPath: cat.image,
                              aspectRatio: 1.45,
                              borderRadius: 12,
                              excludeFromSemantics: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            cat.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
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
