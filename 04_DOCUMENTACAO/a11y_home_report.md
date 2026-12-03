# Relatório de Auditoria de Acessibilidade (WCAG 2.1 / Flutter A11y) — `HomeScreen`

**Data da auditoria:** 2026-12-03  
**Escopo auditado:**
- [`home_screen.dart`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart)
- [`product_card.dart`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart)
- [`app_pressable.dart`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/app_pressable.dart)
- [`app_asset_image.dart`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/app_asset_image.dart)
- [`app_tokens.dart`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_tokens.dart) & [`app_theme.dart`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart)
- Integração direta de shell/overlay e testes automatizados: [`app_router.dart`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/router/app_router.dart), [`main.dart`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/main.dart), [`visual_gate_test.dart`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/test/visual_gate_test.dart)

---

## Resumo Executivo

| Severidade | Quantidade | Categorias Afetadas |
|:-----------|:----------:|:--------------------|
| **Critical** | 3 | Semântica & Leitores de Tela, Foco & Teclado, Testes Automatizados |
| **High** | 5 | Áreas de Toque (`>= 48dp`), Escala de Fonte (`1.35x`), Ordem de Foco (Overlay) |
| **Medium** | 5 | Semântica (Headings, Preço riscado, Labels dinâmicos), Contraste (Dark Switch / Ícones), Escala de Fonte |
| **Low** | 3 | Fallback semântico de imagem, Contraste de borda sutil, Manutenibilidade de tema |
| **Total** | **16** | **Todas as 6 categorias WCAG/Flutter avaliadas** |

### Resultado da Execução de Testes Automatizados (`flutter test test/visual_gate_test.dart`)
- **Status observado:** **2 passaram / 5 falharam** (`Command exited with code 1`).
- **`Home Inteligente passes Light/Dark/1.3x + A11y` FALHOU** em Dark mode (`textContrastGuideline` na linha 72) com razão **2.21:1** no botão `"Revisar e adicionar"` (`#FFFFFF` sobre `#28C76F`).
- Por falhar na verificação de contraste Dark (linha 72), o teste de **Font Scale 1.3x (linhas 80–91) nunca chegou a ser executado**, e `ProductCard` / `Categories` ficaram abaixo da dobra (`844dp` com fonte `Ahem`, visível em `test/goldens/home_light.png`), ocultando defeitos reais de área de toque (`34x40dp`) e clipagem/overflow.

---

## Achados por Severidade

---

## 🔴 CRITICAL

### [C-1] `Semantics(container: false)` + `GestureDetector` funde botões irmãos em `ProductCard` e engole o cabeçalho na `HomeScreen`
- **Categoria:** 1. Semantics e leitores de tela (WCAG 1.3.1, 4.1.2) / 2. Tap targets
- **Arquivos e linhas:**
  - [`app_pressable.dart#L47-L80`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/app_pressable.dart#L47-L80)
  - [`product_card.dart#L52-L60`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L52-L60), [`product_card.dart#L285-L333`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L285-L333)
  - [`home_screen.dart#L112-L181`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L112-L181), [`home_screen.dart#L191-L235`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L191-L235)
- **Defeito:**
  No Flutter, `Semantics(...)` possui `container: false` por padrão (`RenderSemanticsAnnotations` define `isSemanticBoundary = container || properties.identifier != null`), e `GestureDetector` (`RenderSemanticsGestureHandler`) também **não** cria boundary semântico (`isSemanticBoundary == false`).
  1. **Em `ProductCard`:** Os três controles interativos (`Semantics(button: true, label: 'Ver detalhes...')`, botão `-`/lixeira e botão `+` de `_QuantityActionPill`) possuem `container: false` e usam `GestureDetector`. Em `ListView.separated`, todos os três sobem e se fundem no único nó `IndexedSemantics` do card. Como um `SemanticsNode` aceita apenas um `onTap`, **o primeiro handler (`Ver detalhes`) captura o toque de todo o card — usuários de TalkBack/VoiceOver não conseguem focar nem acionar os botões de remover/adicionar unidade** nos cards com `quantityInCart > 0` (`prod_cafe_500` e `prod_leite_int` já vêm na sacola no estado inicial). Além disso, essa fusão esconde os botões `34x40dp` do `androidTapTargetGuideline`.
  2. **No cabeçalho da `HomeScreen` (linhas 112–181):** O `AppPressable` do botão `"Assistente"` (`container: false`) se funde com os irmãos `'Olá, $firstName'` e `'Vamos facilitar suas compras?'` dentro do `IndexedSemantics` do item 0 da `ListView`, fazendo o texto de saudação se comportar como um botão que abre `/assistant`.
  3. **Duplicação de rótulo em `AppPressable`:** Sem `excludeSemantics: true`, o `label` do `Semantics` pai se concatena com os `Text` filhos (ex.: `"Assistente inteligente SuperRap\nAssistente"`, `"Buscar produtos, marcas e ofertas\nBuscar produtos, marcas e ofertas..."`, `"Categoria Laticínios\nLaticínios"`).
  4. **Bypass involuntário de `androidTapTargetGuideline` na pílula de loja (`home_screen.dart:191`):** Por ter `container: false`, a semântica da pílula de `40dp` sobe para o `IndexedSemantics` (`Padding` de largura `0..390`), disparando `_isAtBoundary == true` no `MinimumTapTargetGuideline` e fazendo o teste pular a validação de `48dp`.
- **Correção concreta:**
  Atualizar `AppPressable` (ver correção unificada em `[C-2]`) adicionando `container: true` e `excludeSemantics: widget.excludeChildSemantics` (padrão `true` quando `semanticLabel` substitui o conteúdo, ou `false` com `MergeSemantics` quando os textos internos devem ser lidos), e substituir os `Semantics + GestureDetector` crus em `ProductCard` por `AppPressable` (ou `Semantics(container: true, ...)`).

---

### [C-2] Controles interativos (`AppPressable` e `GestureDetector`) são inacessíveis por teclado físico e Switch Access
- **Categoria:** 5. Foco e navegação por teclado (WCAG 2.1.1, 2.4.7)
- **Arquivos e linhas:**
  - [`app_pressable.dart#L43-L81`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/app_pressable.dart#L43-L81)
  - [`product_card.dart#L55-L60`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L55-L60), [`product_card.dart#L257-L333`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L257-L333)
  - [`home_screen.dart#L131`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L131), [`L191`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L191), [`L244`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L244), [`L418`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L418), [`L479`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L479), [`L562`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L562)
  - [`app_router.dart#L272-L333`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/router/app_router.dart#L272-L333)
- **Defeito:**
  `AppPressable` e os botões em `ProductCard` / barra flutuante `'Minha sacola'` usam apenas `GestureDetector`, sem `Focus`, `FocusNode`, `FocusableActionDetector`, `ActivateIntent` (`Enter` / `Espaço`) ou indicador visual de foco. Ao pressionar `Tab` em um teclado físico ou usar acesso por acionadores (Switch Access), ~80% dos elementos interativos da Home são completamente ignorados (Assistente, Trocar loja, Busca, todos os cards e botões `+`/`-` de produtos, Continue de onde parou, Economize, Categorias e Minha sacola).
- **Correção concreta (`app_pressable.dart`):**
```dart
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
  }) : assert(minSize.minWidth >= 44 && minSize.minHeight >= 44);

  final VoidCallback? onTap;
  final String? semanticLabel;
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
    if (_pressed != value) setState(() => _pressed = value);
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
    final focusColor = Theme.of(context).colorScheme.primary;
    final radius = widget.borderRadius ?? BorderRadius.circular(14);

    return Semantics(
      container: true,
      button: true,
      enabled: isInteractive,
      focusable: isInteractive,
      focused: _focused,
      label: widget.semanticLabel,
      excludeSemantics:
          widget.semanticLabel != null && widget.excludeChildSemantics,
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
            excludeFromSemantics: true,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            onTap: isInteractive ? _activate : null,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: _focused
                    ? Border.all(color: focusColor, width: 2.2)
                    : null,
              ),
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
```
> *Nota:* Se `semanticLabel` for `null` (ex.: quando os textos filhos são agrupados com `MergeSemantics`), `excludeChildSemantics` não descarta a árvore interna. Onde `semanticLabel` é fornecido, `excludeFromSemantics: true` no `GestureDetector` interno + `excludeSemantics: true` no `Semantics` evita anúncios duplicados.

---

### [C-3] Suíte automatizada `visual_gate_test.dart` falha no Dark Mode e deixa sem cobertura a escala `1.35x`, `ProductCard`, `iOSTapTargetGuideline` e teclado
- **Categoria:** 6. Testes automatizados de acessibilidade / 3. Contraste / 4. Escala de texto
- **Arquivos e linhas:**
  - [`visual_gate_test.dart#L19-L95`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/test/visual_gate_test.dart#L19-L95), [`L210-L221`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/test/visual_gate_test.dart#L210-L221)
- **Defeito:**
  1. Ao executar `flutter test test/visual_gate_test.dart`, **5 de 7 testes falham**, incluindo `Home Inteligente passes Light/Dark/1.3x + A11y`. Em `_verifyScreenGate` (linhas 69–72), reaproveitar o mesmo `MaterialApp` trocando `theme: lightTheme` para `theme: darkTheme` com um único `pump(350ms)` conclui o `AnimatedTheme` (200ms) aos 350ms e só então inicia o `AnimatedDefaultTextStyle` interno do `FilledButton` (`Revisar e adicionar`). A captura do `textContrastGuideline` pega o texto ainda branco (`#FFFFFF`) sobre o botão verde-escuro (`#28C76F`) = **2.21:1** (mínimo 4.5:1).
  2. Por abortar na linha 72, o bloco de escala `1.3x` (linhas 80–91) **nunca executa**.
  3. Lacunas adicionais no teste:
     - Testa apenas `textScale: 1.3`, mas `main.dart:81` permite até **`1.35`**.
     - Não verifica `iOSTapTargetGuideline` (`44x44dp`).
     - Não verifica `androidTapTargetGuideline` / `iOSTapTargetGuideline` / `labeledTapTargetGuideline` em Dark mode nem em `1.35x`.
     - Não rola a `HomeScreen` até as seções `Ofertas para você`, `Compre de novo` e `Categorias` (com fonte `Ahem` nos testes, tudo abaixo do Hero Card fica fora da viewport de `844dp`, como confirma `test/goldens/home_light.png`).
     - Não testa estado Cold Start (`isColdStartPreview: true`) nem navegação por teclado (`Tab` + `Enter`).
     - `test/goldens/home_light.png` está desatualizado em relação ao código atual e exibe texto clipado na barra de busca.
- **Correção concreta (`visual_gate_test.dart`):**
```dart
Widget _harness({
  Key? appKey,
  required Widget screen,
  required ThemeData theme,
  double textScale = 1.0,
}) {
  return ProviderScope(
    child: MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 844),
        textScaler: TextScaler.linear(textScale),
        padding: const EdgeInsets.only(top: 44, bottom: 28),
        viewPadding: const EdgeInsets.only(top: 44, bottom: 28),
      ),
      child: MaterialApp(
        key: appKey,
        debugShowCheckedModeBanner: false,
        themeAnimationDuration: Duration.zero,
        theme: theme,
        home: screen,
      ),
    ),
  );
}
```
E no teste da `HomeScreen`, incluir validação após scroll para expor `ProductCard` (inclusive com `quantityInCart > 0` e item indisponível):
```dart
// Após pumpAndSettle() em Light, Dark e 1.35x:
await expectLater(tester, meetsGuideline(textContrastGuideline));
await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

// Rolar Home para validar ProductCard (com stepper ativo) e Categorias:
await tester.drag(find.byType(ListView).first, const Offset(0, -500));
await tester.pumpAndSettle();
expect(tester.takeException(), isNull);
await expectLater(tester, meetsGuideline(textContrastGuideline));
await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
```

---

## 🟠 HIGH

### [H-1] Botões `-` / lixeira e `+` do stepper em `ProductCard` medem `34 x 40 dp` (< 48dp Android / < 44dp iOS)
- **Categoria:** 2. Tap targets (WCAG 2.5.5 / 2.5.8)
- **Arquivo e linhas:** [`product_card.dart#L275-L336`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L275-L336)
- **Defeito:** Quando `quantity > 0`, `_QuantityActionPill` renderiza `Container(height: 40)` com dois `SizedBox(width: 34, height: 40)` para remover/decrementar e incrementar. Ambos violam o mínimo de **48×48dp** (Android) e **44×44dp** (iOS/Web), ficando adjacentes em um card de `172dp`.
- **Correção concreta (`product_card.dart`):**
  Separar a linha de preço da linha do botão/stepper (colocando `_QuantityActionPill` em uma linha dedicada abaixo do preço com `width: double.infinity` dentro do padding do card). Isso permite botões `AppPressable` de **48×48dp** sem espremer o preço em `1.35x`:
```dart
// Em ProductCard (substituindo Row(price, _QuantityActionPill)):
Text(
  Formatters.currency(product.effectivePrice),
  style: (theme.textTheme.titleMedium ?? const TextStyle())
      .copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w700)
      .tabular,
),
const SizedBox(height: 8),
SizedBox(
  width: double.infinity,
  child: _QuantityActionPill(
    quantity: quantityInCart,
    available: product.isAvailable,
    productName: product.name,
    onAdd: onAdd,
    onDecrement: onDecrement,
  ),
),
```
  E no `_QuantityActionPill` (`quantity > 0`):
```dart
return Container(
  constraints: const BoxConstraints(minHeight: 48),
  decoration: BoxDecoration(
    color: tokens.brandSoft,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: tokens.brandPrimary.withValues(alpha: 0.45)),
  ),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      AppPressable(
        onTap: onDecrement,
        semanticLabel: 'Remover uma unidade de $productName',
        minSize: const BoxConstraints(minWidth: 48, minHeight: 48),
        borderRadius: BorderRadius.circular(12),
        child: Center(
          child: Icon(
            quantity == 1 ? LucideIcons.trash2 : LucideIcons.minus,
            size: 17,
            color: tokens.brandDeep,
          ),
        ),
      ),
      Semantics(
        liveRegion: true,
        label: '$quantity ${quantity == 1 ? 'unidade' : 'unidades'} na sacola',
        excludeSemantics: true,
        child: Text(
          '$quantity',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: tokens.brandDeep,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
      AppPressable(
        onTap: onAdd,
        semanticLabel: 'Adicionar mais uma unidade de $productName',
        minSize: const BoxConstraints(minWidth: 48, minHeight: 48),
        borderRadius: BorderRadius.circular(12),
        child: Center(
          child: Icon(
            LucideIcons.plus,
            size: 17,
            color: tokens.brandDeep,
          ),
        ),
      ),
    ],
  ),
);
```

---

### [H-2] Pílula de seleção de loja (`Store Selector Pill`) rebaixa `minHeight` para `40dp` (< 48dp / < 44dp)
- **Categoria:** 2. Tap targets
- **Arquivo e linhas:** [`home_screen.dart#L191-L235`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L191-L235)
- **Defeito:** A linha 195 passa `minSize: const BoxConstraints(minHeight: 40)` para `AppPressable`, reduzindo a área de toque para `40dp` de altura (o conteúdo tem ~`35.5dp` em `1.0x`), violando `androidTapTargetGuideline` (48dp) e `iOSTapTargetGuideline` (44dp).
- **Correção concreta:** Remover `minSize: const BoxConstraints(minHeight: 40)` (mantendo o padrão `48x48dp` de `AppPressable`) e centralizar a pílula dentro do hitbox expandido (ou usar `padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)`).

---

### [H-3] Barra de busca (`Search Bar Pill`) possui `height: 52` fixo e clipa texto quando há quebra de linha
- **Categoria:** 4. Text scaling
- **Arquivo e linhas:** [`home_screen.dart#L244-L280`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L244-L280)
- **Defeito:** `Container(height: 52, ...)` na linha 248 impede crescimento vertical. Conforme observado diretamente no golden `test/goldens/home_light.png`, quando `'Buscar produtos, marcas e ofertas...'` quebra em mais de 1 linha (em telas de `320–360dp` a `1.35x` ou com fonte larga), a linha inferior é cortada verticalmente.
- **Correção concreta:**
```dart
child: Container(
  constraints: const BoxConstraints(minHeight: 52),
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  decoration: BoxDecoration(
    color: tokens.surface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: tokens.borderSubtle),
  ),
  child: Row(
    children: [ ... ],
  ),
),
```

---

### [H-4] Carrosséis horizontais de `ProductCard` travam altura em `SizedBox(height: 344)` e sofrem risco de overflow a `1.35x`
- **Categoria:** 4. Text scaling
- **Arquivos e linhas:**
  - [`home_screen.dart#L325-L348`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L325-L348), [`L376-L403`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L376-L403)
  - [`product_card.dart#L42-L43`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L42-L43), [`L188-L212`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L188-L212)
- **Defeito:** Ambos os carrosséis (`Ofertas para você` e `Compre de novo`) impõem `SizedBox(height: 344)` com `ProductCard(width: 172)`. A `1.35x`: imagem (`137.1dp`) + paddings (`22dp`) + título 2 linhas (`51dp`) + marca/tamanho (`23.6dp`) + preço riscado (`22.7dp`) + espaçamentos (`12dp`) + preço atual espremido ao lado do stepper (`~58dp` em 2 linhas) já somam ~`328–350dp` e ultrapassam `344dp` (e com `reasonFootnote` ou após elevar o stepper para `48dp` de altura, ultrapassam `380dp`).
- **Correção concreta (`home_screen.dart`):**
  Para listas curtas de destaques da Home (5–8 itens), usar `SingleChildScrollView(scrollDirection: Axis.horizontal)` com `IntrinsicHeight` + `Row` (eliminando altura hardcoded e mantendo todos os cards da fileira com a mesma altura), além de escalar levemente a largura do card quando `textScaler > 1.0`:
```dart
final cardWidth = (176 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.25));
HorizontalEdgeFade(
  child: SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < offers.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            ProductCard(
              width: cardWidth,
              product: offers[i],
              quantityInCart: state.cartQuantities[offers[i].id] ?? 0,
              onOpenDetail: () => context.push('/product/${offers[i].id}'),
              onAdd: () => notifier.addToCart(offers[i].id),
              onDecrement: () => notifier.decrementFromCart(offers[i].id),
            ),
          ],
        ],
      ),
    ),
  ),
)
```

---

### [H-5] Barra flutuante `'Minha sacola'` sobreposta ao scroll da `HomeScreen` não define `FocusTraversalGroup` / `FocusTraversalOrder`
- **Categoria:** 5. Foco e navegação por teclado
- **Arquivos e linhas:**
  - [`app_router.dart#L264-L336`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/router/app_router.dart#L264-L336)
  - [`home_screen.dart#L100-L596`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L100-L596)
- **Defeito:** A barra flutuante `'Minha sacola'` (`Positioned` dentro de `Stack` sobre `navigationShell`) não é focável (`GestureDetector` cru) e não utiliza `FocusTraversalGroup` + `FocusTraversalOrder` para garantir ordem explícita antes do primeiro item ou após o último item da lista rolável.
- **Correção concreta (`app_router.dart`):**
```dart
final bodyWithBagBar = FocusTraversalGroup(
  policy: OrderedTraversalPolicy(),
  child: Stack(
    children: [
      FocusTraversalOrder(
        order: const NumericFocusOrder(1),
        child: navigationShell,
      ),
      if (state.totalCartItems > 0)
        Positioned(
          left: 16,
          right: 16,
          bottom: 12,
          child: FocusTraversalOrder(
            order: const NumericFocusOrder(2),
            child: AppPressable(
              semanticLabel:
                  'Abrir minha sacola com ${state.totalCartItems} itens, total ${Formatters.currency(state.cartTotal)}',
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.push('/cart'),
              child: Container(
                constraints: const BoxConstraints(minHeight: 54),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ...
              ),
            ),
          ),
        ),
    ],
  ),
);
```

---

## 🟡 MEDIUM

### [M-1] Semântica fragmentada, preço riscado ambíguo e leitura crua de quantidade em `ProductCard`
- **Categoria:** 1. Semantics e leitores de tela / 3. Informação apenas por estilo/cor
- **Arquivo e linhas:** [`product_card.dart#L52-L220`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L52-L220), [`L305-L313`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L305-L313)
- **Defeito:**
  - O badge `'-16%'` (linha 84) é lido sem explicação (`"-16%"`) e a área de texto/preço (linhas 123–215) não é clicável nem agrupada com `MergeSemantics` (exigindo 4–6 varreduras por card).
  - O preço riscado (linhas 169–178) depende exclusivamente de `TextDecoration.lineThrough` (visual) — leitores de tela anunciam `"R$ 18,90"` e `"R$ 15,90"` em sequência sem indicar qual é o preço anterior e qual é o preço atual.
  - O contador `Text('$quantity')` (linha 305) lê apenas `"1"` sem contexto nem `liveRegion: true`.
- **Correção concreta:**
  Envolver imagem + badge + metadados + preços em um único `AppPressable` (`semanticLabel` completo ou `MergeSemantics` com `Semantics` descritivos nos preços e desconto) deixando apenas `_QuantityActionPill` como botão irmão abaixo:
```dart
// No preço anterior (product_card.dart:169):
if (product.hasActiveOffer)
  Semantics(
    label: 'De ${Formatters.currency(product.price)}',
    excludeSemantics: true,
    child: Text(
      Formatters.currency(product.price),
      style: TextStyle(
        fontSize: 12,
        color: tokens.textMuted,
        decoration: TextDecoration.lineThrough,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  ),
// No preço atual:
Semantics(
  label: product.hasActiveOffer
      ? 'Por ${Formatters.currency(product.effectivePrice)}'
      : Formatters.currency(product.effectivePrice),
  excludeSemantics: true,
  child: Text(Formatters.currency(product.effectivePrice), ...),
),
// No badge de desconto:
Semantics(
  label: '${product.discountPercent}% de desconto',
  excludeSemantics: true,
  child: Text('-${product.discountPercent}%', ...),
),
```

---

### [M-2] Ausência de `Semantics(header: true)` nos títulos da página, seções e bottom sheet
- **Categoria:** 1. Semantics e leitores de tela (WCAG 1.3.1, 2.4.6)
- **Arquivo e linhas:** [`home_screen.dart#L30`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L30), [`L119`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L119), [`L308`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L308), [`L359`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L359), [`L413`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L413), [`L535`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L535), [`L668`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L668), [`L801`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L801)
- **Defeito:** Nenhum título (`Olá, $firstName`, `Sua próxima compra`, `Ofertas para você`, `Compre de novo`, `Continue de onde parou`, `Categorias`, `Alertas recentes`, `Sua loja pronta para o primeiro pedido`) possui `Semantics(header: true)`. Usuários de TalkBack/VoiceOver não conseguem pular entre seções usando o rotor de cabeçalhos.
- **Correção concreta:** Envolver cada título em `Semantics(header: true, child: Text(...))` (ex.: com `headingLevel: 1` na saudação principal e `headingLevel: 2` nas seções).

---

### [M-3] Rótulos semânticos incompletos/incorretos em `Continue de onde parou`, `Economize`, sino de notificações e `'~7d'`
- **Categoria:** 1. Semantics e leitores de tela
- **Arquivo e linhas:** [`home_screen.dart#L166-L179`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L166-L179), [`L418-L476`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L418-L476), [`L479-L529`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L479-L529), [`L686-L724`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L686-L724)
- **Defeito:**
  - `Continue de onde parou` (linha 419) fixa `semanticLabel: 'Abrir sacola em andamento'` mesmo quando `state.totalCartItems == 0` (nesse caso abre a lista de compras) e omite a quantidade de itens e o valor estimado.
  - `Economize com inteligência` (linha 480) fixa `'Ver economia equivalente'` omitindo o detalhe `'Alternativa equivalente no Arroz 5 kg: economize R$ 4,00'`.
  - O botão de notificações (linha 167) tem `tooltip: 'Notificações'` enquanto o `Badge` expõe `'2'` solto sem contexto.
  - Os mini-cards em `_NextPurchaseHeroCard` (linhas 686–724) não usam `MergeSemantics`, e `'~7d'` (linha 712) é lido literalmente como `"til sete d"`.
- **Correção concreta:**
```dart
// Notificações (home_screen.dart:166):
IconButton(
  tooltip: 'Notificações, 2 alertas recentes',
  onPressed: () { ... },
  icon: Badge(
    isLabelVisible: true,
    label: const ExcludeSemantics(child: Text('2')),
    backgroundColor: tokens.brandSolid,
    textColor: Colors.white,
    child: const Icon(LucideIcons.bell, size: 22),
  ),
)

// Continue de onde parou (home_screen.dart:419):
semanticLabel: state.totalCartItems > 0
    ? 'Sacola com ${state.totalCartItems} itens, valor estimado ${Formatters.currency(state.cartTotal)}. Toque para revisar'
    : 'Lista ${state.lists.first.title} com ${state.lists.first.items.length} itens salvos',

// Economize com inteligência (home_screen.dart:480):
semanticLabel:
    'Economize com inteligência. Alternativa equivalente no Arroz 5 kg: economize R\$ 4,00',

// Mini-card em _NextPurchaseHeroCard (home_screen.dart:687):
MergeSemantics(
  child: Container(
    ...,
    child: Column(
      children: [
        AppMediaFrame(...),
        const SizedBox(height: 6),
        Text(previewItems[i].product.name, ...),
        Semantics(
          label: 'Reposição média a cada ${previewItems[i].medianIntervalDays.round()} dias',
          excludeSemantics: true,
          child: Text('~${previewItems[i].medianIntervalDays.round()}d', ...),
        ),
      ],
    ),
  ),
)
```

---

### [M-4] Falha de contraste não-textual no `Switch` em Dark Mode (`2.21:1`) e ícones `brandPrimary` em Light Mode (`2.90:1`–`3.06:1`)
- **Categoria:** 3. Contraste visual e cores (WCAG 1.4.11, 1.4.3)
- **Arquivos e linhas:**
  - [`app_theme.dart#L28`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L28), [`L250-L259`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L250-L259)
  - [`app_tokens.dart#L55-L56`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_tokens.dart#L55-L56), [`L117`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_tokens.dart#L117), [`L141-L145`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_tokens.dart#L141-L145)
  - [`home_screen.dart#L176`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L176), [`L212`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L212)
  - [`product_card.dart#L87`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L87), [`L149`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L149), [`L269`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/product_card.dart#L269)
- **Defeito (com medições WCAG calculadas):**
  - `switchTheme` (`app_theme.dart:252, 256`): usa `Colors.white` no thumb sobre `tokens.brandPrimary` (`#28C76F` no Dark) -> **`2.21:1`** (reprova `>= 3.0:1`). No Light (`#FFFFFF` sobre `#19A957`), é apenas **`3.06:1`** (no limite).
  - `tokens.brandPrimary` (`#19A957` no Light) sobre `canvas` (`#F7F9F7`) = **`2.90:1`** (reprova `>= 3.0:1`), sobre `brandSoft` (`#EAF7EE`) = **`2.78:1`**, e sobre `surface` (`#FFFFFF`) = **`3.06:1`**. Usado em `LucideIcons.mapPin` (`home_screen.dart:212`) e `LucideIcons.sparkles` (`product_card.dart:149`).
  - `AppTheme.light` (`app_theme.dart:28`) ignora `tenant.onPrimary` (`app_tokens.dart:55-56`) e fixa `Colors.white`; igualmente `home_screen.dart:176` e `product_card.dart:87, 269` fixam `Colors.white` sobre `tokens.brandSolid` (seguro nos 3 presets atuais `>= 6.58:1`, mas frágil para tenants white-label futuros).
  - Demais pares de texto em Light/Dark de `SuperRap` atendem `>= 4.5:1` após estabilização (`textPrimary` 15.02–17.09:1, `textMuted` 5.36–8.31:1, `brandDeep` 5.97–11.34:1, `buttonFg` `#062614` sobre `#28C76F` 7.33:1, `warning` sobre `warningSoft` 4.51:1 Light / 8.66:1 Dark).
- **Correção concreta:**
```dart
// app_theme.dart (SwitchThemeData):
switchTheme: SwitchThemeData(
  thumbColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.selected)) {
      return isDark ? const Color(0xFF062614) : Colors.white; // 7.33:1 no Dark
    }
    return tokens.textMuted;
  }),
  trackColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.selected)) {
      return isDark ? tokens.brandPrimary : tokens.brandDeep; // 6.58:1 no Light
    }
    return tokens.borderSubtle;
  }),
),
```
  E trocar `tokens.brandPrimary` para `tokens.brandDeep` em `home_screen.dart:212` e `product_card.dart:149` (elevando contraste de `3.06:1` para **`6.58:1`** no Light e **`10.44:1`** no Dark).

---

### [M-5] Alturas fixas e `maxLines: 1` truncam texto em `1.35x` (`Assistente`, `Store Pill`, Badge Hero, `Categories`, `_ColdStartHeroCard`)
- **Categoria:** 4. Text scaling
- **Arquivos e linhas:**
  - [`home_screen.dart#L135`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L135), [`L218`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L218), [`L552-L593`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L552-L593), [`L655`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L655), [`L813-L827`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/features/home/presentation/screens/home_screen.dart#L813-L827)
- **Defeito:**
  - `Assistente` (`height: 42`, linha 135) usa altura fixa em vez de `constraints: BoxConstraints(minHeight: 44)` + padding vertical.
  - `Store Selector Pill` (`maxLines: 1`, linha 218) e badge `'Baseado no seu histórico de compras'` (`maxLines: 1`, linha 655) sofrem reticências em `1.35x` em telas de `360dp`.
  - `Categories` (`SizedBox(height: 120)`, `width: 100`, `maxLines: 1`, linhas 552–593) trunca nomes longos como `'Higiene e limpeza'` a `1.35x`.
  - `_ColdStartHeroCard` (linhas 813–827) coloca `Expanded(FilledButton('Criar primeira lista'))` e `OutlinedButton('Ver ofertas')` em um `Row` sem quebra, espremendo o botão primário a `1.35x` (ao contrário de `_NextPurchaseHeroCard`, que usa `Wrap`).
- **Correção concreta:** Remover `maxLines: 1` (ou usar `maxLines: 2`) na pílula de loja, badge e categorias (com `IntrinsicHeight` `Row` e largura `108` nas categorias), usar `minHeight` no botão Assistente e converter a linha de botões de `_ColdStartHeroCard` para `Wrap(spacing: 10, runSpacing: 10, ...)`.

---

## 🟢 LOW

### [L-1] `AppMediaFrame` descarta `semanticLabel` no fallback de erro de imagem
- **Categoria:** 1. Semantics e leitores de tela
- **Arquivo e linhas:** [`app_asset_image.dart#L30-L58`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/widgets/app_asset_image.dart#L30-L58)
- **Defeito:** Quando `excludeFromSemantics == false` e `semanticLabel != null`, o `errorBuilder` retorna `Icon(LucideIcons.imageOff)` sem manter o `semanticLabel` (e `TopEdgeFade` na linha 91 torna-se no-op porque `SafeArea` na `HomeScreen` já zera `MediaQuery.paddingOf(context).top`).
- **Correção concreta:** Envolver o `ClipRRect` externo de `AppMediaFrame` com `Semantics(image: true, label: excludeFromSemantics ? null : semanticLabel, excludeSemantics: true)` quando houver `semanticLabel` ou `excludeFromSemantics == true`.

### [L-2] Contraste baixo de borda (`borderSubtle`) em superfícies clicáveis e nota sobre clamp `1.35x`
- **Categoria:** 3. Contraste visual (WCAG 1.4.11) / 4. Text scaling
- **Arquivos e linhas:** [`app_tokens.dart#L122`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_tokens.dart#L122), [`L149`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_tokens.dart#L149), [`main.dart#L79-L85`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/main.dart#L79-L85)
- **Defeito:** `borderSubtle` tem contraste de apenas **1.22:1** no Light (`#E3EBE5` vs `#FFFFFF`) e **1.30:1** no Dark (`#18FFFFFF` vs `#121C16`), e `surface` vs `canvas` tem **1.06:1** (Light) / **1.09:1** (Dark). Para controles interativos contornados (busca, pílula de loja, cards clicáveis), uma borda um pouco mais nítida melhora o reconhecimento por usuários com baixa visão. Adicionalmente, `main.dart:81` limita `textScaler` a `1.35x` (respeita até `1.35x`, mas impede escalas maiores de sistema como `1.5x–2.0x` se exigido por WCAG 1.4.4 estrita).
- **Correção concreta:** Aumentar sutilmente o contraste da borda em inputs/controles interativos (ex.: `#C6D3CA` no Light ou `0x2EFFFFFF` no Dark como `borderControl` para campos/pílulas clicáveis).

### [L-3] Branch ternário redundante em `app_theme.dart`
- **Categoria:** Manutenibilidade de tema / Contraste
- **Arquivo e linha:** [`app_theme.dart#L138`](file:///C:/Users/SnyX/Desktop/SuperRap_Smart_Market/01_APLICATIVO_CLIENTE/lib/core/theme/app_theme.dart#L138)
- **Defeito:** `final effectivePrimary = isDark ? tokens.brandDeep : tokens.brandDeep;` repete `tokens.brandDeep` nos dois ramos. Embora seguro nas cores atuais, obscurece a intenção de contraste independente entre temas.
- **Correção concreta:** Simplificar para `final effectivePrimary = tokens.brandDeep;` (com comentário indicando que `AppBrandTokens.dark` já resolve `brandDeep` para `#5CE096`).
