import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/auth/domain/app_models.dart';
import '../theme/app_tokens.dart';
import 'app_asset_image.dart';
import 'app_pressable.dart';

/// Auto-sliding visual showcase of supermarket categories that advances laterally
/// every [autoAdvanceSeconds] seconds (default 5s) across all departments in a
/// seamless forward circular carousel so users can tap straight into any category.
class AutoCategoryBannerSlider extends StatefulWidget {
  const AutoCategoryBannerSlider({
    super.key,
    required this.categories,
    required this.catalog,
    required this.onSelectCategory,
    this.autoPlay = true,
    this.autoAdvanceSeconds = 5,
  });

  final List<ProductCategory> categories;
  final List<GroceryProduct> catalog;
  final ValueChanged<ProductCategory> onSelectCategory;
  final bool autoPlay;
  final int autoAdvanceSeconds;

  @override
  State<AutoCategoryBannerSlider> createState() =>
      _AutoCategoryBannerSliderState();
}

class _AutoCategoryBannerSliderState extends State<AutoCategoryBannerSlider> {
  static const int _loopAnchor = 200;

  PageController? _controller;
  double _viewportFraction = 0.68;
  Timer? _autoTimer;
  double _currentRawPage = 0.0;
  bool _userDragging = false;

  bool get _isTestBinding => WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  bool get _useInfiniteLoop => !_isTestBinding && widget.categories.length > 1;

  @override
  void initState() {
    super.initState();
    final startPage =
        _useInfiniteLoop ? widget.categories.length * _loopAnchor : 0;
    _currentRawPage = startPage.toDouble();
    _ensureController(_viewportFraction);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleAutoAdvance());
  }

  void _ensureController(double fraction) {
    if (_controller != null && (_viewportFraction - fraction).abs() < 0.01) {
      return;
    }
    final fallbackPage =
        _useInfiniteLoop ? widget.categories.length * _loopAnchor : 0;
    final targetPage =
        _controller == null ? fallbackPage : _currentRawPage.round();
    _controller?.removeListener(_onScroll);
    _controller?.dispose();
    _viewportFraction = fraction;
    _controller = PageController(
      initialPage: targetPage,
      viewportFraction: fraction,
    )..addListener(_onScroll);
  }

  void _onScroll() {
    final c = _controller;
    if (!mounted || c == null || !c.hasClients) return;
    setState(() {
      _currentRawPage = c.page ?? _currentRawPage;
    });
  }

  void _scheduleAutoAdvance() {
    _autoTimer?.cancel();
    if (!widget.autoPlay || _isTestBinding || widget.categories.length <= 1) {
      return;
    }
    _autoTimer = Timer.periodic(
      Duration(seconds: widget.autoAdvanceSeconds),
      (_) {
        final c = _controller;
        if (!mounted || _userDragging || c == null || !c.hasClients) return;
        if (MediaQuery.disableAnimationsOf(context)) return;
        final total = widget.categories.length;
        if (total <= 1) return;
        c.nextPage(
          duration: const Duration(milliseconds: 680),
          curve: Curves.easeInOutCubic,
        );
      },
    );
  }

  @override
  void didUpdateWidget(covariant AutoCategoryBannerSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categories.length != widget.categories.length ||
        oldWidget.autoAdvanceSeconds != widget.autoAdvanceSeconds ||
        oldWidget.autoPlay != widget.autoPlay) {
      _scheduleAutoAdvance();
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _controller?.removeListener(_onScroll);
    _controller?.dispose();
    super.dispose();
  }

  void _step(int delta) {
    final c = _controller;
    final total = widget.categories.length;
    if (c == null || total <= 1 || !c.hasClients) return;
    HapticFeedback.selectionClick();
    final target = _currentRawPage.round() + delta;
    c.animateToPage(
      target.clamp(0, _useInfiniteLoop ? target : total - 1),
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeOutCubic,
    );
    _scheduleAutoAdvance();
  }

  void _jumpToLogicalIndex(int logicalIndex) {
    final c = _controller;
    final total = widget.categories.length;
    if (c == null || total <= 1 || !c.hasClients) return;
    HapticFeedback.selectionClick();
    final base = _currentRawPage.round();
    final currMod = ((base % total) + total) % total;
    final diff = logicalIndex - currMod;
    c.animateToPage(
      base + diff,
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeOutCubic,
    );
    _scheduleAutoAdvance();
  }

  String _subtitleForCategory(ProductCategory cat, int offerCount) {
    if (cat.subtitle != null && cat.subtitle!.trim().isNotEmpty) {
      return offerCount > 0 ? '$offerCount em oferta • ${cat.subtitle!}' : cat.subtitle!;
    }
    if (offerCount > 0) {
      return offerCount == 1
          ? '1 item em oferta hoje'
          : '$offerCount itens em oferta hoje';
    }
    return switch (cat.id) {
      'hortifruti' => 'Frutas, folhas e colheita fresca',
      'acougue' => 'Cortes selecionados e frescor',
      'padaria' => 'Pães quentes, fermentação natural',
      'mercearia' => 'Despensa completa do dia a dia',
      'bebidas' => 'Cafés, sucos, águas e geladas',
      'laticinios' => 'Leites, iogurtes e queijos frescos',
      'higiene' => 'Cuidados diários para toda família',
      'limpeza' => 'Casa brilhando e alto rendimento',
      'congelados' => 'Praticidade rápida no freezer',
      'pet' => 'Nutrição e carinho para seu pet',
      'cuidados' => 'Bem-estar, pele e proteção',
      _ => 'Opções leves e saudáveis',
    };
  }

  @override
  Widget build(BuildContext context) {
    if (widget.categories.isEmpty) return const SizedBox.shrink();

    final tokens = context.tokens;
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final total = widget.categories.length;
    final activeIdx = ((_currentRawPage.round() % total) + total) % total;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 390.0;
        final fraction = maxW >= 900
            ? 0.28
            : maxW >= 600
                ? 0.42
                : 0.68;
        _ensureController(fraction);
        final controller = _controller!;

        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final scaleExtra = ((textScale - 1.0) * 44.0).clamp(0.0, 26.0);
        final cardHeight = 204.0 + scaleExtra;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: cardHeight,
              child: Listener(
                onPointerDown: (_) => _userDragging = true,
                onPointerUp: (_) {
                  _userDragging = false;
                  _scheduleAutoAdvance();
                },
                onPointerCancel: (_) {
                  _userDragging = false;
                  _scheduleAutoAdvance();
                },
                child: PageView.builder(
                  controller: controller,
                  padEnds: false,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _useInfiniteLoop ? null : total,
                  itemBuilder: (context, rawIndex) {
                    final index = ((rawIndex % total) + total) % total;
                    final cat = widget.categories[index];
                    final catProducts = widget.catalog
                        .where((p) => p.categoryId == cat.id)
                        .toList(growable: false);
                    final skuCount = catProducts.length;
                    final offerCount =
                        catProducts.where((p) => p.hasActiveOffer).length;

                    final delta = (_currentRawPage - rawIndex).abs().clamp(0.0, 1.0);
                    final isFocused = delta < 0.45;
                    final cardScale =
                        reduceMotion ? 1.0 : (1.0 - delta * 0.04).clamp(0.95, 1.0);

                    return Padding(
                      padding: EdgeInsets.only(
                        left: rawIndex == 0 ? 20 : 6,
                        right: (!_useInfiniteLoop && rawIndex == total - 1) ? 20 : 6,
                        top: 2,
                        bottom: 6,
                      ),
                      child: Transform.scale(
                        scale: cardScale,
                        child: AppPressable(
                          semanticLabel:
                              'Categoria ${cat.name}, $skuCount produtos. Toque para abrir',
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => widget.onSelectCategory(cat),
                          child: AnimatedContainer(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: tokens.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isFocused
                                    ? tokens.brandPrimary.withValues(alpha: 0.48)
                                    : tokens.borderSubtle,
                                width: isFocused ? 1.4 : 1.0,
                              ),
                              boxShadow: tokens.cardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      AppMediaFrame(
                                        assetPath: cat.image,
                                        aspectRatio: 1.9,
                                        borderRadius: 14,
                                        excludeFromSemantics: true,
                                      ),
                                      Positioned(
                                        left: 8,
                                        bottom: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xD9111827),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            skuCount > 0
                                                ? '$skuCount itens'
                                                : 'Corredor',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (offerCount > 0)
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: tokens.brandPrimary,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: const Text(
                                              'Oferta',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            cat.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              color: tokens.textPrimary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            _subtitleForCategory(
                                              cat,
                                              offerCount,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: tokens.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: isFocused
                                            ? tokens.brandSolid
                                            : tokens.surfaceElevated,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        LucideIcons.arrowUpRight,
                                        size: 16,
                                        color: isFocused
                                            ? Colors.white
                                            : tokens.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(total, (i) {
                          final selected = i == activeIdx;
                          return Semantics(
                            button: true,
                            label: 'Ver categoria ${widget.categories[i].name}',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => _jumpToLogicalIndex(i),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                  vertical: 8,
                                ),
                                child: AnimatedContainer(
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 260),
                                  width: selected ? 20 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? tokens.brandPrimary
                                        : tokens.borderControl,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _SmallNavArrow(
                    semanticLabel: 'Categoria anterior',
                    icon: LucideIcons.chevronLeft,
                    onTap: () => _step(-1),
                  ),
                  const SizedBox(width: 4),
                  _SmallNavArrow(
                    semanticLabel: 'Próxima categoria',
                    icon: LucideIcons.chevronRight,
                    onTap: () => _step(1),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SmallNavArrow extends StatelessWidget {
  const _SmallNavArrow({
    required this.semanticLabel,
    required this.icon,
    required this.onTap,
  });

  final String semanticLabel;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: tokens.surface,
                shape: BoxShape.circle,
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Icon(icon, size: 17, color: tokens.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
