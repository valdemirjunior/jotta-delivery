# Mudança: atendimento automatizado sai do WhatsApp e vai para o site

**Data:** 26/11/2026
**Complementa:** ESPECIFICACAO-v2.md (seções 6.1, 6.5 e 13.2)
**Situação:** fluxo proposto pelo GG e adotado pelos sócios. Itens marcados **(proposta)** ainda não foram decididos e entram na lista de decisões em aberto.

---

## 1. Resumo

O WhatsApp da loja continua sendo a porta de entrada, mas deixa de ser o lugar onde o atendimento automatizado acontece. Quem quiser comprar recebe um link e faz o pedido na nossa aplicação web, no perfil da loja. Lá existe uma janela de chat em que a IA atende primeiro e chama um atendente humano quando não resolve. Os avisos do pedido passam a ser feitos por notificação push, que é gratuita, em vez de mensagens pagas do WhatsApp.

Quem preferir falar com uma pessoa continua sendo atendido pela loja no WhatsApp, do jeito que já é hoje.

## 2. Motivo da mudança

### 2.1 Custo do WhatsApp oficial

A WhatsApp Cloud API (o caminho oficial da Meta) cobra por mensagem no Brasil. Desde 01/10/2026:

| Tipo de mensagem | Preço por mensagem |
|---|---|
| Utilidade (aviso de pedido, status) | R$ 0,035 |
| Marketing (ex.: lembrete de recompra) | R$ 0,32 |
| Atendimento (resposta ao cliente) | 1.000 grátis por número por mês |

O ponto que mais pesa: **o aviso de pedido passou a ser cobrado mesmo dentro da janela de 24 horas** de conversa. Ou seja, cada pedido gera de 5 a 6 mensagens pagas só de status (seção 6.5 da v2), além de lembretes e campanhas.

Estimativa feita na conversa: **R$ 210 a R$ 300 por loja por mês** só de cobrança da Meta.

### 2.2 Custo dos parceiros (BSP)

Para usar a API oficial sem ser um provedor próprio, é preciso um parceiro, que cobra por cima da Meta:

| Parceiro | Cobrança |
|---|---|
| 360dialog | € 49 por número por mês (plano Partner a partir de € 250/mês com 5 números) |
| Twilio | US$ 0,005 por mensagem |
| Gupshup | US$ 0,001 por mensagem (cerca de R$ 55 por loja) |

O GG achou esses valores caros para o produto.

### 2.3 Ser provedor próprio (Tech Provider) não resolve no curto prazo

Virar Tech Provider da Meta elimina o parceiro, mas exige verificação da empresa no Meta Business, App Review e outras etapas de aprovação. É um caminho demorado e não tira a cobrança por mensagem da própria Meta.

### 2.4 APIs não oficiais foram descartadas

Ferramentas como Evolution API e Z-API são baratas, mas usam o WhatsApp de forma não autorizada. O risco é o **banimento do número da loja**, que é o principal canal de venda dela. Esse risco não é aceitável.

### 2.5 Conclusão

Manter o atendimento automatizado e os avisos dentro do WhatsApp torna o custo por loja alto e variável (cresce com cada pedido). Levando o atendimento para o nosso site:

- a conversa automatizada (IA) acontece num canal nosso, sem cobrança por mensagem;
- os avisos de pedido viram notificação push, que é gratuita;
- o WhatsApp da loja continua com o uso que a loja já faz, sem custo novo.

## 3. Novo fluxo de atendimento

```
Cliente manda mensagem no WhatsApp da loja
        │
        ▼
Mensagem automática:
"Faça seu pedido aqui: [link do catálogo]
 ou responda para falar com um atendente."
        │
   ┌────┴─────────────────────┐
   ▼                          ▼
Quer falar com pessoa      Abre o link
   │                          │
   ▼                          ▼
Atendente da loja          Nossa aplicação web, no perfil da loja
segue no WhatsApp,         (catálogo com o estoque do sistema da loja)
como hoje                     │
                              ▼
                         Monta o carrinho e faz o pedido
                              │
                         Janela de chat no site:
                         IA atende primeiro
                              │
                    Não resolveu? Chama humano
                              ▼
                         Atendente da loja responde
                         pelo painel da loja
```

### 3.1 Mensagem automática no WhatsApp

No começo, a mensagem automática pode ser a **mensagem de saudação gratuita do app WhatsApp Business**, configurada pela própria loja no celular dela. Ela não tem botões, só texto, por exemplo:

> Olá! Faça seu pedido aqui: [link]. Se preferir, responda esta mensagem para falar com um atendente.

Isso dispensa qualquer API paga. O painel da loja fornece o link e o texto sugerido, com a redação do segmento (como já previsto na seção 6.1 da v2).

### 3.2 Atendimento humano no WhatsApp

Se o cliente responder em vez de abrir o link, quem atende é a equipe da loja, no WhatsApp dela, como já acontece hoje. O sistema não participa dessa conversa.

### 3.3 Aplicação web no perfil da loja

O link abre o catálogo da loja na nossa aplicação, com os produtos e o estoque vindos do sistema (ERP/PDV) da loja, conforme a seção 4 da v2. O cliente monta o carrinho e conclui o pedido no checkout normal.

### 3.4 Chat no site: IA primeiro, humano depois

- Uma janela de chat fica disponível no site da loja (catálogo, carrinho e acompanhamento do pedido).
- A **IA atende primeiro**: dúvidas sobre produtos, disponibilidade, frete, prazos, status do pedido e o que for específico do segmento (ex.: receita na farmácia).
- Se a IA não resolver, **chama um atendente humano**, que responde pelo **painel da loja**.
- Modelo de IA leve (ex.: Claude Haiku), com custo de centavos por conversa.

Regras ainda não decididas **(proposta)**:

- **Quando a IA passa para o humano (proposta):** o cliente pede para falar com uma pessoa; a IA não encontra a resposta nos dados da loja; o assunto é reclamação, troca ou estorno; ou o segmento exige (ex.: dúvida sobre medicamento na farmácia vai para o farmacêutico).
- **Se ninguém da loja responder (proposta):** após um tempo de espera (a definir), o chat avisa o cliente e oferece o WhatsApp da loja como alternativa; a loja recebe alerta no painel. Fora do horário de funcionamento, o chat informa o horário e registra a mensagem para a loja responder depois.
- **Avisos ao atendente da loja quando um cliente pede humano (proposta):** notificação push no painel e som no navegador.

### 3.5 Avisos do pedido por notificação push

Os avisos ao consumidor da seção 6.5 da v2 (pedido recebido, confirmado, entregador definido, saiu para entrega, entregue, cancelado e os avisos dos segmentos) passam a ser enviados por **notificação push** do navegador ou do celular, que é gratuita, em vez de templates pagos do WhatsApp.

Pontos ainda não decididos **(proposta)**:

- **Cliente que não aceitar notificações (proposta):** o acompanhamento continua disponível na página do pedido (link salvo); avaliar um único aviso por SMS ou WhatsApp só para o código de entrega, se necessário.
- **Código de entrega (proposta):** mostrado na página do pedido e na notificação; continua valendo a regra de passar o código só na entrega (seção 8.5 da v2).

## 4. O que muda na ESPECIFICACAO-v2

| Seção da v2 | Como era | Como fica |
|---|---|---|
| 1 (visão geral) | Avisos automáticos no WhatsApp para o cliente final | Avisos por notificação push; chat com IA no site |
| 6.1 Chegada pelo WhatsApp | Saudação do WhatsApp Business com o link | Mantido, com a opção "responda para falar com um atendente" no texto |
| 6.5 Avisos ao consumidor | Templates pagos do WhatsApp | Notificação push |
| 7 Painel da loja | Sem atendimento de chat | Nova área de atendimento: conversas do chat que a IA passou para humano |
| 13.2 WhatsApp Cloud API | Templates de consumidor (`pedido_*`, segmentos) | Templates de consumidor deixam de ser necessários |
| 14 Fase 1, item 1.7 | Avisos ao consumidor pelo WhatsApp | Avisos por push + chat com IA e passagem para humano |

**Fora do escopo desta mudança (decisão em aberto):** as mensagens do sistema para **entregadores** (nova corrida com botão ACEITO), **vendedores**, **donos de loja** (relatórios, contrato, mensalidade) e o **código de verificação** de login continuam descritos na v2 como WhatsApp. Se também vão para push ou outro canal ainda precisa ser decidido pelos sócios.

## 5. Coerência com as decisões já tomadas

- **Produto só de delivery:** o chat é atendimento do pedido, não gestão da loja.
- **Integrado ao sistema da loja:** a IA responde com base no catálogo e no estoque vindos do ERP/PDV da loja.
- **Sistema único com perfil de segmento:** o chat é parte do núcleo; cada perfil de segmento ajusta o que a IA pode responder e quando passa para humano (ex.: farmácia e receita).

## 6. Novas decisões em aberto

Para incluir na seção 15 da v2:

1. Regras de quando a IA passa para o atendente humano.
2. Tempo máximo de espera por um humano e o que acontece se ninguém responder.
3. O que fazer com clientes que não aceitam notificação push.
4. Se entregadores, vendedores e donos de loja também saem do WhatsApp (e para qual canal).
5. Se, mais tarde, vale migrar a mensagem de saudação para a API oficial com botões (custo x experiência).
