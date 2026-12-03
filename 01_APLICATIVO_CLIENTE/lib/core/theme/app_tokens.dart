import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';

/// White-label tenant visual configuration (B2B2C multi-tenant theming).
@immutable
class TenantThemeConfig {
  const TenantThemeConfig({
    required this.tenantId,
    required this.brandName,
    required this.tagline,
    required this.deepColor,
    required this.primaryColor,
    required this.softColor,
  });

  final String tenantId;
  final String brandName;
  final String tagline;
  final Color deepColor;
  final Color primaryColor;
  final Color softColor;

  /// SuperRap Smart Market canonical Light-First modern commerce palette (Porcelain + Obsidian + Tangerine Coral).
  static const superRapDefault = TenantThemeConfig(
    tenantId: 'tenant_superrap_demo',
    brandName: 'SuperRap Smart Market',
    tagline: 'Seu supermercado entende o que você precisa.',
    deepColor: Color(0xFF111827),
    primaryColor: Color(0xFFC2410C),
    softColor: Color(0xFFFFF4ED),
  );

  /// Secondary sample partner chain to prove instant white-label re-skinning.
  static const redeVerdeVale = TenantThemeConfig(
    tenantId: 'tenant_verde_vale',
    brandName: 'Rede Verde Vale',
    tagline: 'Fresco todo dia perto da sua casa.',
    deepColor: Color(0xFF0F5132),
    primaryColor: Color(0xFF15803D),
    softColor: Color(0xFFDCFCE7),
  );

  static const mercadoAurora = TenantThemeConfig(
    tenantId: 'tenant_aurora',
    brandName: 'Mercado Aurora',
    tagline: 'Sua cesta planejada sem esforço.',
    deepColor: Color(0xFF1E3A8A),
    primaryColor: Color(0xFF1D4ED8),
    softColor: Color(0xFFEFF6FF),
  );

  static const presets = [superRapDefault, redeVerdeVale, mercadoAurora];

  /// Ensures accessible foreground over dynamic tenant primary color (WCAG midpoint luminance ~0.179).
  Color get onPrimary =>
      primaryColor.computeLuminance() > 0.179
          ? const Color(0xFF0F1F16)
          : Colors.white;
}

/// Semantic design tokens accessible via `context.tokens`.
@immutable
class AppBrandTokens extends ThemeExtension<AppBrandTokens> {
  const AppBrandTokens({
    required this.brandDeep,
    required this.brandSolid,
    required this.brandPrimary,
    required this.brandSoft,
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.borderSubtle,
    required this.borderControl,
    required this.textPrimary,
    required this.textMuted,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.cardRadius,
    required this.controlRadius,
    required this.heroRadius,
    required this.spaceXs,
    required this.spaceSm,
    required this.spaceMd,
    required this.spaceLg,
    required this.spaceXl,
  });

  final Color brandDeep;
  final Color brandSolid;
  final Color brandPrimary;
  final Color brandSoft;
  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color borderSubtle;
  final Color borderControl;
  final Color textPrimary;
  final Color textMuted;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final double cardRadius;
  final double controlRadius;
  final double heroRadius;
  final double spaceXs;
  final double spaceSm;
  final double spaceMd;
  final double spaceLg;
  final double spaceXl;

  factory AppBrandTokens.light(TenantThemeConfig tenant) => AppBrandTokens(
        brandDeep: tenant.deepColor,
        brandSolid: tenant.deepColor,
        brandPrimary: tenant.primaryColor,
        brandSoft: tenant.softColor,
        canvas: const Color(0xFFF6F7FB),
        surface: const Color(0xFFFFFFFF),
        surfaceElevated: const Color(0xFFEEF1F7),
        borderSubtle: const Color(0xFFE5E8F0),
        borderControl: const Color(0xFF475569), // >= 7.2:1 crisp UI border contrast
        textPrimary: const Color(0xFF0F172A),
        textMuted: const Color(0xFF3E4C5E), // >= 8.4:1 crisp contrast even on subtle AA text
        success: const Color(0xFF047857),
        successSoft: const Color(0xFFECFDF5),
        warning: const Color(0xFFB45309),
        warningSoft: const Color(0xFFFEF3C7),
        danger: const Color(0xFFB91C1C),
        dangerSoft: const Color(0xFFFEE2E2),
        cardRadius: 20,
        controlRadius: 14,
        heroRadius: 24,
        spaceXs: 4,
        spaceSm: 8,
        spaceMd: 16,
        spaceLg: 24,
        spaceXl: 32,
      );

  factory AppBrandTokens.dark(TenantThemeConfig tenant) {
    final isDefault = tenant.tenantId == TenantThemeConfig.superRapDefault.tenantId;
    final Color darkAccent;
    final Color darkSolid;
    final Color darkSoft;

    if (isDefault) {
      darkAccent = const Color(0xFFFB923C);
      darkSolid = const Color(0xFFC2410C);
      darkSoft = const Color(0xFF261C16);
    } else if (tenant.tenantId == TenantThemeConfig.redeVerdeVale.tenantId) {
      darkAccent = const Color(0xFF4ADE80);
      darkSolid = const Color(0xFF15803D);
      darkSoft = const Color(0xFF112A1C);
    } else if (tenant.tenantId == TenantThemeConfig.mercadoAurora.tenantId) {
      darkAccent = const Color(0xFF93C5FD);
      darkSolid = const Color(0xFF1D4ED8);
      darkSoft = const Color(0xFF13223F);
    } else {
      darkAccent = Color.lerp(tenant.primaryColor, Colors.white, 0.45)!;
      darkSolid = tenant.primaryColor.computeLuminance() > 0.179
          ? tenant.deepColor
          : tenant.primaryColor;
      darkSoft = Color.lerp(const Color(0xFF141923), tenant.primaryColor, 0.22)!;
    }

    return AppBrandTokens(
      brandDeep: darkAccent,
      brandSolid: darkSolid,
      brandPrimary: darkAccent,
      brandSoft: darkSoft,
      canvas: const Color(0xFF0B0F17),
      surface: const Color(0xFF141923),
      surfaceElevated: const Color(0xFF1C2331),
      borderSubtle: const Color(0x18FFFFFF),
      borderControl: const Color(0xFF8B99AD), // >= 6.0:1 UI border contrast on Dark
      textPrimary: const Color(0xFFF8FAFC),
      textMuted: const Color(0xFF94A3B8), // >= 6.8:1 on Dark surface
      success: const Color(0xFF34D399),
      successSoft: const Color(0xFF113524),
      warning: const Color(0xFFFBBF24),
      warningSoft: const Color(0xFF36270B),
      danger: const Color(0xFFF87171),
      dangerSoft: const Color(0xFF3B1517),
      cardRadius: 20,
      controlRadius: 14,
      heroRadius: 24,
      spaceXs: 4,
      spaceSm: 8,
      spaceMd: 16,
      spaceLg: 24,
      spaceXl: 32,
    );
  }

  /// Multi-layer subtle elevation shadow on Light porcelain surfaces; clean borderless feel in Dark.
  List<BoxShadow> get cardShadow => canvas.computeLuminance() > 0.5
      ? const [
          BoxShadow(
            color: Color(0x0B0F172A),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
          BoxShadow(
            color: Color(0x050F172A),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ]
      : const [];

  @override
  AppBrandTokens copyWith({
    Color? brandDeep,
    Color? brandSolid,
    Color? brandPrimary,
    Color? brandSoft,
    Color? canvas,
    Color? surface,
    Color? surfaceElevated,
    Color? borderSubtle,
    Color? borderControl,
    Color? textPrimary,
    Color? textMuted,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
    double? cardRadius,
    double? controlRadius,
    double? heroRadius,
    double? spaceXs,
    double? spaceSm,
    double? spaceMd,
    double? spaceLg,
    double? spaceXl,
  }) {
    return AppBrandTokens(
      brandDeep: brandDeep ?? this.brandDeep,
      brandSolid: brandSolid ?? this.brandSolid,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      brandSoft: brandSoft ?? this.brandSoft,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderControl: borderControl ?? this.borderControl,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      cardRadius: cardRadius ?? this.cardRadius,
      controlRadius: controlRadius ?? this.controlRadius,
      heroRadius: heroRadius ?? this.heroRadius,
      spaceXs: spaceXs ?? this.spaceXs,
      spaceSm: spaceSm ?? this.spaceSm,
      spaceMd: spaceMd ?? this.spaceMd,
      spaceLg: spaceLg ?? this.spaceLg,
      spaceXl: spaceXl ?? this.spaceXl,
    );
  }

  @override
  AppBrandTokens lerp(ThemeExtension<AppBrandTokens>? other, double t) {
    if (other is! AppBrandTokens) return this;
    return AppBrandTokens(
      brandDeep: Color.lerp(brandDeep, other.brandDeep, t)!,
      brandSolid: Color.lerp(brandSolid, other.brandSolid, t)!,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      brandSoft: Color.lerp(brandSoft, other.brandSoft, t)!,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderControl: Color.lerp(borderControl, other.borderControl, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t)!,
      controlRadius: lerpDouble(controlRadius, other.controlRadius, t)!,
      heroRadius: lerpDouble(heroRadius, other.heroRadius, t)!,
      spaceXs: lerpDouble(spaceXs, other.spaceXs, t)!,
      spaceSm: lerpDouble(spaceSm, other.spaceSm, t)!,
      spaceMd: lerpDouble(spaceMd, other.spaceMd, t)!,
      spaceLg: lerpDouble(spaceLg, other.spaceLg, t)!,
      spaceXl: lerpDouble(spaceXl, other.spaceXl, t)!,
    );
  }
}

extension AppTokensContext on BuildContext {
  AppBrandTokens get tokens => Theme.of(this).extension<AppBrandTokens>()!;
}
