import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/brand_logo_mark.dart';
import '../../../../core/widgets/promo_banner_carousel.dart';
import '../controllers/app_state_controller.dart';

/// TELA 02 — Boas-vindas / Onboarding Modern Light Showcase.
/// Multi-slide 5-second auto-advancing showcase configurable from Admin Panel.
/// Adaptive height via LayoutBuilder guarantees zero clipping across compact mobile,
/// desktop browsers, and 1.35x font scaling.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return Scaffold(
      backgroundColor: tokens.canvas,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              tokens.brandSoft.withValues(alpha: 0.72),
              tokens.canvas,
              tokens.canvas,
            ],
            stops: const [0.0, 0.34, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Minimal top utility bar
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    const BrandLogoMark(size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'SuperRap',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AppPressable(
                      semanticLabel: 'Explorar loja sem fazer login',
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => context.go('/home'),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: tokens.borderSubtle),
                          boxShadow: tokens.cardShadow,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Explorar loja',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              LucideIcons.arrowUpRight,
                              size: 15,
                              color: tokens.brandPrimary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Fluid Hero + Bento Content
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compactHeight =
                        constraints.maxHeight < 460 || textScale > 1.15;
                    final heroHeight =
                        (constraints.maxHeight *
                                (textScale > 1.15 ? 0.34 : 0.39))
                            .clamp(146.0, 238.0);
                    final useWrapBento =
                        textScale > 1.25 || constraints.maxWidth < 340;

                    return TweenAnimationBuilder<double>(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      tween: Tween(begin: 0.0, end: 1.0),
                      builder: (context, anim, child) => Opacity(
                        opacity: anim,
                        child: Transform.translate(
                          offset: Offset(0, (1 - anim) * 10),
                          child: child,
                        ),
                      ),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          compactHeight ? 4 : 8,
                          20,
                          16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Auto-advancing 5s Showcase Carousel (Admin-configurable slot "onboarding")
                            PromoBannerCarousel(
                              slides: state.onboardingBanners,
                              compact: true,
                              autoAdvanceSeconds: 5,
                              heightOverride: heroHeight,
                              showIndicators: constraints.maxHeight >= 435,
                              onSelectSlide: (slide) =>
                                  navigateToAppRoute(context, slide.routeTarget),
                            ),

                            SizedBox(height: compactHeight ? 14 : 18),

                            Semantics(
                              header: true,
                              child: Text(
                                'Comprar ficou mais inteligente.',
                                style: theme.textTheme.headlineLarge?.copyWith(
                                  fontSize: compactHeight ? 24 : 27,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  height: 1.15,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Ofertas personalizadas, lista pronta em segundos e economia real no seu mercado favorito.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 14,
                                height: 1.4,
                              ),
                            ),

                            SizedBox(height: compactHeight ? 12 : 16),

                            // Compact Bento Highlight Strip (fits cleanly without clipping!)
                            if (useWrapBento)
                              const Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _BentoPill(
                                    icon: LucideIcons.tag,
                                    title: 'Ofertas',
                                    subtitle: 'Para seu perfil',
                                  ),
                                  _BentoPill(
                                    icon: LucideIcons.sparkles,
                                    title: 'Reposição',
                                    subtitle: 'Na hora certa',
                                  ),
                                  _BentoPill(
                                    icon: LucideIcons.piggyBank,
                                    title: 'Economia',
                                    subtitle: 'Equivalentes',
                                  ),
                                ],
                              )
                            else
                              const Row(
                                children: [
                                  Expanded(
                                    child: _BentoPill(
                                      icon: LucideIcons.tag,
                                      title: 'Ofertas',
                                      subtitle: 'Para você',
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: _BentoPill(
                                      icon: LucideIcons.sparkles,
                                      title: 'Reposição',
                                      subtitle: 'Inteligente',
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: _BentoPill(
                                      icon: LucideIcons.piggyBank,
                                      title: 'Economia',
                                      subtitle: 'Todo mês',
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Elevated Modern Bottom Action Dock
              Container(
                padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPad + 16),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  border: Border(top: BorderSide(color: tokens.borderSubtle)),
                  boxShadow: tokens.cardShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        context.push('/login?mode=signup');
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Começar agora'),
                          SizedBox(width: 8),
                          Icon(LucideIcons.arrowRight, size: 18),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        context.push('/login');
                      },
                      child: const Text('Já tenho uma conta'),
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
}

class _BentoPill extends StatelessWidget {
  const _BentoPill({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.borderSubtle),
          boxShadow: tokens.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: tokens.brandSoft,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 15, color: tokens.brandPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}
