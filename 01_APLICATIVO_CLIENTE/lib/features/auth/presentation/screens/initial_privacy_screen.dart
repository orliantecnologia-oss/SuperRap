import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../controllers/app_state_controller.dart';

/// TELA 06 — Preferências e Privacidade Inicial (LGPD).
/// Dois consentimentos independentes, ambos inicialmente desligados (false).
class InitialPrivacyScreen extends ConsumerStatefulWidget {
  const InitialPrivacyScreen({super.key});

  @override
  ConsumerState<InitialPrivacyScreen> createState() =>
      _InitialPrivacyScreenState();
}

class _InitialPrivacyScreenState extends ConsumerState<InitialPrivacyScreen> {
  // Explicitly OFF initially per Documento Mestre v3.0 & Tela 06 Prompt
  bool _personalization = false;
  bool _promotional = false;

  void _openPolicySheet() {
    showCraftBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Política de Privacidade (LGPD)',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(
              '1. Finalidade clara: seus hábitos de compra só geram sugestões quando você autoriza a personalização.\n'
              '2. Consentimentos separados: receber ofertas promocionais nunca é obrigatório para usar listas, catálogo ou checkout.\n'
              '3. Controle total: você pode exportar ou excluir seus dados a qualquer momento em Conta > Privacidade.',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(height: 1.55),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Entendi'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go('/select-store'),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tokens.brandSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    LucideIcons.lockKeyhole,
                    size: 24,
                    color: tokens.brandDeep,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Você decide como quer aproveitar.',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Personalize sua experiência de compras.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                _ConsentBlockCard(
                  icon: LucideIcons.sparkles,
                  title: 'Personalização de compras',
                  description:
                      'Permitir sugestões baseadas nos meus hábitos de compra.',
                  value: _personalization,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _personalization = v);
                  },
                ),
                const SizedBox(height: 14),
                _ConsentBlockCard(
                  icon: LucideIcons.bellRing,
                  title: 'Comunicação promocional',
                  description:
                      'Quero receber ofertas e novidades da minha loja.',
                  value: _promotional,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _promotional = v);
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  'Seus dados são tratados conforme a LGPD (Lei nº 13.709/2018). Você pode alterar suas escolhas quando quiser.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _openPolicySheet,
                    child: const Text('Conheça nossa política de privacidade'),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(24, 12, 24, bottomPad + 20),
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(top: BorderSide(color: tokens.borderSubtle)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  HapticFeedback.mediumImpact();
                  final current = ref.read(appStateProvider).prefs;
                  await ref.read(appStateProvider.notifier).updatePrivacyPrefs(
                        current.copyWith(
                          personalizationEnabled: _personalization,
                          promotionalCommsEnabled: _promotional,
                        ),
                      );
                  if (!context.mounted) return;
                  context.go('/home');
                },
                child: const Text('Continuar'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsentBlockCard extends StatelessWidget {
  const _ConsentBlockCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Material(
      color: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: value ? tokens.brandPrimary : tokens.borderSubtle,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          secondary: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tokens.brandSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: tokens.brandDeep),
          ),
          title: Text(title, style: theme.textTheme.titleSmall),
          subtitle: Text(description, style: theme.textTheme.bodyMedium),
          value: value,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
