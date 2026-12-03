# Accessibility (a11y) Audit Report — Checkout, Order Tracking & Theme Tokens

**Project:** `SuperRap_Smart_Market` (`01_APLICATIVO_CLIENTE`)  
**Audit Date:** 2026-12-03  
**Standard:** WCAG 2.1 / 2.2 AA & Flutter Accessibility Guidelines (`textContrastGuideline`, `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`)  

## Audited Scope

- [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart) (`OrderTrackingScreen`)
- [checkout_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/checkout_screen.dart) (`CheckoutScreen`, `_CheckoutSection`, `_RowLine`)
- [app_tokens.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_tokens.dart) (`TenantThemeConfig`, `AppBrandTokens`)
- [app_theme.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart) (`AppTheme`)
- Directly rendered sub-widgets & utilities: [app_asset_image.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/app_asset_image.dart) (`AppMediaFrame`, `showCraftBottomSheet`), [formatters.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/utils/formatters.dart), [main.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/main.dart) (`SuperRapApp` text scaler clamp)
- Automated gate tests: [visual_gate_test.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/test/visual_gate_test.dart)

---

## Executive Summary

Running `flutter analyze` on the audited files returned **0 issues**, whereas running `flutter test test/visual_gate_test.dart` **failed all 5 screen tests** (including both `Checkout passes Light/Dark/1.3x + A11y` and `Order Tracking + Substitution passes Light/Dark/1.3x + A11y`) on `textContrastGuideline` during the Light → Dark transition frame. Beyond the test-harness transition defect, manual and mathematical WCAG inspection identified real accessibility defects across screen-reader semantics, non-text UI contrast in Light and Dark themes, tap-target sizing in the substitution sheet, text scaling overflow risks at `1.35x`, focus management after substitution actions, and incomplete automated test coverage.

| Severity | Count | Key Themes |
|:---|:---:|:---|
| **Critical** | 1 | `visual_gate_test.dart` Dark Mode `textContrastGuideline` failures (2.20:1–2.21:1) caused by mid-transition `AnimatedDefaultTextStyle` |
| **High** | 6 | Missing timeline step semantics & color-only state; Dark Mode timeline/switch icon contrast (2.21:1); interactive control border contrast (1.09:1–1.33:1); missing `liveRegion` & focus loss on substitution resolution; 38dp button target + generic `"Escolher"` labels in bottom sheet; `_RowLine` horizontal overflow risk at `1.35x` |
| **Medium** | 6 | Missing `Semantics(header: true)` & `maxLines: 1` title truncation; `ChoiceChip` single-line fade/clipping & missing `ChipThemeData`; fixed `24px` timeline connector gaps under wrapping; pickup-only payment radio mismatch; `TenantThemeConfig.onPrimary` threshold (`0.45`) & hardcoded Dark tokens; missing `iOSTapTargetGuideline` & interactive state tests |
| **Low** | 3 | Missing `MergeSemantics` grouping on multi-part cards & disclaimer alignment / empty-cart hint; global `1.35x` `TextScaler` clamp vs WCAG 200%; deterministic `FocusTraversalGroup` wrapping |

---

## Category Compliance Matrix

| Guideline Category | Status | Summary |
|:---|:---:|:---|
| **1. Semantics & Screen Readers** | Defects Found | Timeline steps lack completed/pending state; no `Semantics(header: true)` on section titles; substitution resolution lacks `liveRegion: true`; `"Escolher"` sheet buttons lack product context; multi-text rows lack `MergeSemantics`. |
| **2. Tap Targets (>= 48dp Android / 44dp iOS & Web)** | Defects Found | `OrderTrackingScreen` sheet `FilledButton` overrides `minimumSize` to `Size(84, 38)` inside `ListTile.trailing`; `ChipThemeData` lacks explicit `MaterialTapTargetSize.padded`. Primary CTAs (`52dp`), `OutlinedButton` (`50dp`), `RadioListTile`, and AppBar `IconButton` (`48dp`) pass. |
| **3. Visual & Color Contrast (Light + Dark)** | Defects Found | Text pairs (`textPrimary`, `textMuted`, `brandDeep`, `warning`, `danger`) pass 4.5:1 when settled, **but** Dark timeline check icon (`2.21:1`), Dark switch thumb (`2.21:1`), `OutlinedButton`/`ChoiceChip` borders (`1.09:1–1.33:1`), and `TenantThemeConfig.onPrimary` (`0.45` threshold → `3.06:1`/`3.74:1`) fail WCAG. `visual_gate_test.dart` fails in Dark Mode (`2.20:1–2.21:1`). |
| **4. Text Scaling (up to 1.35x)** | Defects Found | `_RowLine` (`Row` with unwrapped `Text`s) risks horizontal overflow; `ChoiceChip` forces `maxLines: 1, softWrap: false, overflow: TextOverflow.fade`; `_CheckoutSection` & order header clip at `maxLines: 1`; timeline `height: 24` connector breaks on wrapped steps; bottom sheet `Column` lacks scroll container. |
| **5. Focus & Keyboard Navigation** | Defects Found | `RadioGroup` provides WAI-ARIA arrow-key & Tab navigation and `Column` places sticky CTA after `ListView` cleanly, **but** resolving substitution unmounts the focused button without focus handoff/announcement, and pickup-only stores leave `PaymentOption` unselected. |
| **6. Automated Accessibility Testing** | Failing / Incomplete | `flutter test test/visual_gate_test.dart` fails all 5 screens; `iOSTapTargetGuideline` is absent; Dark & `1.3x` runs omit tap-target/contrast assertions; `1.35x` max clamp, narrow `320dp` width, bottom sheet, and resolved state are untested. |

---

## Detailed Findings & Concrete Fixes

### Critical

#### [CRIT-01] `visual_gate_test.dart` Dark Mode Contrast Failures (`2.20:1`–`2.21:1`) & `Material` Button Text Transition Lag
- **Files & Lines:**
  - [visual_gate_test.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/test/visual_gate_test.dart#L55-L78) (`_verifyScreenGate`, lines 68–78)
  - [visual_gate_test.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/test/visual_gate_test.dart#L234-L254)
  - [app_theme.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L195-L226)
- **Observed Test Failure:**
  Running `flutter test test/visual_gate_test.dart` failed `textContrastGuideline` in Dark Mode on both audited screens:
  - `CheckoutScreen`: `"Confirmar pedido"` (`SemanticsNode#22`, 15.0sp) → **2.21:1** (`#FFFFFF` over `#28C76F`; required `>= 4.5:1`).
  - `OrderTrackingScreen`: `"Aceitar substituto"` (`SemanticsNode#8`, 15.0sp) → **2.21:1** (`#FFFFFF` over `#28C76F`); `"Escolher outro"` (`SemanticsNode#9`) and `"Remover produto"` (`SemanticsNode#10`) → **2.20:1** (`#126B3A` over `#36270B`).
- **Root Cause:**
  `_verifyScreenGate` pumps `lightTheme` and then reuses the same `MaterialApp` with `darkTheme` and a single `await tester.pump(const Duration(milliseconds: 350))`. `MaterialApp`'s `AnimatedTheme` takes `200ms` to reach `t = 1.0`. On that single frame at `350ms`, `ButtonStyleButton` updates `Material.color` (which snaps immediately because `Material` uses `PhysicalShape` when `shape != null`) while passing the new `textStyle` into `Material`'s internal `AnimatedDefaultTextStyle(duration: 200ms)` (`material.dart:476`), which begins animating from `t = 0.0` (still painting Light-theme text colors on top of Dark-theme backgrounds). The same `200ms` text-color lag also occurs in production when a user toggles theme mode (`lib/main.dart:68`).
- **Concrete Fix:**
  1. In `test/visual_gate_test.dart`, settle animations with `await tester.pumpAndSettle()` (and/or key `MaterialApp` by `theme.brightness`) before asserting `meetsGuideline(...)`.
  2. Optionally set `animationDuration: Duration.zero` on button styles in `AppTheme` (or accept standard button ripple while eliminating theme-switch text contrast lag).

```dart
// test/visual_gate_test.dart (_verifyScreenGate)
await tester.pumpWidget(
  _harness(
    key: ValueKey('dark_$name'),
    screen: builder(),
    theme: darkTheme,
  ),
);
await tester.pumpAndSettle();
expect(tester.takeException(), isNull, reason: '$name Dark failed');
await expectLater(tester, meetsGuideline(textContrastGuideline));
await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
```

---

### High

#### [HIGH-01] Timeline Steps Lack Semantic State & Rely on Color/Icon Without Text Status
- **Files & Lines:**
  - [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L39-L57) (`steps` computation)
  - [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L322-L373) (vertical timeline rendering)
- **Accessibility Defect (WCAG 1.3.1, 1.4.1, 4.1.2):**
  Each timeline row renders an `Icon` with `semanticLabel: null` (excluded from semantics) and `Text(steps[i].$1)`. TalkBack/VoiceOver announces only `"Pedido recebido"`, `"Pagamento aprovado"`, `"Em separação"`, etc., with **no indication of which steps are completed vs pending**. Visually, step state depends solely on circle fill color and a 13dp icon (`check` vs `circleDot`), without a textual status cue. Additionally, step 4 (`'Substituição aguardando aprovação'`, line 47–48) evaluates `order.status == OrderStatus.awaitingSubstitutionApproval`, so when the order moves to `readyForPickup` or `delivered`, an earlier completed substitution step turns grey/incomplete.
- **Concrete Fix:**
  Compute a structured step status (`Concluído`, `Aguardando sua decisão`, `Pendente`), wrap each row in `Semantics(label: 'Etapa ${i + 1} de ${steps.length}: ${step.title}. Status: ${step.statusLabel}', child: ExcludeSemantics(child: ...))`, and display a short `bodySmall` status label under the step title so state is never conveyed by color/icon alone.

```dart
// order_tracking_screen.dart — structured step status + accessible semantics
final hasSubstitution = order.substitutionPrompt != null;
final subResolved = order.substitutionPrompt?.resolved ?? false;
final steps = [
  (title: 'Pedido recebido', done: order.status != OrderStatus.cancelled, active: false),
  (title: 'Pagamento aprovado', done: order.status.index >= OrderStatus.paymentApproved.index && order.status != OrderStatus.cancelled, active: false),
  (title: 'Em separação', done: order.status.index >= OrderStatus.picking.index && order.status != OrderStatus.cancelled, active: order.status == OrderStatus.picking),
  if (hasSubstitution || order.status == OrderStatus.awaitingSubstitutionApproval)
    (
      title: 'Substituição de item',
      done: subResolved || order.status.index > OrderStatus.awaitingSubstitutionApproval.index,
      active: order.status == OrderStatus.awaitingSubstitutionApproval && !subResolved,
    ),
  (
    title: order.fulfillmentType == FulfillmentType.pickup
        ? 'Pronto para retirada'
        : 'Saiu para entrega',
    done: order.status.index >= OrderStatus.readyForPickup.index && order.status != OrderStatus.cancelled,
    active: order.status == OrderStatus.readyForPickup || order.status == OrderStatus.outForDelivery,
  ),
  (title: 'Entregue', done: order.status == OrderStatus.delivered, active: false),
];
```

And inside the timeline item builder (paired with `IntrinsicHeight` from `[MED-03]`):

```dart
final statusLabel = step.done
    ? 'Concluído'
    : (step.active ? 'Em andamento' : 'Pendente');

Semantics(
  container: true,
  label: 'Etapa ${i + 1} de ${steps.length}: ${step.title}. $statusLabel',
  child: ExcludeSemantics(
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // indicator + Expanded connector (see MED-03)
          // title + bodySmall(statusLabel)
        ],
      ),
    ),
  ),
)
```

#### [HIGH-02] Dark Mode Timeline Check Icon & Switch Thumb Fail Non-Text Contrast (`2.21:1 < 3.0:1`)
- **Files & Lines:**
  - [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L332-L345)
  - [app_theme.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L250-L258)
- **Accessibility Defect (WCAG 1.4.11 Non-text Contrast >= 3.0:1):**
  - `order_tracking_screen.dart:333, 343` paints `Colors.white` over `tokens.brandPrimary`: in Dark Mode (`#28C76F`), contrast is **2.21:1** (FAIL); in Light Mode (`#19A957`), contrast is **3.06:1** (barely above 3.0).
  - `app_theme.dart:252, 256` paints `Colors.white` switch thumb over `tokens.brandPrimary` track: **2.21:1** in Dark Mode (FAIL).
- **Concrete Fix:**
  Use `theme.colorScheme.primary` and `theme.colorScheme.onPrimary` in both places (`6.58:1` Light, `7.54:1` Dark):

```dart
// order_tracking_screen.dart:331-345
decoration: BoxDecoration(
  color: step.done ? theme.colorScheme.primary : tokens.borderSubtle,
  shape: BoxShape.circle,
),
child: Icon(
  step.done ? LucideIcons.check : LucideIcons.circleDot,
  size: 13,
  color: step.done ? theme.colorScheme.onPrimary : tokens.textMuted,
),
```

```dart
// app_theme.dart:250-258
switchTheme: SwitchThemeData(
  thumbColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.selected)) return colorScheme.onPrimary;
    return tokens.textMuted;
  }),
  trackColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.selected)) return colorScheme.primary;
    return tokens.borderSubtle;
  }),
),
```

#### [HIGH-03] Interactive Control Borders (`OutlinedButton`, `ChoiceChip`, Inputs) Fail WCAG 1.4.11 Contrast (`1.09:1`–`1.33:1`)
- **Files & Lines:**
  - [app_tokens.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_tokens.dart#L122) (`borderSubtle: Color(0xFFE3EBE5)`) and [app_tokens.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_tokens.dart#L149) (`borderSubtle: Color(0x18FFFFFF)`)
  - [app_theme.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L64-L65), [app_theme.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L180-L185), [app_theme.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L213)
  - [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L170), [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L260-L277)
  - [checkout_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/checkout_screen.dart#L103)
- **Accessibility Defect (WCAG 1.4.11 Non-text Contrast >= 3.0:1):**
  `borderSubtle` is mapped to `colorScheme.outline`, `InputDecorationTheme`, and `OutlinedButtonThemeData.side`:
  - Light `borderSubtle` (`#E3EBE5`) on `surface` (`#FFFFFF`) = **1.22:1**; on `warningSoft` (`#FEF3C7`, behind `"Escolher outro"` and `"Remover produto"`) = **1.09:1** (visually invisible border).
  - Dark `borderSubtle` (`0x18FFFFFF`) over `surface` (`#121C16`) = **1.30:1**; over `warningSoft` (`#36270B`) = **1.33:1**.
  - Unselected `ChoiceChip`s (`checkout_screen.dart:103`) and text inputs also inherit `colorScheme.outline`.
- **Concrete Fix:**
  1. Keep `borderSubtle` for decorative card frames/dividers, and introduce `borderControl` in `AppBrandTokens`:
     - Light: `Color(0xFF738479)` → **3.96:1** on `#FFFFFF`, **3.55:1** on `#FEF3C7`.
     - Dark: `Color(0xFF6F8376)` → **4.31:1** on `#121C16`, **3.57:1** on `#36270B`.
  2. Use `tokens.borderControl` for `colorScheme.outline`, `inputDecorationTheme`, `outlinedButtonTheme`, and `chipTheme`.
  3. On `order_tracking_screen.dart:260-277`, give the `OutlinedButton`s inside `warningSoft` `backgroundColor: tokens.surface` so they stand out cleanly against the amber warning card.

```dart
// app_theme.dart
outlinedButtonTheme: OutlinedButtonThemeData(
  style: OutlinedButton.styleFrom(
    foregroundColor: effectivePrimary,
    minimumSize: const Size(48, 50),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
    side: BorderSide(color: tokens.borderControl, width: 1.2),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.controlRadius),
    ),
    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
  ),
),
```

#### [HIGH-04] Substitution Resolution Unmounts Focused Button Without `liveRegion` Announcement
- **Files & Lines:**
  - [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L165-L307) (decision card at 165–282 replaced by static banner at 283–307)
- **Accessibility Defect (WCAG 4.1.3 Status Messages, 2.4.3 Focus Order):**
  When `"Aceitar substituto"` (line 245), `"Remover produto"` (line 267), or an alternative in the modal sheet (line 92) is activated, `subPrompt.resolved` becomes `true`. The entire action card (including the focused button) is unmounted and replaced by a plain `Container` banner (`lines 285–306`) without `Semantics(container: true, liveRegion: true)` or focus handoff. Screen-reader users receive no spoken confirmation of the action, and keyboard/Switch-Access users lose focus to the root scope.
- **Concrete Fix:**
  Convert `OrderTrackingScreen` (or extract `_SubstitutionSection`) to a `ConsumerStatefulWidget` that owns a `FocusNode` on the confirmation banner and wraps it in `Semantics(container: true, liveRegion: true, ...)`, requesting focus on the confirmation message when transitioning from unresolved → resolved.

```dart
// Extracted _SubstitutionResolutionBanner
Semantics(
  container: true,
  liveRegion: true,
  child: Focus(
    focusNode: _confirmationFocusNode,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.brandSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Icon(LucideIcons.check, size: 17, color: tokens.brandDeep),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              subPrompt.resolutionLabel ?? 'Escolha registrada.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.brandDeep,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  ),
)
```

#### [HIGH-05] Bottom Sheet `"Escolher"` Buttons Use `38dp` Height, Generic Labels & Non-Scrollable `Column`
- **Files & Lines:**
  - [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L59-L110) (specifically lines 65–106, `minimumSize: const Size(84, 38)` at line 101)
- **Accessibility Defect (WCAG 2.5.8 / 2.5.5 Target Size, 2.4.4 / 4.1.2 Purpose, 1.4.4 Resize Text):**
  1. `FilledButton.styleFrom(minimumSize: const Size(84, 38))` shrinks the visual height to `38dp` (`< 44dp` iOS/Web and `< 48dp` Android on `shrinkWrap` targets), while `ListTile.trailing` enforces `maxIconHeightConstraint` (`maxHeight: 56.0` in Flutter `list_tile.dart:1548`), risking clipping when scaled text grows taller.
  2. Every button announces only `"Escolher"` without identifying which substitute product it selects.
  3. `Column(mainAxisSize: MainAxisSize.min)` without `SingleChildScrollView` can overflow vertically on small viewports or `1.35x` scaling when multiple alternatives exist.
- **Concrete Fix:**
  Replace `ListTile` inside `openChooseOtherSheet` with a scrollable `SingleChildScrollView` + `Row` layout, restore `minimumSize: const Size(88, 48)`, and give each button a product-specific semantic label without duplicating button traits:

```dart
// order_tracking_screen.dart (openChooseOtherSheet)
showCraftBottomSheet<void>(
  context: context,
  builder: (ctx) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.viewPaddingOf(ctx).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Escolha outro substituto',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 12),
          for (final altId in subPrompt.alternativeProductIds)
            if (catalogMap[altId] case final altProd?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 48,
                      child: AppMediaFrame(
                        assetPath: altProd.image,
                        aspectRatio: 1,
                        borderRadius: 8,
                        excludeFromSemantics: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: MergeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(altProd.name, style: Theme.of(ctx).textTheme.titleSmall),
                            Text(
                              Formatters.currency(altProd.effectivePrice),
                              style: Theme.of(ctx).textTheme.bodyMedium?.tabular,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        notifier.resolveOrderSubstitution(
                          orderId: order.id,
                          decision: 'choose_other',
                          chosenProductId: altId,
                        );
                        Navigator.pop(ctx);
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(88, 48),
                      ),
                      child: Semantics(
                        label: 'Escolher ${altProd.name}',
                        child: const ExcludeSemantics(child: Text('Escolher')),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    ),
  ),
);
```

#### [HIGH-06] `_RowLine` in Checkout Summary Overflows Horizontally at `1.35x` Text Scale on Narrow Screens
- **Files & Lines:**
  - [checkout_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/checkout_screen.dart#L334-L363) (`_RowLine`, lines 350–361)
- **Accessibility Defect (WCAG 1.4.4 Resize Text, 1.4.10 Reflow):**
  `_RowLine` places two unwrapped `Text` widgets directly inside `Row(mainAxisAlignment: MainAxisAlignment.spaceBetween)`. At `1.35x` scale (`titleMedium` = `21.6sp`) on `320dp–360dp` screens (inner card width `248dp–288dp`), long item counts (`"Itens (120)"`) or formatted totals (`"- R$ 1.234,56"`) trigger `RenderFlex overflowed`. It also lacks `MergeSemantics`.
- **Concrete Fix:**
  Wrap the row in `MergeSemantics`, constrain `label` with `Expanded` and `value` with `Flexible`, and add `const SizedBox(width: 12)` spacing:

```dart
// checkout_screen.dart (_RowLine)
@override
Widget build(BuildContext context) {
  final style = bold
      ? Theme.of(context).textTheme.titleMedium
      : Theme.of(context).textTheme.bodyMedium;
  return MergeSemantics(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: style)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: (style ?? const TextStyle())
                .copyWith(fontWeight: bold ? FontWeight.w700 : FontWeight.w600)
                .tabular,
          ),
        ),
      ],
    ),
  );
}
```

---

### Medium

#### [MED-01] Missing `Semantics(header: true)` Landmarks & `maxLines: 1` Truncation on Headings / Order Number
- **Files & Lines:**
  - [checkout_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/checkout_screen.dart#L295-L324) (`_CheckoutSection`: fixed `24x24` badge circle at 297–313, `maxLines: 1, overflow: TextOverflow.ellipsis` at 318–319)
  - [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L139-L144) (`'Pedido ${order.orderNumber}'`, `maxLines: 1, overflow: TextOverflow.ellipsis`)
  - [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L186-L191), [L310](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L310), [L379](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L379)
- **Accessibility Defect (WCAG 1.3.1, 1.4.4):**
  None of the in-body section headings emit `header: true` semantics, preventing screen-reader heading navigation; `maxLines: 1` truncates `"Substituição de produtos"` or `"Pedido #SR-48290"` at `1.35x` scale on narrow viewports; and `_CheckoutSection`'s fixed `24x24` badge circle leaves tight margins at `1.35x` (`16.2sp`).
- **Concrete Fix:**
  Wrap section headings in `Semantics(header: true, ...)`, allow wrapping (`maxLines: null`), and use `ConstrainedBox(constraints: const BoxConstraints(minWidth: 26, minHeight: 26))` with padding on `_CheckoutSection`'s badge:

```dart
// checkout_screen.dart (_CheckoutSection header)
Semantics(
  header: true,
  label: 'Etapa $number: $title',
  child: ExcludeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tokens.brandSoft,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: tokens.brandDeep,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    ),
  ),
)
```

#### [MED-02] `ChoiceChip` Horizontal Fade/Truncation at `1.35x` & Missing `ChipThemeData`
- **Files & Lines:**
  - [checkout_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/checkout_screen.dart#L96-L113)
  - [app_theme.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L142-L271)
- **Accessibility Defect (WCAG 1.4.4, 1.4.11, 2.5.8):**
  Flutter's `ChoiceChip` (`RawChip` in `chip.dart:1447-1449`) hardcodes `maxLines: 1, softWrap: false, overflow: TextOverflow.fade` (visible on the lower chips in `test/goldens/checkout_light.png`). At `1.35x` on narrow screens, time slots (`'Hoje, 17h00 – 18h00'`) fade/clip. Furthermore, `AppTheme` defines no `ChipThemeData`, so chips inherit `tokens.borderSubtle` (`1.22:1`/`1.30:1`) and default `materialTapTargetSize` (which shrinks `< 44dp` on Web/Desktop).
- **Concrete Fix:**
  Add `ChipThemeData` in `AppTheme` (`side: WidgetStateBorderSide...`, `materialTapTargetSize: MaterialTapTargetSize.padded`) and replace `ChoiceChip` inside `Wrap` with an accessible multi-line selectable pill (`ConstrainedBox(minHeight: 48)` + `Semantics(button: true, selected: selected, inMutuallyExclusiveGroup: true)`) so time windows wrap cleanly at `1.35x+`.

```dart
// app_theme.dart — add chipTheme inside ThemeData(...)
chipTheme: ChipThemeData(
  materialTapTargetSize: MaterialTapTargetSize.padded,
  backgroundColor: tokens.surface,
  selectedColor: tokens.brandSoft,
  checkmarkColor: effectivePrimary,
  labelStyle: TextStyle(color: tokens.textPrimary, fontSize: 14, fontWeight: FontWeight.w500),
  secondaryLabelStyle: TextStyle(color: tokens.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
  side: WidgetStateBorderSide.resolveWith((states) {
    final selected = states.contains(WidgetState.selected);
    return BorderSide(
      color: selected ? effectivePrimary : tokens.borderControl,
      width: selected ? 1.5 : 1.0,
    );
  }),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(tokens.controlRadius),
  ),
),
```

#### [MED-03] Fixed `height: 24` Timeline Connector Breaks Under `1.35x` Text Wrapping
- **Files & Lines:**
  - [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L347-L355)
- **Accessibility Defect (WCAG 1.4.4):**
  The vertical connector between steps has a hardcoded `height: 24`. When a step label such as `'Substituição aguardando aprovação'` wraps to 2+ lines under `1.35x` scaling, the text column grows taller than `48dp` and leaves vertical gaps in the timeline line.
- **Concrete Fix:**
  Wrap each timeline row in `IntrinsicHeight` (`crossAxisAlignment: CrossAxisAlignment.stretch`) and make the connector `Expanded(child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 20), child: Container(width: 2, ...)))`.

#### [MED-04] Payment `RadioGroup` Leaves All Options Unselected When Store Only Supports Pay-on-Pickup
- **Files & Lines:**
  - [checkout_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/checkout_screen.dart#L23)
  - [checkout_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/checkout_screen.dart#L167-L200)
- **Accessibility Defect (WCAG 3.3.1, 4.1.2, 2.4.3):**
  `_paymentOption` defaults unconditionally to `PaymentOption.pix`. If `state.activeStore.supportsOnlinePayment == false` and `supportsPayOnPickup == true`, no `RadioListTile` matches `_paymentOption`, leaving the radio group visually and semantically unselected while still submitting `PaymentOption.pix`.
- **Concrete Fix:**
  Compute the effective `PaymentOption` against `state.activeStore` capabilities during build/initialization:

```dart
final store = state.activeStore;
final availablePayments = <PaymentOption>[
  if (store.supportsOnlinePayment) ...[PaymentOption.pix, PaymentOption.card],
  if (store.supportsPayOnPickup) PaymentOption.payOnPickup,
];
final effectivePayment = availablePayments.contains(_paymentOption)
    ? _paymentOption
    : (availablePayments.isNotEmpty ? availablePayments.first : _paymentOption);
```

#### [MED-05] `TenantThemeConfig.onPrimary` Luminance Threshold (`0.45`) & Hardcoded Dark Brand Tokens
- **Files & Lines:**
  - [app_tokens.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_tokens.dart#L55-L56) (`> 0.45`)
  - [app_tokens.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_tokens.dart#L141-L145) (hardcoded green Dark tokens)
  - [app_theme.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L28), [L34](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L34), [L138-L140](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L138-L140)
- **Accessibility Defect (WCAG 1.4.3 Contrast Minimum):**
  - The `> 0.45` luminance cutoff is invalid for 4.5:1 contrast (the W3C crossover is `~0.179`). As verified mathematically, `superRapDefault.primaryColor` (`#19A957`) receives white foreground with **3.06:1** contrast (FAIL), and `mercadoAurora.primaryColor` (`#0D9488`) receives white with **3.74:1** contrast (FAIL).
  - `AppTheme` ignores `tenant.onPrimary` and hardcodes `Colors.white` / `0xFF062614`, while `AppBrandTokens.dark` hardcodes SuperRap green (`0xFF5CE096`, `0xFF28C76F`, `0xFF132C1E`) for all tenants, and line 138 contains a dead ternary (`isDark ? tokens.brandDeep : tokens.brandDeep`).
- **Concrete Fix:**
  Compute `accessibleOn(Color bg)` by comparing exact WCAG contrast ratios against `Colors.white` vs `const Color(0xFF062614)`, derive Dark-mode brand accents from `tenant.primaryColor` via `HSLColor` lightness shifting, and remove the dead ternary on `app_theme.dart:138`:

```dart
// app_tokens.dart
static double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

static Color accessibleOn(Color background) {
  const darkInk = Color(0xFF062614);
  return _contrast(Colors.white, background) >= _contrast(darkInk, background)
      ? Colors.white
      : darkInk;
}

Color get onPrimary => accessibleOn(primaryColor);
```

#### [MED-06] Incomplete Automated Accessibility Coverage in `visual_gate_test.dart`
- **Files & Lines:**
  - [visual_gate_test.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/test/visual_gate_test.dart#L41-L95), [L234-L254](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/test/visual_gate_test.dart#L234-L254)
- **Defect:**
  - `iOSTapTargetGuideline` (44x44) is never asserted.
  - Dark mode and scaled mode omit `androidTapTargetGuideline`, `iOSTapTargetGuideline`, and `labeledTapTargetGuideline`; scaled mode only tests `1.3` instead of `1.35` (`main.dart:81`) and does not test narrow `320dp` widths.
  - `OrderTrackingScreen` substitution bottom sheet (`openChooseOtherSheet`) and resolved banner state are untested, and `CheckoutScreen` keyboard `RadioGroup` traversal and narrow `1.35x` summary scrolling are untested.
- **Concrete Fix:**
  Add `iOSTapTargetGuideline`, test `1.35x` at `320x640` and `390x844`, and add dedicated tests for opening `'Escolher outro'` (`meetsGuideline` on the modal sheet), tapping `'Aceitar substituto'` (verifying `liveRegion` node), and `CheckoutScreen` keyboard Tab / Arrow navigation.

---

### Low

#### [LOW-01] Missing `MergeSemantics` on Read-Only Multi-Text Groups, Uncentered Disclaimer & Silent Disabled CTA
- **Files & Lines:**
  - [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L133-L161) (header summary), [L223-L237](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L223-L237) (suggested substitute), [L390-L426](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L390-L426) (order item rows)
  - [checkout_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/checkout_screen.dart#L70-L89) (fulfillment title + address), [L229-L234](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/checkout_screen.dart#L229-L234) (disclaimer), [L248-L261](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/checkout_screen.dart#L248-L261) (disabled CTA)
- **Defect:**
  - Multi-line read-only summary groups expose 2–3 separate focus stops to screen readers instead of 1 merged announcement.
  - `Center(child: Text('Você verá todos os valores antes de confirmar.'))` omits `textAlign: TextAlign.center` when wrapping to 2 lines under `1.35x` scale.
  - When `state.totalCartItems == 0`, `'Confirmar pedido'` is disabled without visible/semantic guidance explaining why.
- **Concrete Fix:**
  Wrap the non-interactive text columns/rows in `MergeSemantics`, add `textAlign: TextAlign.center` to the disclaimer, and render an explanatory helper text / `Semantics(hint: 'Adicione itens ao carrinho para confirmar')` when `totalCartItems == 0`.

#### [LOW-02] Global `TextScaler` Clamp (`1.35x`) vs WCAG 1.4.4 `200%` Text Resize
- **Files & Lines:**
  - [main.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/main.dart#L78-L87) (`maxScaleFactor: 1.35`)
- **Observation:**
  Clamping to `[0.90, 1.35]` matches the project's internal craft constraint, but prevents users with OS font scaling set to `1.5x–2.0x` from reaching WCAG 1.4.4 (`200%`). Once `_RowLine`, `ChoiceChip`, `_CheckoutSection`, and timeline connector fixes are applied, consider testing and raising `maxScaleFactor` toward `1.6`–`2.0` if layout budgets allow.

#### [LOW-03] Explicit `FocusTraversalGroup` Scoping on Chip & Action Groups
- **Files & Lines:**
  - [checkout_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/checkout_screen.dart#L96-L113)
  - [order_tracking_screen.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/checkout/presentation/screens/order_tracking_screen.dart#L243-L280)
- **Observation:**
  The sticky bottom CTA (`'Confirmar pedido'`) in `CheckoutScreen` sits after the `ListView` in the root `Column`, so default Tab traversal naturally reaches it after all sections (no `FocusTraversalOrder` override needed). Wrapping the `ChoiceChip` `Wrap` and the substitution action buttons in `FocusTraversalGroup(policy: OrderedTraversalPolicy() / ReadingOrderTraversalPolicy())` guarantees consistent Tab order even if chips wrap across multiple lines on narrow screens.

---

## Verified WCAG 2.1 Contrast Audit Table

Computed directly from the color definitions in `app_tokens.dart` and `app_theme.dart` (compositing semi-transparent colors over their exact surface):

| Theme | Foreground | Background | Usage | Ratio | Req | Result |
|:---|:---|:---|:---|---:|---:|:---|
| Light | `#18251D` (`textPrimary`) | `#FFFFFF` (`surface`) | Primary body/headings | 15.89:1 | 4.5:1 | PASS |
| Light | `#5D6A62` (`textMuted`) | `#FFFFFF` (`surface`) | Captions / subtitles | 5.67:1 | 4.5:1 | PASS |
| Light | `#126B3A` (`brandDeep`) | `#FFFFFF` (`surface`) | Order total / radio active | 6.58:1 | 4.5:1 | PASS |
| Light | `#126B3A` (`brandDeep`) | `#EAF7EE` (`brandSoft`) | Section badges / resolved banner | 5.97:1 | 4.5:1 | PASS |
| Light | `#FFFFFF` | `#126B3A` (`brandDeep`) | `FilledButton` text | 6.58:1 | 4.5:1 | PASS |
| Light | `#126B3A` (`brandDeep`) | `#FEF3C7` (`warningSoft`) | `OutlinedButton` text in warning card | 5.91:1 | 4.5:1 | PASS |
| Light | `#B45309` (`warning`) | `#FFFFFF` (`surface`) | `'Indisponível'` label | 5.02:1 | 4.5:1 | PASS |
| Light | `#B45309` (`warning`) | `#FEF3C7` (`warningSoft`) | Alert icon | 4.51:1 | 3.0:1 | PASS |
| Light | `#FFFFFF` | `#19A957` (`brandPrimary`) | Timeline check / Switch thumb / `TenantConfig.onPrimary` | 3.06:1 | 3.0 / 4.5 | **FAIL (text)** |
| Light | `#E3EBE5` (`borderSubtle`) | `#FFFFFF` (`surface`) | `ChoiceChip` / input / `OutlinedButton` border | 1.22:1 | 3.0:1 | **FAIL** |
| Light | `#E3EBE5` (`borderSubtle`) | `#FEF3C7` (`warningSoft`) | `OutlinedButton` border in warning card | 1.09:1 | 3.0:1 | **FAIL** |
| Dark | `#EDF5F0` (`textPrimary`) | `#121C16` (`surface`) | Primary body/headings | 15.72:1 | 4.5:1 | PASS |
| Dark | `#9EB0A4` (`textMuted`) | `#121C16` (`surface`) | Captions / subtitles | 7.64:1 | 4.5:1 | PASS |
| Dark | `#5CE096` (`brandDeep`) | `#121C16` (`surface`) | Order total / radio active | 10.44:1 | 4.5:1 | PASS |
| Dark | `#5CE096` (`brandDeep`) | `#132C1E` (`brandSoft`) | Section badges / resolved banner | 8.93:1 | 4.5:1 | PASS |
| Dark | `#062614` (`buttonFg`) | `#28C76F` (`brandPrimary`) | `FilledButton` text (settled) | 7.33:1 | 4.5:1 | PASS |
| Dark | `#5CE096` (`brandDeep`) | `#36270B` (`warningSoft`) | `OutlinedButton` text (settled) | 8.65:1 | 4.5:1 | PASS |
| Dark | `#FBBF24` (`warning`) | `#121C16` (`surface`) | `'Indisponível'` label | 10.45:1 | 4.5:1 | PASS |
| Dark | `#FBBF24` (`warning`) | `#36270B` (`warningSoft`) | Alert icon | 8.66:1 | 3.0:1 | PASS |
| Dark | `#FFFFFF` | `#28C76F` (`brandPrimary`) | Timeline check icon & Switch thumb | 2.21:1 | 3.0:1 | **FAIL** |
| Dark | `0x18FFFFFF` (`borderSubtle`) | `#121C16` (`surface`) | `ChoiceChip` / input / `OutlinedButton` border | 1.30:1 | 3.0:1 | **FAIL** |
| Dark | `0x18FFFFFF` (`borderSubtle`) | `#36270B` (`warningSoft`) | `OutlinedButton` border in warning card | 1.33:1 | 3.0:1 | **FAIL** |

---

## Recommended Automated Accessibility Test Additions

Add the following verification harness in [visual_gate_test.dart](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/test/visual_gate_test.dart) after applying the fixes above:

```dart
testWidgets('OrderTracking substitution sheet & liveRegion meet all a11y guidelines', (tester) async {
  await tester.binding.setSurfaceSize(const Size(320, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final handle = tester.ensureSemantics();
  try {
    final dark = AppTheme.dark(TenantThemeConfig.superRapDefault);
    await tester.pumpWidget(
      _harness(
        key: const ValueKey('tracking_sheet_dark'),
        screen: const OrderTrackingScreen(orderId: 'ord_48290'),
        theme: dark,
        textScale: 1.35,
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await tester.tap(find.text('Escolher outro'));
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(tester.takeException(), isNull);
  } finally {
    handle.dispose();
  }
});
```
