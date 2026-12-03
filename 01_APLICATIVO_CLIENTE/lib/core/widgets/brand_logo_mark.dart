import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_tokens.dart';

/// Bespoke geometric SuperRap logo mark combining a minimalist grocery bag
/// silhouette with a smart replenishment pulse & sparkle (authored vector SVG).
class BrandLogoMark extends StatelessWidget {
  const BrandLogoMark({
    super.key,
    this.size = 48,
    this.color,
    this.accentColor,
  });

  final double size;
  final Color? color;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final primaryHex = _toHex(color ?? context.tokens.brandDeep);
    final accentHex = _toHex(accentColor ?? context.tokens.brandPrimary);

    final svgString = '''
<svg width="64" height="64" viewBox="0 0 64 64" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M22 21V17C22 11.477 26.477 7 32 7C37.523 7 42 11.477 42 17V21" stroke="$primaryHex" stroke-width="4" stroke-linecap="round"/>
  <path d="M14.5 22.5C14.8 19.9 17 18 19.6 18H44.4C47 18 49.2 19.9 49.5 22.5L52.6 49.5C53 53 50.3 56 46.8 56H17.2C13.7 56 11 53 11.4 49.5L14.5 22.5Z" fill="$primaryHex"/>
  <path d="M17 39H24.5L28.5 32.5L34 44L38.5 36.5H47" stroke="#FFFFFF" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M32 23.5L33.4 27.1L37 28.5L33.4 29.9L32 33.5L30.6 29.9L27 28.5L30.6 27.1L32 23.5Z" fill="$accentHex" stroke="#FFFFFF" stroke-width="1.3"/>
</svg>
''';

    return SvgPicture.string(
      svgString,
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
  }

  /// Sophisticated confirmation grocery bag illustration for Screen 19.
  static Widget confirmedBagIllustration({
    required BuildContext context,
    double size = 132,
  }) {
    final deepHex = _toHex(context.tokens.brandSolid);
    final softHex = _toHex(context.tokens.brandSoft);
    final accentHex = _toHex(context.tokens.brandPrimary);

    final svgString = '''
<svg width="140" height="140" viewBox="0 0 140 140" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="70" cy="70" r="62" fill="$softHex"/>
  <path d="M51 47V39C51 28.5 59.5 20 70 20C80.5 20 89 28.5 89 39V47" stroke="$deepHex" stroke-width="6" stroke-linecap="round"/>
  <path d="M37 50C37.5 45.6 41.2 42 45.7 42H94.3C98.8 42 102.5 45.6 103 50L108.5 98C109.1 103.8 104.5 109 98.7 109H41.3C35.5 109 30.9 103.8 31.5 98L37 50Z" fill="$deepHex"/>
  <circle cx="96" cy="96" r="22" fill="$accentHex" stroke="#FFFFFF" stroke-width="4"/>
  <path d="M87 96.5L93 102.5L105.5 89.5" stroke="#FFFFFF" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

    return SvgPicture.string(
      svgString,
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
  }

  static String _toHex(Color c) {
    final argb = c.toARGB32();
    return '#${argb.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
  }
}

/// Editorial brand wordmark lockup ("SUPER" + highlighted "RAP" + "SMART MARKET").
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.inverse = false,
    this.compact = false,
  });

  final bool inverse;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final mainColor = inverse ? Colors.white : tokens.textPrimary;
    final rapColor = inverse ? const Color(0xFFFB923C) : tokens.brandPrimary;
    final subColor = inverse
        ? Colors.white.withValues(alpha: 0.86)
        : tokens.textMuted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: compact ? 20 : 30,
              letterSpacing: compact ? 1.4 : 2.2,
              fontWeight: FontWeight.w700,
              color: mainColor,
            ),
            children: [
              const TextSpan(text: 'SUPER '),
              TextSpan(
                text: 'RAP',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: rapColor,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 2 : 4),
        Text(
          'SMART MARKET',
          style: TextStyle(
            fontSize: compact ? 10 : 12.5,
            fontWeight: FontWeight.w600,
            letterSpacing: compact ? 2.6 : 3.8,
            color: subColor,
          ),
        ),
      ],
    );
  }
}
