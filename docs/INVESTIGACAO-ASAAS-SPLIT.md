# Investigação: split da taxa de conveniência no Asaas

**Data:** 02/12/2026 · **Tarefa:** #3 · **Situação:** leitura da documentação feita; falta o teste no sandbox (seção 5).

**Pergunta da tarefa #3** (decisão 2 do contrato de dados): o Asaas atende às duas exigências?

1. A taxa de conveniência (R$ 1,99) chega **inteira** para a Jotta.
2. A taxa do cartão (e do Pix) sai **só da parte da loja** (ou vira acréscimo do cliente), nunca da Jotta.

**Resposta curta:** pela documentação, **sim para as duas**, desde que a cobrança seja criada na conta Asaas da loja e a Jotta entre no split com valor fixo. Falta confirmar no sandbox o estorno parcial e uma pergunta ao Asaas sobre contas fora do "arranjo" (seção 3).

## 1. Como o split do Asaas funciona

Trechos da documentação oficial (lida em 02/12/2026):

- A cobrança fica na conta de quem a cria, e o split é calculado **depois das taxas do Asaas**: "O Split é calculado sobre o `netValue`, ou seja, o valor da cobrança após o desconto das taxas aplicáveis." ([Split de pagamentos](https://docs.asaas.com/docs/split-de-pagamentos))
- Com valor fixo, o recebedor recebe o valor pedido: no exemplo com `fixedValue: 20.00`, "a primeira carteira recebe R$ 20,00". ([Split em cobranças avulsas](https://docs.asaas.com/docs/split-em-cobrancas-avulsas))
- O que sobra fica com quem emitiu: "o saldo líquido não destinado aos recebedores permanece na conta que criou a cobrança." (mesma página)
- Cada recebedor precisa ter conta Asaas, e não se informa o `walletId` da própria conta que cria a cobrança. ([Split de pagamentos](https://docs.asaas.com/docs/split-de-pagamentos))

## 2. O que isso significa para o Jotta

| Exigência | Como fica | Atende? |
|---|---|---|
| Dinheiro do pedido na conta da loja | A cobrança é criada **na conta Asaas da loja** (`payment_account_id`). O líquido fica lá | Sim |
| Taxa de conveniência inteira para a Jotta | Split com `fixedValue` de 1,99 para a carteira da Jotta, tirado do valor líquido | Sim |
| Taxa do Pix e do cartão só da loja | O Asaas desconta as taxas do valor bruto; o split sai do líquido; então a taxa pesa só no saldo que fica com a loja | Sim |
| Taxa de entrega inteira para a loja | Fica no saldo da loja, como os produtos | Sim |

Exemplo com Pix (taxa do Asaas ilustrativa de R$ 1,99 por Pix; o valor real depende do plano da loja):

```
Pedido: produtos R$ 138,90 + entrega R$ 6,00 + conveniência R$ 1,99 = R$ 146,89 (o cliente paga)
Asaas desconta a taxa do Pix:                        146,89 − 1,99 = 144,90 (netValue)
Split fixo para a Jotta:                                              −  1,99  (chega inteiro)
Fica na conta da loja:                                                  142,91
```

### Cartão parcelado

No cartão parcelado cada parcela é uma cobrança com o seu split ([Split em parcelamentos](https://docs.asaas.com/docs/split-em-parcelamentos)):

- `fixedValue: 1.99` repete o valor **em cada parcela** (3x daria R$ 5,97 para a Jotta). **Não usar.**
- `totalFixedValue: 1.99` divide o total entre as parcelas (0,66 + 0,66 + 0,67). **Usar este.**

O acréscimo do parcelamento quando a loja repassa a taxa ao cliente (`acrescimo_cartao_cents`) entra no valor cobrado e fica com a loja, que é quem paga a taxa.

### Riscos que o código precisa tratar

- **Líquido menor que o split:** o split é validado contra o `netValue`. Se não couber, o Asaas bloqueia o valor (`PAYMENT_SPLIT_DIVERGENCE_BLOCK`, 2 dias úteis para corrigir) e depois cancela o split. Com pedido mínimo (R$ 30 na loja de teste) não acontece, mas o servidor deve recusar pedido cujo total não cubra as taxas mais R$ 1,99.
- **Antecipação:** se a loja antecipar recebíveis, o líquido cai. Com R$ 1,99 fixo o risco é pequeno, mas o webhook de bloqueio precisa avisar a Jotta.
- **Habilitação:** contas que nunca usaram split precisam liberar a criação (Integrações › Segurança); sem isso a API responde `invalid_action`.
- **Webhooks:** `PAYMENT_SPLIT_DONE` chega uma vez por split liquidado (no parcelado, um por parcela). Status do split: `PENDING`, `AWAITING_CREDIT`, `DONE`, `CANCELLED`, `REFUSED`, `REFUNDED`.

## 3. Conta da loja: subconta da Jotta (decidido em 04/12/2026)

A Jotta precisa criar a cobrança **na conta da loja**, o que exige a chave de API daquela conta. Há dois caminhos:

| Caminho | Como funciona | Observação |
|---|---|---|
| **A. Loja como subconta da Jotta** (recomendado) | A Jotta cria a conta Asaas da loja pela API (subconta, no CNPJ e com a conta bancária da loja). A Jotta guarda a chave da subconta e recebe o `walletId` na criação | É o modelo que o Asaas documenta para plataformas. O dinheiro é da loja (saldo e saques próprios); a Jotta é a conta raiz e recebe o split dentro do "arranjo" |
| **B. Loja com conta Asaas própria** | A loja já tem conta e entrega uma chave de API para a Jotta | A documentação cita uma "lista de carteiras autorizadas a receber split fora do arranjo" (`WALLET_REMOVED_FROM_OUTSIDE_ARRANGEMENT_ALLOW_LIST`), mas não explica como a Jotta entra nela. **Perguntar ao Asaas** antes de prometer este caminho |

**Decisão (Jonatan, 04/12/2026): caminho A.** Cada loja ganha uma subconta Asaas criada pela Jotta via API, no CNPJ e com a conta bancária da loja; `stores.payment_account_id` guarda o id dessa subconta e a chave dela fica no cofre de segredos. O GG confirma na revisão deste PR.

Com o caminho A, a conta raiz da Jotta precisa existir antes do piloto (já previsto: CNPJ da Jotta, plano do MVP seção 7).

## 4. Estorno

- **Total:** "As contas que receberam valores pelo Split terão as respectivas transferências revertidas." ([FAQ do split](https://docs.asaas.com/docs/faq-do-split)). Ou seja, num estorno total (ex.: "falta produto"), os R$ 1,99 **voltam** da carteira da Jotta.
- **Parcial:** a documentação não diz a regra. O estorno devolve `refundedSplits` com o valor tirado de cada split, e só vale quando `done` for verdadeiro e o estorno estiver `DONE` ([Estornos](https://docs.asaas.com/docs/estornos)). **Testar no sandbox.**

**Regra de negócio para os sócios decidirem:** no estorno total, a Jotta devolve a taxa de conveniência ao cliente? Pelo Asaas ela volta sozinha. Se a ideia for ficar com ela em algum caso (ex.: cancelamento pelo cliente), o estorno teria de ser parcial, deixando R$ 1,99 de fora. Sugestão: **devolver sempre no MVP** (é o mais simples e o mais justo com o cliente), e registrar em `convenience_fees` só taxas de pedidos não estornados.

## 5. O que falta (teste no sandbox, no começo do M3)

Com uma conta de sandbox da Jotta e uma subconta de loja criada pela API:

1. Pix de R$ 146,89 com split fixo de 1,99: conferir que a Jotta recebe 1,99 e a loja o resto menos a taxa.
2. Cartão em 3x com `totalFixedValue: 1.99`: conferir a soma das três parcelas.
3. Estorno total e estorno parcial: conferir `refundedSplits` e o saldo da Jotta.
4. Webhooks `PAYMENT_RECEIVED`, `PAYMENT_SPLIT_DONE` e de bloqueio por divergência.

Para isso, alguém dos sócios cria a conta de **sandbox** do Asaas (gratuita, em sandbox.asaas.com) e guarda a chave como variável de ambiente, nunca no repositório.
