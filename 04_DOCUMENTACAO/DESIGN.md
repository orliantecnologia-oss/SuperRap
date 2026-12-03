# SuperRap Smart Market — DESIGN.md (Visual Craft & Design System Specification)

> **Assinatura do Produto:** *"Seu supermercado entende o que você precisa."*
> **Arquétipo Principal (Consumer App):** Híbrido **Archetype 3 (Immersive Media & Marketplace)** + **Archetype 1/4 Precision** — Assistente Pessoal de Compras de Supermercado (claro, editorial, apetitoso, confiável, orientado a recorrência — jamais aparência de app genérico de delivery).
> **Arquétipo Secundário (Painel da Rede Admin Web/Tablet):** **Archetype 6 (Enterprise / Operations Dense)** — layout próprio de gestão, KPIs vs grupo de controle, fila de separação e saúde de catálogo.

---

## 1. Design Signature (Consumer Mobile App)

- **Background Canvas (Light):** `#F7F9F7` (off-white botânico suave) e `#FFFFFF` para superfícies elevadas/cards.
- **Background Canvas (Dark — composto independentemente, nunca inversão mecânica):** `#0B120E` (canvas) / `#131E18` (superfície elevada) / `#182920` (card destaque reposição) + hairline `Color(0x14FFFFFF)`.
- **Brand Tokens (White-Label Multi-Tenant via `ThemeExtension<AppBrandTokens>`):**
  - Deep Green (`brandDeep`): `#126B3A` (Light) / `#1D8A4E` (Dark header accents)
  - Primary Action (`brandPrimary`): `#19A957` (Light, com texto `#FFFFFF` ou `#072B17` garantido por luminância WCAG) / `#24C468` (Dark)
  - Soft Highlight (`brandSoft`): `#EAF7EE` (Light — bloco protagonista *"Sua próxima compra"*) / `#142E20` (Dark)
  - Text Primary: `#18251D` (Light — contraste > 14:1) / `#ECF5EF` (Dark — contraste > 13:1)
  - Text Muted: `#5F6B64` / `#77827B` (Light — calibrado para >= 4.5:1 sobre branco) / `#9AB0A2` (Dark)
  - Status Tokens: Success `#126B3A` / `#34D399`, Warning `#B45309` / `#FBBF24`, Error `#B91C1C` / `#F87171` (sempre acompanhados de ícone + label, nunca cor isolada).
- **Typography:**
  - Família primária: **Inter** (pré-carregada no boot via `GoogleFonts.pendingFonts` nos pesos `w400`, `w500`, `w600`, `w700`, `w800`).
  - Números e preços: `FontFeature.tabularFigures()` obrigatório em todo preço, desconto, economia, intervalo em dias e contador.
  - Formatação: `intl` (`NumberFormat.simpleCurrency(locale: 'pt_BR')` e `DateFormat(..., 'pt_BR')`).
  - Acessibilidade: `MediaQuery.textScalerOf(context).clamp(minScaleFactor: 0.90, maxScaleFactor: 1.35)`.
- **Shape & Depth Discipline:**
  - Raios concêntricos entre **14dp e 22dp** (`cardRadius: 18`, `controlRadius: 14`, `heroRadius: 22`, `pillRadius: 999`).
  - Elevação limpa sem "ghost cards": superfícies usam borda sutil (`#E2EAE4` light / `0x14FFFFFF` dark) **ou** sombra macia deslocada (`Offset(0, 6)`, `blurRadius: 18`, `0.06` opacidade) — nunca borda pesada + sombra pesada juntas, e zero neon glow.
- **Iconography & Media:**
  - Ícones exclusivamente lineares via **`lucide_icons_flutter`** (zero emojis estruturais na navegação, headers ou botões).
  - Fotografias reais/estúdio geradas via **OpenRouter Nano Banana 2.1**, com `AspectRatio` fixo para zero layout jump.
- **Native Craft & Motion:**
  - Android Edge-to-Edge real (`SystemUiMode.edgeToEdge` + `MediaQuery.viewPaddingOf(context).bottom`).
  - `AppPressable` (>= 48×48dp hit target, `HitTestBehavior.opaque`, `AnimatedScale` 0.96 em 140ms + `HapticFeedback`, `Semantics` explícito).
  - `MediaQuery.disableAnimationsOf(context)` respeitado em todas as transições (`Curves.easeOutCubic`).
  - State Triad completa: `Skeletonizer` na geometria real + `EmptyStateView` ilustrado com CTA + `ErrorView` humanizado com Retry.
