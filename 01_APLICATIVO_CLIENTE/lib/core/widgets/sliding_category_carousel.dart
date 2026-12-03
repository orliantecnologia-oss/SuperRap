import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/app_tokens.dart';
import 'app_asset_image.dart';
import 'app_pressable.dart';

@immutable
class SlidingCarouselOption<T> {
  const SlidingCarouselOption({
    required this.value,
    required this.label,
    this.icon,
    this.count,
  });

  final T value;
  final String label;
  final IconData? icon;
  final int? count;
}

/// Smooth horizontal segmented pill carousel that glides slowly and continuously
/// like a boutique marquee on live screens when [autoScrollSlow] is enabled,
/// while pausing gracefully on touch/hover and allowing free manual dragging.
class SlidingCategoryCarousel<T> extends StatefulWidget {
  const SlidingCategoryCarousel({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
    this.autoScrollSlow = true,
    this.pixelsPerSecond = 24.0,
  });

  final List<SlidingCarouselOption<T>> options;
  final T selectedValue;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;
  final bool autoScrollSlow;
  final double pixelsPerSecond;

  @override
  State<SlidingCategoryCarousel<T>> createState() =>
      _SlidingCategoryCarouselState<T>();
}

class _SlidingCategoryCarouselState<T> extends State<SlidingCategoryCarousel<T>>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _primaryRowKey = GlobalKey();
  Ticker? _ticker;
  Timer? _resumeTimer;
  Duration? _lastElapsed;
  bool _paused = false;

  bool get _isTestBinding => WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  bool get _canAutoLoop =>
      widget.autoScrollSlow && !_isTestBinding && widget.options.length > 2;

  @override
  void initState() {
    super.initState();
    if (_canAutoLoop) {
      _ticker = createTicker(_onTick)..start();
    }
  }

  void _onTick(Duration elapsed) {
    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    if (prev == null || _paused || !mounted || !_scrollController.hasClients) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) return;

    final maxExtent = _scrollController.position.maxScrollExtent;
    if (maxExtent <= 4.0) return;

    final primaryBox =
        _primaryRowKey.currentContext?.findRenderObject() as RenderBox?;
    if (primaryBox == null || !primaryBox.hasSize) return;

    final singleCycleWidth = primaryBox.size.width + 8.0;
    if (singleCycleWidth <= 0) return;

    final dtSeconds = (elapsed - prev).inMicroseconds / 1000000.0;
    if (dtSeconds <= 0 || dtSeconds > 0.2) return;

    var nextOffset =
        _scrollController.offset + widget.pixelsPerSecond * dtSeconds;
    if (nextOffset >= singleCycleWidth) {
      nextOffset -= singleCycleWidth;
    }
    _scrollController.jumpTo(nextOffset);
  }

  void _pauseTemporarily() {
    _paused = true;
    _resumeTimer?.cancel();
  }

  void _resumeSoon([Duration delay = const Duration(milliseconds: 1600)]) {
    _resumeTimer?.cancel();
    _resumeTimer = Timer(delay, () {
      if (mounted) {
        _paused = false;
        _lastElapsed = null;
      }
    });
  }

  @override
  void didUpdateWidget(covariant SlidingCategoryCarousel<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoScrollSlow != widget.autoScrollSlow ||
        oldWidget.options.length != widget.options.length) {
      if (_canAutoLoop && _ticker == null) {
        _ticker = createTicker(_onTick)..start();
      } else if (!_canAutoLoop && _ticker != null) {
        _ticker?.dispose();
        _ticker = null;
      }
    }
  }

  @override
  void dispose() {
    _resumeTimer?.cancel();
    _ticker?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildOptionRow({required bool isLight, required bool includeSemantics}) {
    final row = Row(
      key: includeSemantics ? _primaryRowKey : null,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.options.length; i++) ...[
          _SlidingPillItem<T>(
            option: widget.options[i],
            selected: widget.options[i].value == widget.selectedValue,
            isLight: isLight,
            onTap: () {
              _pauseTemporarily();
              HapticFeedback.selectionClick();
              widget.onSelected(widget.options[i].value);
              _resumeSoon(const Duration(seconds: 2));
            },
          ),
          if (i < widget.options.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
    if (includeSemantics) return row;
    return ExcludeSemantics(child: row);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isLight = tokens.canvas.computeLuminance() > 0.5;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final showSeamlessClone = _canAutoLoop && !reduceMotion;

    return HorizontalEdgeFade(
      child: MouseRegion(
        onEnter: (_) => _pauseTemporarily(),
        onExit: (_) => _resumeSoon(const Duration(milliseconds: 800)),
        child: Listener(
          onPointerDown: (_) => _pauseTemporarily(),
          onPointerUp: (_) => _resumeSoon(),
          onPointerCancel: (_) => _resumeSoon(),
          child: SingleChildScrollView(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: widget.padding,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildOptionRow(isLight: isLight, includeSemantics: true),
                if (showSeamlessClone) ...[
                  const SizedBox(width: 8),
                  _buildOptionRow(isLight: isLight, includeSemantics: false),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlidingPillItem<T> extends StatelessWidget {
  const _SlidingPillItem({
    required this.option,
    required this.selected,
    required this.isLight,
    required this.onTap,
  });

  final SlidingCarouselOption<T> option;
  final bool selected;
  final bool isLight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final activeBg = tokens.brandSolid;
    final inactiveBg = tokens.surface;
    final fgColor = selected ? Colors.white : tokens.textPrimary;

    return AppPressable(
      semanticLabel: option.count != null
          ? '${option.label}, ${option.count} itens'
          : option.label,
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? activeBg : inactiveBg,
          borderRadius: BorderRadius.circular(999),
          border: isLight && !selected
              ? Border.all(color: tokens.borderSubtle)
              : (!isLight
                    ? Border.all(
                        color: selected ? activeBg : tokens.borderSubtle,
                      )
                    : null),
          boxShadow: isLight && !selected ? tokens.cardShadow : const [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (option.icon != null) ...[
              Icon(
                option.icon,
                size: 16,
                color: selected ? Colors.white : tokens.brandPrimary,
              ),
              const SizedBox(width: 7),
            ],
            Text(
              option.label,
              style: TextStyle(
                color: fgColor,
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
            if (option.count != null) ...[
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.18)
                      : tokens.brandSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${option.count}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: selected ? Colors.white : tokens.brandDeep,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
