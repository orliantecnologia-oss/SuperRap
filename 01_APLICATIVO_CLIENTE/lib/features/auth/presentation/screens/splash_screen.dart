import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/brand_logo_mark.dart';
import '../controllers/app_state_controller.dart';

/// TELA 01 — Splash Screen / Abertura.
/// Deep green gradient with centered typographic SuperRap lockup + custom mark
/// and bottom tagline. Transitions cleanly without artificial long holds.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _precacheAndNavigate();
    });
  }

  Future<void> _precacheAndNavigate() async {
    final precacheFutures = <Future<void>>[
      precacheImage(
        const AssetImage('assets/images/editorial/onboarding_bag.jpg'),
        context,
      ),
      precacheImage(
        const AssetImage('assets/images/editorial/offers_banner.jpg'),
        context,
      ),
      precacheImage(
        const AssetImage('assets/images/editorial/home_banner_01.jpg'),
        context,
      ),
      precacheImage(
        const AssetImage('assets/images/editorial/home_banner_02.jpg'),
        context,
      ),
      precacheImage(
        const AssetImage('assets/images/editorial/home_banner_03.jpg'),
        context,
      ),
      precacheImage(
        const AssetImage('assets/images/editorial/home_banner_04.jpg'),
        context,
      ),
      precacheImage(
        const AssetImage('assets/images/editorial/home_banner_05.jpg'),
        context,
      ),
      precacheImage(
        const AssetImage('assets/images/products/cafe_tradicional.jpg'),
        context,
      ),
      precacheImage(
        const AssetImage('assets/images/products/leite_integral.jpg'),
        context,
      ),
      precacheImage(
        const AssetImage('assets/images/products/arroz_marca_a.jpg'),
        context,
      ),
    ];
    await Future.wait([
      Future.wait(precacheFutures).catchError((_) => <void>[]),
      Future<void>.delayed(const Duration(milliseconds: 950)),
    ]);

    if (!mounted) return;
    final state = ref.read(appStateProvider);
    if (state.isAuthenticated) {
      context.go('/home');
    } else {
      context.go('/onboarding');
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.0, -0.2),
              radius: 1.15,
              colors: [
                tokens.brandSoft,
                tokens.surface,
                tokens.canvas,
              ],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(32, 24, 32, bottomPad + 36),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  FadeTransition(
                    opacity: reduceMotion
                        ? const AlwaysStoppedAnimation(1.0)
                        : CurvedAnimation(
                            parent: _animController,
                            curve: Curves.easeOutCubic,
                          ),
                    child: ScaleTransition(
                      scale: reduceMotion
                          ? const AlwaysStoppedAnimation(1.0)
                          : Tween<double>(begin: 0.92, end: 1.0).animate(
                              CurvedAnimation(
                                parent: _animController,
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              color: tokens.surface,
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: tokens.cardShadow,
                              border: Border.all(color: tokens.borderSubtle),
                            ),
                            alignment: Alignment.center,
                            child: BrandLogoMark(
                              size: 62,
                              color: tokens.brandDeep,
                              accentColor: tokens.brandPrimary,
                            ),
                          ),
                          const SizedBox(height: 22),
                          const BrandWordmark(inverse: false),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(flex: 3),
                  SizedBox(
                    width: 120,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        minHeight: 4,
                        backgroundColor: tokens.borderSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          tokens.brandPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Seu supermercado entende o que você precisa.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: tokens.textMuted,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
