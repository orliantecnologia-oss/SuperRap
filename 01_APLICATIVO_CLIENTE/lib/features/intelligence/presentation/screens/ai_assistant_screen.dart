import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// Assistente de Compras com IA (Fase 4 / OpenRouter) — nunca inventa preço
/// nem adiciona itens sem confirmação expressa do cliente.
class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
  final _promptController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _promptController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendPrompt([String? preset]) {
    final text = (preset ?? _promptController.text).trim();
    if (text.isEmpty) return;
    _promptController.clear();
    HapticFeedback.lightImpact();
    ref.read(appStateProvider.notifier).askAiAssistant(text);
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 140,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _openOpenRouterConfigSheet() {
    final state = ref.read(appStateProvider);
    final keyController = TextEditingController();
    final modelController = TextEditingController(
      text: state.aiConfig.chatModel,
    );
    showCraftBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.viewInsetsOf(ctx).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Conexão OpenRouter (IA)',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Em produção, as configurações de IA vêm do Painel da Rede. Para testes diretos no aparelho, informe sua chave OpenRouter (armazenada no Keystore/SecureStorage).',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: modelController,
              decoration: const InputDecoration(
                labelText: 'Modelo OpenRouter',
                hintText: 'google/gemini-3.8-flash',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: keyController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Chave API OpenRouter (opcional)',
                hintText: state.hasOpenRouterKey
                    ? 'Chave segura já configurada'
                    : 'sk-or-v1-...',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                final notifier = ref.read(appStateProvider.notifier);
                notifier.updateAiAdminConfig(
                  state.aiConfig.copyWith(
                    chatModel: modelController.text.trim(),
                  ),
                );
                if (keyController.text.trim().isNotEmpty) {
                  await notifier.saveOpenRouterKey(keyController.text.trim());
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Salvar configuração'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      keyController.dispose();
      modelController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;
    final smartById = {
      for (final r in state.smartRecommendations) r.product.id: r,
    };

    const quickPrompts = [
      'Monte um almoço com massa e molho',
      'O que pode acabar primeiro na minha casa?',
      'Sugira trocas para economizar agora',
      'Monte minha lista da semana',
    ];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: const Text('Assistente SuperRap'),
        actions: [
          IconButton(
            tooltip: 'Configurações do assistente',
            icon: const Icon(LucideIcons.settings2),
            onPressed: _openOpenRouterConfigSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: tokens.brandSoft.withValues(alpha: 0.7),
            child: Row(
              children: [
                Icon(
                  LucideIcons.shieldCheck,
                  size: 16,
                  color: tokens.brandDeep,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Preços e estoque reais de ${state.activeStore.name}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.brandDeep,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              itemCount:
                  state.aiMessages.length + (state.isAiLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= state.aiMessages.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: tokens.borderSubtle),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text('Consultando catálogo e histórico...'),
                        ],
                      ),
                    ),
                  );
                }

                final msg = state.aiMessages[index];
                return Align(
                  alignment: msg.isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 330),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: msg.isUser ? tokens.brandDeep : tokens.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: msg.isUser
                          ? null
                          : Border.all(color: tokens.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          msg.text,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: msg.isUser
                                ? Colors.white
                                : tokens.textPrimary,
                            height: 1.45,
                          ),
                        ),
                        if (msg.suggestedProducts.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          for (final prod in msg.suggestedProducts) ...[
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: tokens.canvas,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: tokens.borderSubtle),
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 44,
                                    child: AppMediaFrame(
                                      assetPath: prod.image,
                                      aspectRatio: 1,
                                      borderRadius: 8,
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
                                          prod.name,
                                          style: theme.textTheme.titleSmall,
                                        ),
                                        Text(
                                          '${prod.sizeLabel} • ${Formatters.currency(prod.effectivePrice)}',
                                          style: theme.textTheme.bodySmall
                                              ?.tabular,
                                        ),
                                        if (smartById[prod.id] != null)
                                          Text(
                                            smartById[prod.id]!.reasonBadge,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: tokens.brandDeep,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  FilledButton(
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      notifier.addSuggestedToCart(prod.id);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '${prod.name} adicionado com sua confirmação.',
                                          ),
                                        ),
                                      );
                                    },
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(84, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                    child: const Text(
                                      'Adicionar',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                        if (msg.disclaimer != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            msg.disclaimer!,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          HorizontalEdgeFade(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  for (var idx = 0; idx < quickPrompts.length; idx++) ...[
                    ActionChip(
                      label: Text(
                        quickPrompts[idx],
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () => _sendPrompt(quickPrompts[idx]),
                    ),
                    if (idx < quickPrompts.length - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPad + 12),
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(top: BorderSide(color: tokens.borderSubtle)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promptController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendPrompt(),
                    decoration: const InputDecoration(
                      hintText: 'Pergunte sobre lista, economia ou reposição...',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Enviar mensagem',
                  onPressed: state.isAiLoading ? null : () => _sendPrompt(),
                  style: IconButton.styleFrom(
                    backgroundColor: tokens.brandSolid,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(LucideIcons.sendHorizontal, size: 19),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
