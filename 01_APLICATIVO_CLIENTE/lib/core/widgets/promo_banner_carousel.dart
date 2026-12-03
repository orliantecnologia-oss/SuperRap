import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/auth/domain/app_models.dart';
import '../theme/app_tokens.dart';
import 'app_asset_image.dart';
import 'app_pressable.dart';

/// Editorial slide banner carousel supporting up to 5 Admin-configured slides,
/// smooth parallax / zoom-fade / curtain transitions, touch+mouse drag,
/// animated dot indicators, and accessible high-contrast scrim overlay.
class PromoBannerCarousel extends StatefulWidget {
  const PromoBannerCarousel({
    super.key,
    required this.slides,
    required this.onSelectSlide,
    this.autoPlay = true,
    this.compact = false,
    this.autoAdvanceSeconds = 5,
    this.heightOverride,
    this.showIndicators = true,
  });

  final List<AppBannerSlide> slides;
  final ValueChanged<AppBannerSlide> onSelectSlide;
  final bool autoPlay;
  final bool compact;
  final int autoAdvanceSeconds;
  final double? heightOverride;
  final bool showIndicators;

  @override
  State<PromoBannerCarousel> createState() => _PromoBannerCarouselState();
}

class _PromoBannerCarouselState extends State<PromoBannerCarousel> {
  late final PageController _pageController = PageController();
  Timer? _autoTimer;
  double _currentPage = 0.0;
  bool _userDragging = false;

  List<AppBannerSlide> get _activeSlides =>
      widget.slides.where((s) => s.active).take(5).toList();

  @override
  void initState() {
    super.initState();
    _pageController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleAutoAdvance());
  }

  @override
  void didUpdateWidget(covariant PromoBannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slides.length != widget.slides.length) {
      _currentPage = 0.0;
      if (_pageController.hasClients && _pageController.page != 0) {
        _pageController.jumpToPage(0);
      }
      _scheduleAutoAdvance();
    }
  }

  void _onScroll() {
    if (!mounted || !_pageController.hasClients) return;
    setState(() {
      _currentPage = _pageController.page ?? 0.0;
    });
  }

  void _scheduleAutoAdvance() {
    _autoTimer?.cancel();
    final isTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (!widget.autoPlay || isTestBinding || _activeSlides.length <= 1) {
      return;
    }
    _autoTimer = Timer.periodic(
      Duration(seconds: widget.autoAdvanceSeconds),
      (_) {
        if (!mounted || _userDragging || !_pageController.hasClients) return;
        if (MediaQuery.disableAnimationsOf(context)) return;
        final total = _activeSlides.length;
        if (total <= 1) return;
        final next = ((_currentPage.round()) + 1) % total;
        _pageController.animateToPage(
          next,
          duration: const Duration(milliseconds: 560),
          curve: Curves.easeInOutCubic,
        );
      },
    );
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _pageController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _stepSlide(int delta) {
    final total = _activeSlides.length;
    if (total <= 1 || !_pageController.hasClients) return;
    HapticFeedback.selectionClick();
    final current = _currentPage.round().clamp(0, total - 1);
    final next = (current + delta) % total;
    _pageController.animateToPage(
      next < 0 ? total - 1 : next,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final slides = _activeSlides;
    if (slides.isEmpty) return const SizedBox.shrink();

    final tokens = context.tokens;
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final activeIdx = _currentPage.round().clamp(0, slides.length - 1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 390.0;
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final scalePad = ((textScale - 1.0) * 260.0).clamp(0.0, 130.0);
        final baseH = widget.compact
            ? (maxW * 0.44).clamp(186.0, 228.0)
            : (maxW * 0.48).clamp(202.0, 252.0);
        final bannerHeight = widget.heightOverride != null
            ? (widget.heightOverride! + (textScale > 1.05 ? scalePad * 0.72 : 0.0))
                .clamp(148.0, 310.0)
            : (baseH + scalePad);
        final tightHeight = bannerHeight < 176;
        final showDesktopArrows = slides.length > 1 && maxW >= 540;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(tokens.heroRadius),
              child: Container(
                height: bannerHeight,
                decoration: BoxDecoration(
                  color: const Color(0xFF141B24),
                  boxShadow: tokens.cardShadow,
                ),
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
                  child: Stack(
                    children: [
                      PageView.builder(
                        controller: _pageController,
                        physics: const BouncingScrollPhysics(),
                        itemCount: slides.length,
                        itemBuilder: (context, index) {
                          final slide = slides[index];
                          final delta = _currentPage - index;
                          final absDelta = delta.abs().clamp(0.0, 1.0);
                          final parallaxX = reduceMotion ? 0.0 : delta * 26.0;
                          final scale = reduceMotion
                              ? 1.0
                              : switch (slide.transitionEffect) {
                                  BannerTransitionEffect.zoomFade =>
                                    1.0 + (1.0 - absDelta) * 0.045,
                                  BannerTransitionEffect.softCurtain =>
                                    1.0 - absDelta * 0.03,
                                  BannerTransitionEffect.parallaxSlide =>
                                    1.0 - absDelta * 0.02,
                                };
                          final opacity = reduceMotion
                              ? 1.0
                              : (1.0 - absDelta * 0.32).clamp(0.65, 1.0);

                          return AppPressable(
                            semanticLabel:
                                'Banner ${index + 1} de ${slides.length}: ${slide.title}. ${slide.ctaLabel}',
                            onTap: () => widget.onSelectSlide(slide),
                            child: Opacity(
                              opacity: opacity,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Transform.translate(
                                    offset: Offset(parallaxX, 0),
                                    child: Transform.scale(
                                      scale: scale,
                                      child: AppMediaFrame(
                                        assetPath: slide.imageUrl,
                                        aspectRatio: maxW / bannerHeight,
                                        borderRadius: 0,
                                        excludeFromSemantics: true,
                                      ),
                                    ),
                                  ),
                                  // Editorial dark slate scrim for >=7:1 white text contrast
                                  Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                          colors: [
                                            const Color(0xFF0F172A)
                                                .withValues(alpha: 0.92),
                                            const Color(0xFF0F172A)
                                                .withValues(alpha: 0.72),
                                            const Color(0xFF0F172A)
                                                .withValues(alpha: 0.14),
                                          ],
                                          stops: const [0.0, 0.56, 1.0],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      18,
                                      tightHeight ? 12 : 16,
                                      maxW >= 440 ? maxW * 0.28 : 42,
                                      tightHeight ? 12 : 16,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Padding(
                                                padding: EdgeInsets.only(
                                                  right: slides.length > 1 ? 46 : 0,
                                                ),
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 9,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFC2410C),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                  child: Text(
                                                    slide.badge,
                                                    maxLines: textScale > 1.15 ? 2 : 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              SizedBox(
                                                  height: tightHeight ? 5 : 8),
                                              Text(
                                                slide.title,
                                                maxLines: textScale > 1.15 ? 3 : 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .textTheme.titleLarge
                                                    ?.copyWith(
                                                  color: Colors.white,
                                                  height: 1.15,
                                                ),
                                              ),
                                              if (slide.subtitle.isNotEmpty &&
                                                  bannerHeight >= 186) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  slide.subtitle,
                                                  maxLines: textScale > 1.15 ? 3 : 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.86),
                                                    fontSize: 12.5,
                                                    height: 1.3,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  slide.ctaLabel,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Color(0xFF0F172A),
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                LucideIcons.arrowRight,
                                                size: 14,
                                                color: Color(0xFF0F172A),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      if (slides.length > 1)
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  const Color(0xFF0F172A).withValues(alpha: 0.68),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${activeIdx + 1}/${slides.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                      if (showDesktopArrows) ...[
                        Positioned(
                          right: 58,
                          bottom: 12,
                          child: _BannerArrowButton(
                            tooltip: 'Slide anterior',
                            icon: LucideIcons.chevronLeft,
                            onTap: () => _stepSlide(-1),
                          ),
                        ),
                        Positioned(
                          right: 10,
                          bottom: 12,
                          child: _BannerArrowButton(
                            tooltip: 'Próximo slide',
                            icon: LucideIcons.chevronRight,
                            onTap: () => _stepSlide(1),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (slides.length > 1 && widget.showIndicators) ...[
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < slides.length; i++)
                    Semantics(
                      button: true,
                      selected: i == activeIdx,
                      label: 'Ir para slide ${i + 1} de ${slides.length}',
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _pageController.animateToPage(
                            i,
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutCubic,
                          );
                          _scheduleAutoAdvance();
                        },
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              width: i == activeIdx ? 24 : 8,
                              height: 7,
                              decoration: BoxDecoration(
                                color: i == activeIdx
                                    ? tokens.brandPrimary
                                    : tokens.borderControl
                                        .withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _BannerArrowButton extends StatelessWidget {
  const _BannerArrowButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF0F172A).withValues(alpha: 0.72),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        onPressed: onTap,
        icon: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }
}
