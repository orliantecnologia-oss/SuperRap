import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 24 — Privacidade e Segurança (LGPD completo com revogação, exportação e exclusão).
class PrivacySecurityScreen extends ConsumerWidget {
  const PrivacySecurityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);

    void showExportSheet() {
      final exportPayload = const JsonEncoder.withIndent('  ').convert({
        'titular': state.customerName,
        'telefone': state.customerPhone,
        'loja_preferida': state.activeStore.name,
        'consentimentos': {
          'personalizacao': state.prefs.personalizationEnabled,
          'comunicacao_promocional': state.prefs.promotionalCommsEnabled,
          'localizacao': state.prefs.locationEnabled,
          'historico_pdv': state.prefs.pdvHistoryEnabled,
        },
        'pedidos_registrados': state.orders.length,
        'listas_criadas': state.lists.length,
      });

      showCraftBottomSheet<void>(
        context: context,
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Seus dados (Art. 18 LGPD)',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.canvas,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: SelectableText(
                  exportPayload,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: exportPayload));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Resumo dos seus dados copiado.'),
                    ),
                  );
                },
                child: const Text('Copiar JSON dos dados'),
              ),
            ],
          ),
        ),
      );
    }

    void confirmDeleteAccount() {
      showDialog<void>(
        context: context,
        builder: (dlgCtx) => AlertDialog(
          title: const Text('Excluir minha conta?'),
          content: const Text(
            'Esta ação revoga todos os consentimentos e solicita a anonimização/exclusão dos seus dados pessoais vinculados ao app.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dlgCtx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: tokens.danger),
              onPressed: () {
                Navigator.pop(dlgCtx);
                notifier.revokeAllConsents();
                notifier.signOut();
                context.go('/onboarding');
              },
              child: const Text('Solicitar exclusão'),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/account'),
        ),
        title: const Text('Privacidade e segurança'),
      ),
      body: ListView(
        padding: edgeToEdgeListPadding(context, horizontal: 20, top: 6),
        children: [
          Row(
            children: [
              Icon(LucideIcons.shieldCheck, size: 18, color: tokens.brandDeep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Seus dados, suas escolhas.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _PrivacySwitchCard(
            icon: LucideIcons.sparkles,
            title: 'Consentimento para personalização',
            subtitle:
                'Permite sugerir itens na janela de reposição e ofertas relevantes.',
            value: state.prefs.personalizationEnabled,
            onChanged: (v) => notifier.updatePrivacyPrefs(
              state.prefs.copyWith(personalizationEnabled: v),
            ),
          ),
          _PrivacySwitchCard(
            icon: LucideIcons.bellRing,
            title: 'Comunicação promocional',
            subtitle: 'Receber avisos de promoções e campanhas da sua loja.',
            value: state.prefs.promotionalCommsEnabled,
            onChanged: (v) => notifier.updatePrivacyPrefs(
              state.prefs.copyWith(promotionalCommsEnabled: v),
            ),
          ),
          _PrivacySwitchCard(
            icon: LucideIcons.mapPin,
            title: 'Uso da localização',
            subtitle:
                'Opcional: ordena as lojas da rede pela distância aproximada.',
            value: state.prefs.locationEnabled,
            onChanged: (v) => notifier.updatePrivacyPrefs(
              state.prefs.copyWith(locationEnabled: v),
            ),
          ),
          _PrivacySwitchCard(
            icon: LucideIcons.receipt,
            title: 'Histórico e dados de compras (PDV + App)',
            subtitle:
                'Unifica compras identificadas por CPF na loja física para facilitar recompra.',
            value: state.prefs.pdvHistoryEnabled,
            onChanged: (v) => notifier.updatePrivacyPrefs(
              state.prefs.copyWith(pdvHistoryEnabled: v),
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: tokens.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: tokens.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    LucideIcons.userCheck,
                    size: 19,
                    color: tokens.brandDeep,
                  ),
                  title: const Text('Dados pessoais'),
                  subtitle: Text(
                    '${state.customerName} • ${state.customerEmail}',
                  ),
                ),
                Divider(height: 1, color: tokens.borderSubtle),
                ListTile(
                  leading: Icon(
                    LucideIcons.fileText,
                    size: 19,
                    color: tokens.brandDeep,
                  ),
                  title: const Text('Política de privacidade e Termos de uso'),
                  subtitle: const Text(
                    'Linguagem simples, finalidade explícita e segurança em repouso.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () {
              HapticFeedback.mediumImpact();
              notifier.revokeAllConsents();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Todos os consentimentos opcionais foram revogados.'),
                ),
              );
            },
            icon: const Icon(LucideIcons.shieldOff, size: 18),
            label: const Text('Revogar consentimentos'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: showExportSheet,
            icon: const Icon(LucideIcons.download, size: 18),
            label: const Text('Solicitar meus dados'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: confirmDeleteAccount,
            style: OutlinedButton.styleFrom(
              foregroundColor: tokens.danger,
              side: BorderSide(color: tokens.danger.withValues(alpha: 0.45)),
            ),
            icon: const Icon(LucideIcons.trash2, size: 18),
            label: const Text('Excluir minha conta'),
          ),
        ],
      ),
    );
  }
}

class _PrivacySwitchCard extends StatelessWidget {
  const _PrivacySwitchCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: tokens.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(icon, size: 20, color: tokens.brandDeep),
            title: Text(title, style: Theme.of(context).textTheme.titleSmall),
            subtitle: Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            value: value,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v);
            },
          ),
        ),
      ),
    );
  }
}
