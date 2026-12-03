# 01 — Arquitetura do Sistema & Integração OpenRouter

## Topologia Modular Multi-Tenant (B2B2C)

```text
[App Consumidor Flutter (24 telas + Assistente IA)]
        │  REST / JSON / RFC 7807 ProblemDetails
        ▼
[API Monólito Modular (Dart Shelf :8085)] ◄──► [Painel Admin da Rede (Web/Tablet)]
   ├── Auth & LGPD Consents                              └── Aba Inteligência & OpenRouter:
   ├── Multi-Tenant Catalog, Preço & Estoque                 * Seleção de modelo
   ├── Motor Estatístico de Reposição v1                     * Temperatura & max_tokens
   ├── Pedidos & Ruptura/Substituição (FSM)                  * Guardrails do prompt
   └── Gateway OpenRouter (/api/v1/ai/assistant)             * Teste ao vivo no catálogo
        │
        ▼
[OpenRouter API (chat/completions & Nano Banana 2.1)]
```

## Diretrizes de Segurança e Confiabilidade
- A IA generativa **nunca** é fonte de preço, estoque ou promoção: o gateway injeta o snapshot real da loja selecionada e da janela de reposição no contexto.
- Segredos do OpenRouter ficam no `.env` do servidor (ou no `FlutterSecureStorage` quando configurados manualmente para testes no aparelho). Nunca há chave hardcoded no código Dart.
- White-label via `TenantThemeConfig` + `AppBrandTokens` (`ThemeExtension`), com cálculo de luminância WCAG automático.
