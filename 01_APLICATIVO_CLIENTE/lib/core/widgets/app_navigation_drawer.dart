import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/auth/domain/app_models.dart';
import '../../features/auth/presentation/controllers/app_state_controller.dart';
import '../theme/app_tokens.dart';
import 'app_pressable.dart';
import 'brand_logo_mark.dart';
import 'customer_avatar.dart';

/// Opens the outermost drawer-enabled [Scaffold] (the consumer shell drawer
/// in live navigation, or the local screen drawer in isolated tests).
void openAppNavigationDrawer(BuildContext context) {
  ScaffoldState? outermostWithDrawer;
  context.visitAncestorElements((element) {
    if (element is StatefulElement && element.state is ScaffoldState) {
      final candidate = element.state as ScaffoldState;
      if (candidate.hasDrawer) {
        outermostWithDrawer = candidate;
      }
    }
    return true;
  });
  if (outermostWithDrawer != null) {
    outermostWithDrawer!.openDrawer();
  } else {
    Scaffold.maybeOf(context)?.openDrawer();
  }
}

/// Modern side navigation drawer replacing cluttered header pills with an
/// organized hierarchy: user profile, active store switcher, SuperRap IA
/// shortcuts, departments, orders, and theme/LGPD preferences.
class AppNavigationDrawer extends ConsumerWidget {
  const AppNavigationDrawer({super.key});

  void _navigateShell(BuildContext context, String route) {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
    context.go(route);
  }

  void _navigatePush(BuildContext context, String route) {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
    context.push(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final drawerWidth = (MediaQuery.sizeOf(context).width * 0.84).clamp(
      284.0,
      344.0,
    );
    final pendingOrdersCount = state.orders
        .where((o) => o.status == OrderStatus.awaitingSubstitutionApproval)
        .length;

    return Drawer(
      width: drawerWidth,
      backgroundColor: tokens.canvas,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 24),
          children: [
            // Top Brand Bar + Close button
            Row(
              children: [
                const BrandLogoMark(size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SuperRap',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        'SMART MARKET',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                          color: tokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Fechar menu lateral',
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(context).pop();
                  },
                  icon: Icon(
                    LucideIcons.x,
                    size: 20,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Customer Identity Card
            AppPressable(
              semanticLabel: 'Abrir perfil de ${state.customerName}',
              borderRadius: BorderRadius.circular(18),
              onTap: () => _navigatePush(context, '/account'),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: tokens.borderSubtle),
                  boxShadow: tokens.cardShadow,
                ),
                child: Row(
                  children: [
                    CustomerAvatar(
                      customerName: state.customerName,
                      photoBase64: state.customerPhotoBase64,
                      radius: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.customerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.customerEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 16,
                      color: tokens.textMuted,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Active Store Switcher Card (moved neatly from header)
            AppPressable(
              semanticLabel: 'Trocar loja selecionada: ${state.activeStore.name}',
              borderRadius: BorderRadius.circular(16),
              onTap: () => _navigatePush(context, '/select-store?from=home'),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: tokens.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: tokens.brandSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        LucideIcons.mapPin,
                        size: 17,
                        color: tokens.brandPrimary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Loja selecionada',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: tokens.textMuted,
                            ),
                          ),
                          Text(
                            state.activeStore.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.brandSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Trocar',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: tokens.brandDeep,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            const _DrawerSectionTitle('INTELIGÊNCIA SUPERRAP'),
            const SizedBox(height: 6),
            _DrawerNavTile(
              icon: LucideIcons.sparkles,
              label: 'Assistente de compras IA',
              badgeText: '24h',
              highlight: true,
              onTap: () => _navigatePush(context, '/assistant'),
            ),
            _DrawerNavTile(
              icon: LucideIcons.repeat,
              label: 'Sua próxima compra',
              onTap: () => _navigatePush(context, '/next-purchase'),
            ),
            _DrawerNavTile(
              icon: LucideIcons.piggyBank,
              label: 'Economia inteligente',
              onTap: () => _navigatePush(context, '/smart-savings'),
            ),
            _DrawerNavTile(
              icon: LucideIcons.calendarClock,
              label: 'Compras programadas',
              onTap: () => _navigatePush(context, '/scheduled-purchases'),
            ),

            const SizedBox(height: 14),
            const _DrawerSectionTitle('MERCADO & PEDIDOS'),
            const SizedBox(height: 6),
            _DrawerNavTile(
              icon: LucideIcons.house,
              label: 'Início',
              onTap: () => _navigateShell(context, '/home'),
            ),
            _DrawerNavTile(
              icon: LucideIcons.layoutGrid,
              label: 'Explorar categorias',
              onTap: () => _navigatePush(context, '/categories'),
            ),
            _DrawerNavTile(
              icon: LucideIcons.tag,
              label: 'Ofertas para você',
              onTap: () => _navigateShell(context, '/offers'),
            ),
            _DrawerNavTile(
              icon: LucideIcons.listChecks,
              label: 'Minhas listas',
              badgeText: state.lists.isNotEmpty ? '${state.lists.length}' : null,
              onTap: () => _navigateShell(context, '/lists'),
            ),
            _DrawerNavTile(
              icon: LucideIcons.receiptText,
              label: 'Meus pedidos',
              badgeText:
                  pendingOrdersCount > 0 ? '$pendingOrdersCount' : null,
              highlight: pendingOrdersCount > 0,
              onTap: () => _navigateShell(context, '/orders'),
            ),

            const SizedBox(height: 14),
            const _DrawerSectionTitle('PREFERÊNCIAS'),
            const SizedBox(height: 6),
            Material(
              color: tokens.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: tokens.borderSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 2,
                ),
                secondary: Icon(
                  isDark ? LucideIcons.moon : LucideIcons.sun,
                  size: 18,
                  color: tokens.brandPrimary,
                ),
                title: Text(
                  'Modo escuro',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                value: isDark,
                onChanged: (value) {
                  HapticFeedback.selectionClick();
                  notifier.setThemeMode(
                    value ? ThemeMode.dark : ThemeMode.light,
                  );
                },
              ),
            ),
            const SizedBox(height: 4),
            _DrawerNavTile(
              icon: LucideIcons.bell,
              label: 'Preferências de notificação',
              onTap: () => _navigatePush(context, '/account/notifications'),
            ),
            _DrawerNavTile(
              icon: LucideIcons.shieldCheck,
              label: 'Privacidade e LGPD',
              onTap: () => _navigatePush(context, '/account/privacy'),
            ),
            _DrawerNavTile(
              icon: LucideIcons.user,
              label: 'Minha conta',
              onTap: () => _navigatePush(context, '/account'),
            ),

            const SizedBox(height: 18),
            Center(
              child: Text(
                'SuperRap Smart Market • v3.0.0',
                style: TextStyle(
                  fontSize: 11.5,
                  color: tokens.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerSectionTitle extends StatelessWidget {
  const _DrawerSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 0.85,
          fontWeight: FontWeight.w700,
          color: tokens.textMuted,
        ),
      ),
    );
  }
}

class _DrawerNavTile extends StatelessWidget {
  const _DrawerNavTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeText,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? badgeText;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: AppPressable(
        semanticLabel: badgeText != null ? '$label ($badgeText)' : label,
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: highlight ? tokens.brandSoft.withValues(alpha: 0.65) : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: highlight ? tokens.brandPrimary : tokens.textPrimary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
              if (badgeText != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: highlight ? tokens.brandSolid : tokens.surfaceElevated,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeText!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: highlight ? Colors.white : tokens.textPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
