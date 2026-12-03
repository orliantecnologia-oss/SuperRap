# SuperRap Smart Market — Ecossistema v3.0

> **"Seu supermercado entende o que você precisa."**

Plataforma B2B2C de compras recorrentes inteligentes para redes de supermercados, estruturada com arquitetura modular multi-tenant, motor estatístico de reposição v1, assistente conversacional integrado à plataforma **OpenRouter**, painel administrativo web/tablet dedicado e conformidade nativa com a LGPD.

---

## 📁 Estrutura do Ecossistema

- `01_APLICATIVO_CLIENTE/` — Aplicativo Flutter 3.x do consumidor (todas as **24 telas** dos Blocos 1 a 5 + **Assistente SuperRap** conectado ao OpenRouter, Riverpod, GoRouter, tema Light/Dark composto independentemente, White-Label por tenant, Edge-to-Edge real e acessibilidade verificada).
- `03_PAINEL_ADMIN_BACKEND/`
  - `api/` — API Monólito Modular em Dart (`shelf` + `shelf_router`), Motor de Reposição v1, Gateway OpenRouter configurável em runtime e RFC 7807 `ProblemDetails`.
  - `admin_web/` — Painel Administrativo da Rede (Flutter Web Desktop/Tablet — Arquétipo Enterprise), com Dashboard vs Grupo de Controle (10%), Catálogo & Saúde de Dados, Operação de Separação/Ruptura e **Console de Configuração & Teste OpenRouter**.
  - `sql/001_initial_schema.sql` — DDL PostgreSQL completo multi-tenant com Row-Level Security (RLS), ledger de pedidos, consentimentos LGPD separados e logs de auditoria.
- `04_DOCUMENTACAO/` — Especificação visual (`DESIGN.md`) e arquitetura técnica do projeto.
- `APKS_COMPILADOS/` — Binários Android Release (`--split-per-abi` + `.aab`) assinados com keystore dedicado e R8 ativado.
- `scripts/` — Gerador de assets visuais via OpenRouter Nano Banana 2.1 (`generate_assets.ps1`).

---

## 🚀 Como Executar Localmente

### 1. Subir a API Modular & Gateway OpenRouter (`localhost:8085`)
```powershell
cd 03_PAINEL_ADMIN_BACKEND\api
dart pub get
dart run bin/server.dart
```

### 2. Abrir o Painel Administrativo da Rede (Web)
```powershell
cd 03_PAINEL_ADMIN_BACKEND\admin_web
flutter pub get
flutter run -d chrome
```
Na aba **Inteligência & OpenRouter**, você altera modelo (`google/gemini-3.8-flash`, `deepseek/deepseek-v4.1-flash`, etc.), temperatura, guardrails do prompt e testa a IA ao vivo contra o catálogo real da loja.

### 3. Executar ou Compilar o Aplicativo do Consumidor
```powershell
cd 01_APLICATIVO_CLIENTE
flutter pub get
# Rodar em modo dev com chave OpenRouter via dart-define (sem expor segredo no código):
flutter run --dart-define-from-file=.env.dev
# Compilar APKs Release por ABI + App Bundle:
flutter build apk --release --split-per-abi
flutter build appbundle --release
```
*(No aplicativo em execução, também é possível configurar ou testar sua chave OpenRouter em **Conta -> Assistente SuperRap -> Engrenagem**, onde ela é salva com segurança no `FlutterSecureStorage`.)*
