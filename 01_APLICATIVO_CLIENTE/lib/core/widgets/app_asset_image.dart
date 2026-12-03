import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_tokens.dart';

final Map<int, Uint8List> _base64ImageCache = <int, Uint8List>{};

Uint8List? _decodeDataUri(String source) {
  final key = source.hashCode;
  final cached = _base64ImageCache[key];
  if (cached != null) return cached;
  final comma = source.indexOf(',');
  if (comma <= 0) return null;
  try {
    final bytes = base64Decode(source.substring(comma + 1));
    if (_base64ImageCache.length > 24) {
      _base64ImageCache.clear();
    }
    _base64ImageCache[key] = bytes;
    return bytes;
  } catch (_) {
    return null;
  }
}

/// Renders bundled assets, remote HTTP(S) URLs, or Admin-uploaded Base64 data URIs
/// inside a locked AspectRatio container with smooth fallback (zero layout jump).
class AppMediaFrame extends StatelessWidget {
  const AppMediaFrame({
    super.key,
    required this.assetPath,
    required this.aspectRatio,
    this.borderRadius = 14,
    this.fit = BoxFit.cover,
    this.semanticLabel,
    this.excludeFromSemantics = false,
  });

  final String assetPath;
  final double aspectRatio;
  final double borderRadius;
  final BoxFit fit;
  final String? semanticLabel;
  final bool excludeFromSemantics;

  Widget _errorBox(AppBrandTokens tokens) {
    return Semantics(
      container: true,
      excludeSemantics: excludeFromSemantics,
      image: !excludeFromSemantics,
      label: excludeFromSemantics ? null : semanticLabel,
      child: ColoredBox(
        color: tokens.brandSoft,
        child: Center(
          child: Icon(
            LucideIcons.imageOff,
            size: 26,
            color: tokens.textMuted,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    late final Widget img;

    if (assetPath.startsWith('data:image')) {
      final bytes = _decodeDataUri(assetPath);
      img = bytes != null
          ? Image.memory(
              bytes,
              fit: fit,
              gaplessPlayback: true,
              semanticLabel: excludeFromSemantics ? null : semanticLabel,
              excludeFromSemantics: excludeFromSemantics,
              errorBuilder: (_, _, _) => _errorBox(tokens),
            )
          : _errorBox(tokens);
    } else if (assetPath.startsWith('http://') ||
        assetPath.startsWith('https://')) {
      img = Image.network(
        assetPath,
        fit: fit,
        semanticLabel: excludeFromSemantics ? null : semanticLabel,
        excludeFromSemantics: excludeFromSemantics,
        frameBuilder: (ctx, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return child;
          return AnimatedOpacity(
            opacity: frame == null ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: child,
          );
        },
        errorBuilder: (_, _, _) => _errorBox(tokens),
      );
    } else {
      img = Image.asset(
        assetPath,
        fit: fit,
        semanticLabel: excludeFromSemantics ? null : semanticLabel,
        excludeFromSemantics: excludeFromSemantics,
        errorBuilder: (_, _, _) => _errorBox(tokens),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ColoredBox(
          color: tokens.canvas,
          child: img,
        ),
      ),
    );
  }
}

/// Progressive horizontal edge fade hinting scrollability cleanly.
class HorizontalEdgeFade extends StatelessWidget {
  const HorizontalEdgeFade({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (Rect bounds) => const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Colors.white, Colors.white, Colors.transparent],
        stops: [0.0, 0.94, 1.0],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: child,
    );
  }
}

/// Top edge fade for scroll views without an opaque AppBar.
class TopEdgeFade extends StatelessWidget {
  const TopEdgeFade({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    if (topPad <= 0) return child;
    return ShaderMask(
      shaderCallback: (Rect bounds) {
        final stop = (topPad / (bounds.height <= 0 ? 800 : bounds.height))
            .clamp(0.01, 0.08);
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Colors.transparent, Colors.white, Colors.white],
          stops: [0.0, stop, 1.0],
        ).createShader(bounds);
      },
      blendMode: BlendMode.dstIn,
      child: child,
    );
  }
}

/// Always unfocus active keyboard before opening bottom sheets or dialogs.
Future<T?> showCraftBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  HapticFeedback.lightImpact();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.tokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: builder,
  );
}
