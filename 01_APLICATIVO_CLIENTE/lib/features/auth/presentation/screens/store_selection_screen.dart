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
import '../controllers/app_state_controller.dart';

/// TELA 05 — Escolher Supermercado (localização opcional + lista de lojas).
class StoreSelectionScreen extends ConsumerStatefulWidget {
  const StoreSelectionScreen({super.key, this.fromSettings = false});

  final bool fromSettings;

  @override
  ConsumerState<StoreSelectionScreen> createState() =>
      _StoreSelectionScreenState();
}

class _StoreSelectionScreenState extends ConsumerState<StoreSelectionScreen> {
  final _searchController = TextEditingController();
  late String _pendingStoreId = ref.read(appStateProvider).selectedStoreId;
  late bool _locationEnabled = ref.read(appStateProvider).prefs.locationEnabled;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final state = ref.watch(appStateProvider);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    final query = _searchController.text.trim().toLowerCase();
    final filtered = state.stores.where((s) {
      if (query.isEmpty) return true;
      return s.name.toLowerCase().contains(query) ||
          s.address.toLowerCase().contains(query) ||
          s.city.toLowerCase().contains(query);
    }).toList();

    if (_locationEnabled) {
      filtered.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Scrollbar(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  Text(
                    'Qual loja você costuma frequentar?',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Assim mostramos ofertas, preços e disponibilidade da loja escolhida.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Buscar supermercado ou endereço',
                      prefixIcon: const Icon(LucideIcons.search, size: 19),
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                              tooltip: 'Limpar busca',
                              icon: const Icon(LucideIcons.x, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _locationEnabled = !_locationEnabled);
                        ref.read(appStateProvider.notifier).updatePrivacyPrefs(
                              state.prefs.copyWith(
                                locationEnabled: _locationEnabled,
                              ),
                            );
                      },
                      icon: Icon(
                        LucideIcons.mapPin,
                        size: 17,
                        color: _locationEnabled
                            ? tokens.brandDeep
                            : tokens.textMuted,
                      ),
                      label: Text(
                        _locationEnabled
                            ? 'Localização ativada (opcional)'
                            : 'Usar minha localização',
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (filtered.isEmpty)
                    AppEmptyState(
                      icon: LucideIcons.store,
                      title: 'Nenhuma loja encontrada',
                      subtitle:
                          'Não encontramos unidades com "$query". Limpe a busca para ver todas as lojas disponíveis.',
                      ctaLabel: 'Limpar busca',
                      onCta: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    ),
                  for (final store in filtered) ...[
                    AppPressable(
                      semanticLabel: 'Selecionar loja ${store.name}',
                      onTap: () => setState(() => _pendingStoreId = store.id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          color: _pendingStoreId == store.id
                              ? tokens.brandSoft.withValues(alpha: 0.45)
                              : tokens.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _pendingStoreId == store.id
                                ? tokens.brandPrimary
                                : tokens.borderSubtle,
                            width: _pendingStoreId == store.id ? 1.8 : 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                              child: Stack(
                                children: [
                                  AppMediaFrame(
                                    assetPath: store.facadeImage,
                                    aspectRatio: 16 / 9,
                                    borderRadius: 12,
                                    excludeFromSemantics: true,
                                  ),
                                  if (_pendingStoreId == store.id)
                                    Positioned(
                                      top: 10,
                                      right: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: tokens.brandSolid,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              LucideIcons.check,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                            SizedBox(width: 4),
                                            Text(
                                              'Selecionada',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          store.name,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                      ),
                                      if (_locationEnabled)
                                        Text(
                                          '${store.distanceKm.toStringAsFixed(1)} km',
                                          style: (theme.textTheme.labelSmall ??
                                                  const TextStyle())
                                              .copyWith(color: tokens.brandDeep)
                                              .tabular,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    store.address,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _CapabilityTag(
                                        label:
                                            'Retirada em ~${store.slaPrepMinutes} min',
                                      ),
                                      if (store.supportsDelivery)
                                        const _CapabilityTag(
                                          label: 'Entrega disponível',
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPad + 20),
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(top: BorderSide(color: tokens.borderSubtle)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  HapticFeedback.mediumImpact();
                  await ref
                      .read(appStateProvider.notifier)
                      .selectStore(_pendingStoreId);
                  if (!context.mounted) return;
                  if (widget.fromSettings) {
                    context.pop();
                  } else {
                    context.go('/initial-privacy');
                  }
                },
                child: const Text('Confirmar minha loja'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CapabilityTag extends StatelessWidget {
  const _CapabilityTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.canvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: tokens.textMuted,
        ),
      ),
    );
  }
}
