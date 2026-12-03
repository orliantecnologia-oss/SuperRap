import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Tactile interactive wrapper enforcing >=48x48dp hit box, semantic boundary,
/// full keyboard/switch navigation via FocusableActionDetector, subtle scale press
/// feedback (140ms), and haptic impact.
class AppPressable extends StatefulWidget {
  const AppPressable({
    super.key,
    required this.onTap,
    required this.semanticLabel,
    required this.child,
    this.haptic = true,
    this.mediumHaptic = false,
    this.enabled = true,
    this.excludeChildSemantics = true,
    this.focusNode,
    this.autofocus = false,
    this.minSize = const BoxConstraints(minWidth: 48, minHeight: 48),
    this.borderRadius,
  });

  final VoidCallback? onTap;
  final String semanticLabel;
  final Widget child;
  final bool haptic;
  final bool mediumHaptic;
  final bool enabled;
  final bool excludeChildSemantics;
  final FocusNode? focusNode;
  final bool autofocus;
  final BoxConstraints minSize;
  final BorderRadius? borderRadius;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _pressed = false;
  bool _focused = false;

  void _setPressed(bool value) {
    if (!widget.enabled || widget.onTap == null) return;
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  void _activate() {
    if (!widget.enabled || widget.onTap == null) return;
    if (widget.haptic) {
      if (widget.mediumHaptic) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isInteractive = widget.enabled && widget.onTap != null;
    final radius = widget.borderRadius ?? BorderRadius.circular(14);

    return Semantics(
      container: true,
      button: true,
      enabled: isInteractive,
      excludeSemantics: widget.excludeChildSemantics,
      label: widget.semanticLabel,
      onTap: isInteractive ? _activate : null,
      child: FocusableActionDetector(
        enabled: isInteractive,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        onShowFocusHighlight: (focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        child: ConstrainedBox(
          constraints: widget.minSize,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            onTap: isInteractive ? _activate : null,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: _focused
                  ? BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2,
                      ),
                    )
                  : const BoxDecoration(),
              child: AnimatedScale(
                scale: (!reduceMotion && _pressed) ? 0.96 : 1.0,
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 140),
                curve: Curves.easeOutCubic,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
