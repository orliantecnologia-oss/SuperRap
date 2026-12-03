import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_asset_image.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/customer_avatar.dart';
import '../../../auth/presentation/controllers/app_state_controller.dart';

/// TELA 22 — Minha Conta (Perfil, Preferências, White-Label Demo e Versão).
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key, required this.scrollController});

  final ScrollController scrollController;

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  String _versionLabel = '3.0.0 (build 1)';

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _versionLabel = '${info.version} (build ${info.buildNumber})';
        });
      }
    } catch (_) {}
  }

  void _openSimpleInfoSheet(String title, String body) {
    showCraftBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 10),
            Text(body, style: Theme.of(ctx).textTheme.bodyMedium),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Fechar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: TopEdgeFade(
          child: Scrollbar(
            controller: widget.scrollController,
            child: ListView(
              controller: widget.scrollController,
              padding: edgeToEdgeListPadding(
                context,
                horizontal: 20,
                top: 12,
                extraBottom: 28,
              ),
              children: [
                Row(
                  children: [
                    if (Navigator.of(context).canPop()) ...[
                      IconButton(
                        tooltip: 'Voltar',
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(LucideIcons.arrowLeft),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(
                        'Minha conta',
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Profile card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      AppPressable(
                        semanticLabel: 'Alterar foto do perfil pela câmera ou galeria',
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => showProfilePhotoPickerSheet(
                          context: context,
                          ref: ref,
                        ),
                        child: CustomerAvatar(
                          customerName: state.customerName,
                          photoBase64: state.customerPhotoBase64,
                          radius: 30,
                          showEditBadge: true,
                          backgroundColor: tokens.brandSoft,
                          foregroundColor: tokens.brandDeep,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.customerName,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              state.customerPhone,
                              style: theme.textTheme.bodySmall?.tabular,
                            ),
                            Text(
                              state.activeStore.name,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: tokens.brandDeep,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                // Main navigation rows
                Material(
                  color: tokens.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: tokens.borderSubtle),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _AccountRow(
                        icon: LucideIcons.camera,
                        label: 'Foto do perfil',
                        trailingText: state.customerPhotoBase64 != null
                            ? 'Foto salva'
                            : 'Câmera ou galeria',
                        onTap: () => showProfilePhotoPickerSheet(
                          context: context,
                          ref: ref,
                        ),
                      ),
                      _AccountDivider(),
                      _AccountRow(
                        icon: LucideIcons.user,
                        label: 'Meus dados',
                        onTap: () => _openSimpleInfoSheet(
                          'Meus dados',
                          'Nome: ${state.customerName}\nTelefone: ${state.customerPhone}\nE-mail: ${state.customerEmail}',
                        ),
                      ),
                      _AccountDivider(),
                      _AccountRow(
                        icon: LucideIcons.store,
                        label: 'Minha loja preferida',
                        subtitle: state.activeStore.name,
                        onTap: () => context.push('/select-store?from=account'),
                      ),
                      _AccountDivider(),
                      _AccountRow(
                        icon: LucideIcons.mapPin,
                        label: 'Endereços',
                        trailingText: '1 salvo',
                        onTap: () => _openSimpleInfoSheet(
                          'Endereços cadastrados',
                          state.deliveryAddress,
                        ),
                      ),
                      _AccountDivider(),
                      _AccountRow(
                        icon: LucideIcons.creditCard,
                        label: 'Formas de pagamento',
                        trailingText: 'Pix e Cartão',
                        onTap: () => _openSimpleInfoSheet(
                          'Formas de pagamento',
                          'Pix na confirmação, cartão via provedor homologado ou pagamento na retirada quando a loja oferecer.',
                        ),
                      ),
                      _AccountDivider(),
                      _AccountRow(
                        icon: LucideIcons.receiptText,
                        label: 'Histórico de compras',
                        onTap: () => context.go('/orders'),
                      ),
                      _AccountDivider(),
                      _AccountRow(
                        icon: LucideIcons.calendarClock,
                        label: 'Minhas programações',
                        onTap: () => context.push('/scheduled-purchases'),
                      ),
                      _AccountDivider(),
                      _AccountRow(
                        icon: LucideIcons.listChecks,
                        label: 'Minhas listas',
                        onTap: () => context.go('/lists'),
                      ),
                      _AccountDivider(),
                      _AccountRow(
                        icon: LucideIcons.bell,
                        label: 'Notificações',
                        onTap: () => context.push('/account/notifications'),
                      ),
                      _AccountDivider(),
                      _AccountRow(
                        icon: LucideIcons.shieldCheck,
                        label: 'Privacidade e segurança',
                        onTap: () => context.push('/account/privacy'),
                      ),
                      _AccountDivider(),
                      _AccountRow(
                        icon: LucideIcons.sparkles,
                        label: 'Assistente SuperRap',
                        onTap: () => context.push('/assistant'),
                      ),
                      _AccountDivider(),
                      _AccountRow(
                        icon: LucideIcons.circleHelp,
                        label: 'Ajuda e suporte',
                        onTap: () => _openSimpleInfoSheet(
                          'Ajuda e suporte',
                          'Atendimento da loja ${state.activeStore.name}: segunda a sábado, 08h às 20h.',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                // Aparência & White-Label Tenant Configurator
                Material(
                  color: tokens.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: tokens.borderSubtle),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Aparência e White-Label (Rede)',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('Sistema'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Claro'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Escuro'),
                          ),
                        ],
                        selected: {state.themeMode},
                        onSelectionChanged: (sel) {
                          HapticFeedback.selectionClick();
                          notifier.setThemeMode(sel.first);
                        },
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Pré-visualizar tema por rede (White-Label):',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: TenantThemeConfig.presets.map((preset) {
                          final selected =
                              preset.tenantId == state.tenantTheme.tenantId;
                          return ChoiceChip(
                            label: Text(preset.brandName),
                            selected: selected,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              notifier.setTenantTheme(preset);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Simular Cold Start (cliente novo)'),
                        subtitle: const Text(
                          'Mostra a Home sem histórico pessoal.',
                        ),
                        value: state.isColdStartPreview,
                        onChanged: (v) {
                          HapticFeedback.selectionClick();
                          notifier.toggleColdStartPreview(v);
                        },
                      ),
                    ],
                  ),
                ),
              ),

                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    notifier.signOut();
                    context.go('/login');
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.danger,
                    side: BorderSide(color: tokens.danger.withValues(alpha: 0.4)),
                  ),
                  icon: const Icon(LucideIcons.logOut, size: 18),
                  label: const Text('Sair da conta'),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    'SuperRap Smart Market • Versão $_versionLabel',
                    style: theme.textTheme.bodySmall?.tabular,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailingText,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? trailingText;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ListTile(
      leading: Icon(icon, size: 20, color: tokens.brandDeep),
      title: Text(label, style: Theme.of(context).textTheme.bodyLarge),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: tokens.textMuted),
            )
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                trailingText!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          const SizedBox(width: 4),
          Icon(LucideIcons.chevronRight, size: 18, color: tokens.textMuted),
        ],
      ),
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
    );
  }
}

class _AccountDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, indent: 52, color: context.tokens.borderSubtle);
}
