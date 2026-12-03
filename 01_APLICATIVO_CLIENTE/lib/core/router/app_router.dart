import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/account/presentation/screens/account_screen.dart';
import '../../features/account/presentation/screens/notification_prefs_screen.dart';
import '../../features/account/presentation/screens/privacy_security_screen.dart';
import '../../features/auth/presentation/controllers/app_state_controller.dart';
import '../../features/auth/presentation/screens/initial_privacy_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/otp_verification_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/store_selection_screen.dart';
import '../../features/catalog/presentation/screens/buy_again_screen.dart';
import '../../features/catalog/presentation/screens/categories_screen.dart';
import '../../features/catalog/presentation/screens/personalized_offers_screen.dart';
import '../../features/catalog/presentation/screens/product_detail_screen.dart';
import '../../features/catalog/presentation/screens/smart_search_screen.dart';
import '../../features/checkout/presentation/screens/cart_screen.dart';
import '../../features/checkout/presentation/screens/checkout_screen.dart';
import '../../features/checkout/presentation/screens/order_confirmed_screen.dart';
import '../../features/checkout/presentation/screens/order_tracking_screen.dart';
import '../../features/checkout/presentation/screens/purchase_history_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/intelligence/presentation/screens/ai_assistant_screen.dart';
import '../../features/intelligence/presentation/screens/next_purchase_screen.dart';
import '../../features/intelligence/presentation/screens/scheduled_purchase_screen.dart';
import '../../features/intelligence/presentation/screens/shopping_lists_screen.dart';
import '../../features/intelligence/presentation/screens/smart_savings_screen.dart';
import '../theme/app_tokens.dart';
import '../widgets/app_navigation_drawer.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final _homeScrollController = ScrollController();
final _offersScrollController = ScrollController();
final _listsScrollController = ScrollController();
final _ordersScrollController = ScrollController();
final _cartScrollController = ScrollController();
final _accountScrollController = ScrollController();

const _shellRoutes = {'/home', '/offers', '/lists', '/orders', '/cart'};

/// Routes safely across shell tabs (`go`) vs stack detail screens (`push`),
/// preventing duplicate detached tab instances or dead-end missing back arrows.
void navigateToAppRoute(BuildContext context, String target) {
  final normalized = target.trim();
  if (normalized.isEmpty) return;
  final pathOnly = Uri.tryParse(normalized)?.path ?? normalized;
  if (_shellRoutes.contains(pathOnly)) {
    context.go(normalized);
  } else {
    context.push(normalized);
  }
}

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, state) => LoginScreen(
          isSignUpMode: state.uri.queryParameters['mode'] == 'signup',
        ),
      ),
      GoRoute(
        path: '/verify-otp',
        builder: (_, state) => OtpVerificationScreen(
          contact: state.uri.queryParameters['contact'] ?? '',
        ),
      ),
      GoRoute(
        path: '/select-store',
        builder: (_, state) => StoreSelectionScreen(
          fromSettings: state.uri.queryParameters['from'] != null,
        ),
      ),
      GoRoute(
        path: '/initial-privacy',
        builder: (_, _) => const InitialPrivacyScreen(),
      ),

      // Main 5-tab consumer navigation shell with smooth animated branch switch
      StatefulShellRoute(
        navigatorContainerBuilder: (context, navigationShell, children) {
          return _AnimatedBranchContainer(
            currentIndex: navigationShell.currentIndex,
            children: children,
          );
        },
        builder: (context, state, navigationShell) {
          return _ConsumerShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) =>
                    HomeScreen(scrollController: _homeScrollController),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/offers',
                builder: (_, _) => PersonalizedOffersScreen(
                  scrollController: _offersScrollController,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/lists',
                builder: (_, _) => ShoppingListsScreen(
                  scrollController: _listsScrollController,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/orders',
                builder: (_, _) => PurchaseHistoryScreen(
                  scrollController: _ordersScrollController,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/cart',
                builder: (_, _) => CartScreen(
                  embeddedInShell: true,
                  scrollController: _cartScrollController,
                ),
              ),
            ],
          ),
        ],
      ),

      // Detail & flow routes above bottom shell
      GoRoute(
        path: '/search',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => SmartSearchScreen(
          initialQuery: state.uri.queryParameters['q'] ?? '',
          categoryId: state.uri.queryParameters['cat'],
        ),
      ),
      GoRoute(
        path: '/categories',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const CategoriesScreen(),
      ),
      GoRoute(
        path: '/product/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => ProductDetailScreen(
          productId: state.pathParameters['id'] ?? 'prod_cafe_500',
        ),
      ),
      GoRoute(
        path: '/buy-again',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const BuyAgainScreen(),
      ),
      GoRoute(
        path: '/next-purchase',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const NextPurchaseScreen(),
      ),
      GoRoute(
        path: '/scheduled',
        redirect: (_, _) => '/scheduled-purchases',
      ),
      GoRoute(
        path: '/scheduled-purchases',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const ScheduledPurchaseScreen(),
      ),
      GoRoute(
        path: '/smart-savings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const SmartSavingsScreen(),
      ),
      GoRoute(
        path: '/assistant',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const AiAssistantScreen(),
      ),
      GoRoute(
        path: '/account',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) =>
            AccountScreen(scrollController: _accountScrollController),
      ),
      GoRoute(
        path: '/checkout',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/order-confirmed/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => OrderConfirmedScreen(
          orderId: state.pathParameters['id'] ?? 'ord_48290',
        ),
      ),
      GoRoute(
        path: '/orders/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => OrderTrackingScreen(
          orderId: state.pathParameters['id'] ?? 'ord_48290',
        ),
      ),
      GoRoute(
        path: '/account/notifications',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const NotificationPrefsScreen(),
      ),
      GoRoute(
        path: '/account/privacy',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const PrivacySecurityScreen(),
      ),
    ],
  );
});

class _ConsumerShellScaffold extends ConsumerWidget {
  const _ConsumerShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    (LucideIcons.house, 'Início'),
    (LucideIcons.tag, 'Ofertas'),
    (LucideIcons.listChecks, 'Listas'),
    (LucideIcons.receiptText, 'Pedidos'),
    (LucideIcons.shoppingBag, 'Sacola'),
  ];

  void _onDestinationSelected(int index) {
    HapticFeedback.lightImpact();
    if (index == navigationShell.currentIndex) {
      // Tab reselect scrolls active page smoothly to top
      final controller = switch (index) {
        0 => _homeScrollController,
        1 => _offersScrollController,
        2 => _listsScrollController,
        3 => _ordersScrollController,
        _ => _cartScrollController,
      };
      if (controller.hasClients) {
        controller.animateTo(
          0,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }
    navigationShell.goBranch(index, initialLocation: false);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final tokens = context.tokens;
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 600;
    final bodyShell = navigationShell;
    final cartItemsCount = state.totalCartItems;
    final pendingActionOrders = state.orders
        .where((o) => o.status.name == 'awaitingSubstitutionApproval')
        .isNotEmpty;

    if (useRail) {
      return Scaffold(
        drawer: const AppNavigationDrawer(),
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _onDestinationSelected,
              labelType: NavigationRailLabelType.all,
              useIndicator: true,
              indicatorColor: tokens.brandSolid,
              selectedIconTheme: const IconThemeData(color: Colors.white),
              selectedLabelTextStyle: TextStyle(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              destinations: List.generate(_tabs.length, (i) {
                final t = _tabs[i];
                final Widget iconWidget;
                if (i == 4 && cartItemsCount > 0) {
                  iconWidget = Badge(
                    label: Text('$cartItemsCount'),
                    backgroundColor: tokens.brandPrimary,
                    textColor: Colors.white,
                    child: Icon(t.$1),
                  );
                } else if (i == 3 && pendingActionOrders) {
                  iconWidget = Badge(
                    smallSize: 8,
                    backgroundColor: tokens.brandPrimary,
                    child: Icon(t.$1),
                  );
                } else {
                  iconWidget = Icon(t.$1);
                }
                return NavigationRailDestination(
                  icon: iconWidget,
                  label: Text(t.$2),
                );
              }),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: bodyShell),
          ],
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      drawer: const AppNavigationDrawer(),
      body: bodyShell,
      bottomNavigationBar: _ModernBottomDock(
        tabs: _tabs,
        selectedIndex: navigationShell.currentIndex,
        onSelected: _onDestinationSelected,
        highlightOrdersBadge: pendingActionOrders,
        cartBadgeCount: cartItemsCount,
      ),
    );
  }
}

/// Animated container for [StatefulShellRoute] that smoothly crossfades and
/// applies a directional lateral micro-slide when switching bottom navigation
/// tabs while preserving every branch Navigator and scroll controller state.
class _AnimatedBranchContainer extends StatefulWidget {
  const _AnimatedBranchContainer({
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<_AnimatedBranchContainer> createState() =>
      _AnimatedBranchContainerState();
}

class _AnimatedBranchContainerState extends State<_AnimatedBranchContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1.0,
  );
  int _previousIndex = 0;
  int _direction = 1; // +1 moving right, -1 moving left

  @override
  void initState() {
    super.initState();
    _previousIndex = widget.currentIndex;
  }

  @override
  void didUpdateWidget(covariant _AnimatedBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
      _direction = widget.currentIndex >= oldWidget.currentIndex ? 1 : -1;
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        final animating = _controller.isAnimating;

        return Stack(
          fit: StackFit.expand,
          children: List.generate(widget.children.length, (i) {
            final isActive = i == widget.currentIndex;
            final isOutgoing = animating && i == _previousIndex;
            final visible = isActive || isOutgoing;

            if (!visible) {
              return Offstage(
                offstage: true,
                child: TickerMode(
                  enabled: false,
                  child: widget.children[i],
                ),
              );
            }

            final dx = isActive
                ? (1.0 - t) * 0.045 * _direction
                : -t * 0.025 * _direction;
            final opacity = isActive ? (0.4 + 0.6 * t).clamp(0.0, 1.0) : (1.0 - t);

            return IgnorePointer(
              ignoring: !isActive,
              child: TickerMode(
                enabled: isActive,
                child: FractionalTranslation(
                  translation: Offset(dx, 0),
                  child: Opacity(
                    opacity: opacity,
                    child: widget.children[i],
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// Modern floating frosted Porcelain/Charcoal pill dock with animated active
/// indicator pill, icon morph scale, high-contrast labels, and 48dp+ hit zones.
class _ModernBottomDock extends StatelessWidget {
  const _ModernBottomDock({
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    required this.highlightOrdersBadge,
    required this.cartBadgeCount,
  });

  final List<(IconData, String)> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool highlightOrdersBadge;
  final int cartBadgeCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    final dockBg = isDark
        ? const Color(0xE6131A2A)
        : const Color(0xEBFFFFFF);

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottomInset + 10),
      child: RepaintBoundary(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.44 : 0.10),
                blurRadius: 24,
                offset: const Offset(0, 10),
                spreadRadius: -4,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                decoration: BoxDecoration(
                  color: dockBg,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.12)
                        : tokens.borderSubtle,
                  ),
                ),
                child: Row(
                  children: List.generate(tabs.length, (i) {
                    final tab = tabs[i];
                    final selected = i == selectedIndex;
                    final showAlertDot = i == 3 && highlightOrdersBadge;
                    final showCartBadge = i == 4 && cartBadgeCount > 0;

                    return Expanded(
                      child: Semantics(
                        button: true,
                        selected: selected,
                        label: tab.$2,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: () => onSelected(i),
                          child: AnimatedContainer(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            constraints: const BoxConstraints(minHeight: 52),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? tokens.brandSolid
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    AnimatedScale(
                                      scale: selected ? 1.08 : 0.96,
                                      duration: reduceMotion
                                          ? Duration.zero
                                          : const Duration(milliseconds: 220),
                                      curve: Curves.easeOutBack,
                                      child: Icon(
                                        tab.$1,
                                        size: 20,
                                        color: selected
                                            ? Colors.white
                                            : tokens.textMuted,
                                      ),
                                    ),
                                    if (showAlertDot)
                                      Positioned(
                                        right: -4,
                                        top: -2,
                                        child: Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: tokens.brandPrimary,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: selected
                                                  ? tokens.brandSolid
                                                  : dockBg,
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (showCartBadge)
                                      Positioned(
                                        right: -10,
                                        top: -5,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: tokens.brandPrimary,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(
                                              color: selected
                                                  ? tokens.brandSolid
                                                  : dockBg,
                                              width: 1.2,
                                            ),
                                          ),
                                          child: Text(
                                            cartBadgeCount > 99
                                                ? '99+'
                                                : '$cartBadgeCount',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    tab.$2,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      letterSpacing: -0.1,
                                      color: selected
                                          ? Colors.white
                                          : tokens.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
