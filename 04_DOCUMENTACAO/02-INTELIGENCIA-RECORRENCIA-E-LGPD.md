# 02 — Inteligência de Reposição v1, Operação & LGPD

## 1. Motor de Previsão de Recompra (`ReplenishmentEngine`)
- **Elegibilidade mínima:** apenas SKUs com **3 ou mais compras** identificadas (PDV + App unificados).
- **Cálculo:** mediana dos intervalos entre compras + dispersão absoluta mediana (MAD).
- **Confiança:** `confidenceScore = (1 - MAD/mediana * 1.15) + bônus_recorrência`, exigindo limiar >= `0.65`.
- **Janela & Linguagem:** sugere apenas próximo da data esperada usando linguagem honesta (*"Pode estar na hora de repor"*), nunca afirmando que acabou. Feedback de **"Ainda tenho"**, **"Adiar"** ou **"Parar sugestões"** retroalimenta o modelo.
- **Cold Start:** clientes novos ou com histórico raso veem ofertas da loja, mais vendidos da região e atalho de listas.

## 2. Compra Programada & Substituição em Separação
- **Compra Programada:** envia lembrete com revisão atualizada de preço/estoque e **nunca realiza cobrança automática** (`auto_charge_allowed = FALSE`).
- **Exceção de estoque:** se o separador sinaliza ruptura, o cliente recebe alerta com janela de 10 minutos para **Aceitar substituto**, **Escolher outro** ou **Remover produto** com ajuste transparente de valor.

## 3. Privacidade por Padrão (LGPD)
- Consentimentos independentes para **Personalização de compras**, **Comunicação promocional**, **Localização opcional** e **Histórico PDV**, iniciados desligados no onboarding e revogáveis/exportáveis a qualquer momento.
