# Contrato de dados (rascunho)

**Data:** 01/12/2026 · **Tarefa:** #4 · **Situação:** aprovado no encontro de 01/12/2026 (seção 11). Depois de aprovado, só muda por pull request revisado pelos dois.

**Base:** [ESPECIFICACAO-v2.md](ESPECIFICACAO-v2.md) (seções 4.4, 5 e 6.4), [PLANO-DESENVOLVIMENTO-MVP.md](PLANO-DESENVOLVIMENTO-MVP.md) e as decisões de 01/12/2026. Protótipo das telas: https://claude.ai/artifact/EFjfAFg8xCtsVqqrNnBX9X

---

## 1. O que é este documento

É o "formato padrão" que liga as duas partes do sistema:

- **As telas (GG)** mostram e enviam dados neste formato.
- **A parte de trás (Jonatan)** guarda, busca no sistema da loja e cobra neste formato.

Combinado isto, cada um trabalha no seu lado sem esperar o outro: o GG constrói as telas com os **dados de teste** da seção 9, e o Jonatan liga o banco, o conector e o pagamento por trás.

Aqui entra só o que o **MVP** usa. Tabelas de fases futuras (rede de entregadores, vendedores, farmácia etc.) continuam descritas na especificação v2 e ficam de fora.

## 2. Convenções

| Regra | Exemplo |
|---|---|
| Dinheiro sempre em **centavos**, número inteiro, campo terminado em `_cents` | R$ 189,90 → `18990` |
| Datas com fuso (`timestamptz`), gravadas em UTC, mostradas no horário de Brasília | `2026-12-01T16:38:00Z` |
| Identificadores internos em **UUID** | `id` |
| Identificador no sistema da loja em `external_id` (texto) | código do produto no sistema da loja |
| Nomes de campos em português, sem acento, `snake_case` | `taxa_entrega_cents` |
| Valores fixos (enum) em minúsculas, sem acento | `pix`, `cartao`, `na_loja` |
| Toda tabela de loja tem `store_id`, e o acesso é limitado pela loja (RLS) | |

## 3. Loja

### 3.1 `stores`
| Campo | Tipo | Observação |
|---|---|---|
| id | uuid | |
| slug | texto | endereço da vitrine, ex.: `amigofiel` |
| nome_fantasia, razao_social, cnpj | texto | vêm do sistema da loja quando der |
| endereco, location | texto, ponto | |
| whatsapp | texto | usado no chat e nos botões "WhatsApp da loja" |
| logo_url | texto | |
| segment | enum | só `racao_pet` no MVP |
| status | enum | `ativa` · `suspensa` · `cancelada` |
| delivery_aberto | bool | botão "abrir/pausar delivery" do painel |
| payment_account_id | texto | conta da loja no gateway |

### 3.2 `store_settings` (tela Configurações)
| Campo | Tipo | Observação |
|---|---|---|
| horario | json | dias abertos, abre e fecha. Ex.: `{"dias":["seg",…,"sab"],"abre":"08:00","fecha":"19:00"}` |
| pedido_minimo_cents | int | 0 = sem mínimo |
| entrega_ativa, retirada_ativa | bool | |
| taxa_entrega_modo | enum | `fixa` · `bairro` |
| taxa_entrega_cents | int | quando `fixa` |
| taxa_por_bairro | json | quando `bairro`: `[{"bairro":"Centro","cents":500}]` |
| entrega_gratis_acima_cents | int | 0 = nunca |
| aceita_pix, aceita_cartao, aceita_na_loja | bool | `na_loja` só vale para retirada |
| parcelas_max | int | 1 = só à vista |
| taxa_cartao_paga_por | enum | `loja` · `cliente` (a Jotta nunca paga) |
| sync_intervalo_min | int | 15, 30 ou 60 |
| margem_estoque | int | sai da vitrine quando o estoque ficar menor ou igual a este número |
| busca_foto_automatica | bool | permissão do lojista para buscar foto pelo código de barras |
| aviso_som, aviso_push, aviso_atendimento | bool | |

### 3.3 `store_integrations`
Igual à especificação v2 (seção 5.2): nível (`api` · `arquivo` · `manual`), provider (nome do sistema da loja), referência às credenciais no cofre de segredos, frequência, última sincronização, status e último erro. Mais:

| Campo | Tipo | Observação |
|---|---|---|
| le_clientes | bool | o sistema da loja deixa a Jotta conferir o cadastro de clientes? Libera o cupom "só clientes cadastrados" |

### 3.4 Acesso e configuração da Jotta
Tabelas da base (tarefa #6) que o contrato ainda não listava. Proposta junto com o PR do banco.

| Tabela | Campos | Observação |
|---|---|---|
| `profiles` | id (= usuário do Supabase Auth), nome, telefone, email | criada sozinha no cadastro. Só lojista, equipe e admin têm conta; o cliente da vitrine não |
| `user_roles` | user_id, papel (`admin` · `dono` · `equipe`), store_id | uma pessoa pode ter mais de um papel. `admin` (sócios da Jotta) não tem loja; `dono` e `equipe` sempre têm |
| `segments` | codigo (`racao_pet`), nome, ativo, modulos (json) | o admin liga o segmento quando o módulo fica pronto |
| `settings` | taxa_conveniencia_cents (199), atualizado_em | configuração global, uma linha só, editável só pelo admin |

Quem pode o quê:

| | Visitante da vitrine | Equipe | Dono | Admin |
|---|---|---|---|---|
| Ver loja ativa e a configuração dela | sim | sim | sim | sim |
| Ver loja suspensa ou cancelada | não | a sua | a sua | todas |
| Ver `payment_account_id` | não | não | não | só pelo servidor |
| Editar loja e configuração | não | não | a sua (menos slug, segmento, status e conta do gateway) | todas |
| Criar loja, dar papéis, mudar a taxa de conveniência | não | não | não | sim |

## 4. Catálogo

### 4.1 `categories`
id, store_id, nome, grupo (ex.: `Cães`, `Gatos`, `Mais categorias`; opcional), ordem, external_id.

### 4.2 `products`
| Campo | Tipo | Observação |
|---|---|---|
| id, store_id, category_id | uuid | |
| external_id | texto | código no sistema da loja |
| gtin | texto | código de barras; usado para buscar foto |
| nome, marca, descricao | texto | vêm do sistema da loja |
| preco_cents | int | vem do sistema da loja |
| estoque_qtd | numérico | nulo no nível manual |
| estoque_atualizado_em | timestamptz | |
| mostrar_no_delivery | bool | o lojista pode esconder; produto novo entra `true` |
| disponivel | bool | calculado: mostrar_no_delivery e estoque acima da margem |
| volta_em, volta_texto | timestamptz, texto | "volta amanhã às 10h" |
| foto_url | texto | |
| foto_origem | enum | `sistema` · `propria` (enviada pelo lojista) · `achada` (sugestão aceita) · `nenhuma` |
| foto_sugerida_url | texto | sugestão ainda não confirmada; nunca aparece na vitrine |
| novo_desde | timestamptz | preenchido quando o produto entrou pelo "Atualizar"; mostra a etiqueta NOVO |
| source | enum | `api` · `arquivo` · `manual` |
| atributos_segmento | json | ração/pet: `peso_embalagem_g`, `duracao_estimada_dias`, `medicamento_veterinario` (bloqueado no MVP) |

### 4.3 Resumo do "Atualizar" (resposta da sincronização)
```json
{
  "conferidos": 148,
  "alterados": 3,
  "esgotados": [{"product_id": "…", "nome": "Sachê para gatos 85 g"}],
  "novos": [{"product_id": "…", "nome": "Bebedouro automático"}],
  "terminado_em": "2026-12-01T16:40:00Z"
}
```
Cada sincronização também grava uma linha em `inventory_sync_log` (especificação v2, seção 5.2).

## 5. Pedido

### 5.1 `orders`
| Campo | Tipo | Observação |
|---|---|---|
| id | uuid | |
| numero | int | sequencial por loja (#1042) |
| store_id | uuid | |
| cliente_nome, cliente_telefone | texto | sem conta no MVP |
| cliente_documento_hash | texto | só quando usou cupom de cliente cadastrado |
| tipo | enum | `entrega` · `retirada` |
| endereco | json | cópia do endereço, só na entrega |
| observacao | texto | |
| subtotal_cents | int | soma dos itens |
| taxa_entrega_cents | int | definida pelo proprietário da loja (pode ser 0); 0 na retirada; vai inteira para a loja |
| desconto_cents | int | do cupom |
| coupon_id | uuid | opcional |
| taxa_conveniencia_cents | int | da Jotta; copiada da configuração no momento do pedido |
| acrescimo_cartao_cents | int | só quando a loja repassa a taxa do cartão ao cliente |
| total_cents | int | subtotal + entrega + conveniência + acréscimo − desconto |
| forma_pagamento | enum | `pix` · `cartao` · `na_loja` |
| parcelas | int | 1 se não for cartão |
| status_pagamento | enum | `pendente` · `pago` · `estornado` · `estorno_parcial` · `a_combinar` (pago na loja) |
| status | enum | ver 5.3 |
| codigo_entrega_hash | texto | o código (ex.: 4827) nunca é guardado em texto puro |
| entregador_nome | texto | opcional; anotado pela loja ao marcar "saiu para entrega" (sem cadastro de entregador no MVP) |
| motivo_cancelamento | texto | ex.: `falta_produto`, `recusado_pela_loja` |
| fechado_por | enum | só pedido pago na loja: `loja` · `cliente` · nulo (sem confirmação = sem cobrança) |
| entregue_confirmado_por | enum | entrega: `loja_codigo` (loja digitou o código) · `cliente` ("Recebi meu pedido") · nulo enquanto em aberto |
| codigo_tentativas | int | tentativas erradas da loja ao digitar o código; bloqueia depois de 5 **(proposta)** |
| avaliacao | int | 1 a 5, interna |
| external_order_id, external_sync_status | texto | pedido no sistema da loja |
| criado_em, concluido_em | timestamptz | |

### 5.2 `order_items`
order_id, product_id, nome (cópia), quantidade, preco_unit_cents, total_cents, status_item (`ok` · `removido`).

### 5.3 Etapas (`status`)
```
Entrega:  recebido → em_separacao → saiu_para_entrega → entregue
Retirada: recebido → em_separacao → pronto_para_retirar → retirado
Antes de sair/retirar, qualquer etapa → cancelado
```
- Pedido Pix ou cartão só vira `recebido` depois do pagamento confirmado pelo gateway. Pedido `na_loja` vira `recebido` na hora.
- `em_separacao → saiu_para_entrega`: a loja usa "Mandar para o entregador" (mensagem pronta no WhatsApp da loja, **sem o código**) ou marca direto. No MVP não há tela de entregador.
- `saiu_para_entrega → entregue`: **(a)** a loja digita o código que o cliente informou ao entregador e o entregador repassou (tentativas limitadas), ou **(b)** o próprio cliente toca em "Recebi meu pedido" na vitrine. O que vier primeiro, gravado em `entregue_confirmado_por`.
- Pedido em `saiu_para_entrega` sem confirmação aparece para o cliente como **"pedido em aberto"** na vitrine (pelo histórico do navegador) e **não bloqueia** um pedido novo.
- `pronto_para_retirar → retirado`: a loja confirma no balcão (com o código) ou, no pago na loja, pelo botão "Fechar pedido".
- Cada mudança grava uma linha em `order_events` (quem, quando, de qual etapa para qual).

## 6. Pagamento e taxas da Jotta

### 6.1 `payments`
id, order_id, provider, provider_payment_id, metodo (`pix` · `cartao`), valor_cents, parcelas, status, pix_copia_cola, pix_expira_em (15 minutos), splits, criado_em.

`splits` (json) sempre com duas partes:
```json
[
  {"destino": "loja",  "conta": "<payment_account_id>", "cents": 13890},
  {"destino": "jotta", "conta": "<conta Jotta>",        "cents": 199}
]
```
A taxa de entrega entra inteira na parte da loja: no MVP ela é responsabilidade do proprietário, que define o valor e acerta com os entregadores dele. A Jotta não recebe nem paga nada da entrega. A taxa do cartão sai só da parte da loja (ou entra como acréscimo do cliente). A parte da Jotta chega inteira.

### 6.2 `refunds`
payment_id, valor_cents, motivo, status, provider_refund_id.

### 6.3 `convenience_fees` (extrato Jotta)
| Campo | Tipo | Observação |
|---|---|---|
| id, store_id | uuid | |
| order_id | uuid | **único**: uma taxa por pedido, nunca duas |
| valor_cents | int | |
| origem | enum | `split` (pago no app, já recebido) · `na_loja` (vai para a mensalidade) |
| registrada_por | enum | `pagamento` · `loja_fechou` · `cliente_confirmou` |
| status | enum | `recebida` · `a_cobrar` · `cobrada` |
| criado_em | timestamptz | |

Pedido pago na loja sem fechamento da loja e sem confirmação do cliente **não gera linha**.

## 7. Cupons

### 7.1 `coupons`
| Campo | Tipo | Observação |
|---|---|---|
| id, store_id | uuid | |
| codigo | texto | digitado pelo lojista, maiúsculo, único por loja |
| tipo | enum | `percentual` · `valor` · `frete_gratis` |
| valor | int | percentual (ex.: 15) ou centavos (ex.: 1000) |
| escopo | enum | `loja` · `categorias` · `produtos` |
| categoria_ids, produto_ids | uuid[] | conforme o escopo |
| pedido_minimo_cents | int | |
| valido_ate | timestamptz | nulo = sem prazo |
| limite_usos | int | nulo = sem limite |
| so_cadastrados | bool | exige `store_integrations.le_clientes` |
| um_por_cliente | bool | só com `so_cadastrados` |
| ativo | bool | |
| usos | int | contador |

### 7.2 `coupon_redemptions`
coupon_id, order_id, desconto_cents, cliente_documento_hash (só com `so_cadastrados`), criado_em.

## 8. Chat e atendimento

### 8.1 `conversations`
id, store_id, order_id (opcional), cliente_nome, status (`ia` · `aguardando_loja` · `respondida` · `encerrada`), motivo_passagem (`pedido_cliente` · `sem_resposta` · `troca_reclamacao` · `saude`), criado_em, atualizado_em.

### 8.2 `messages`
conversation_id, autor (`cliente` · `ia` · `loja`), texto, cards (json com product_ids, opcional), criado_em.

### 8.3 `unanswered_questions`
store_id, pergunta (normalizada), vezes, resposta_da_loja (texto; quando preenchida, a IA passa a usar), atualizado_em.

## 9. Interfaces trocáveis

Cada uma tem uma versão de verdade e uma **de teste** (falsa), para o GG trabalhar nas telas antes do conector e do gateway existirem.

### 9.1 `InventoryConnector` (sistema da loja)
O Jotta não depende de um sistema específico: cada sistema de loja ganha o seu conector, e todos respondem a estas mesmas funções. Sem API, vale o conector de planilha ou o manual; se nada servir, os sócios buscam outra saída.
```
listarProdutos(desde?)            → produtos com external_id, gtin, nome, marca, categoria, preço, estoque, foto
consultarEstoque(external_ids)    → quantidades atuais
enviarPedido(order)               → external_order_id (como pré-venda paga, se o sistema permitir)
cancelarPedido(order)             → ok
clienteCadastrado(cpf ou telefone) → true/false (sem devolver dados do cliente)
```

### 9.2 `PaymentProvider` (gateway)
```
criarPix(order, splits)                    → pix_copia_cola, qr, expira_em
criarCartao(order, token, parcelas, splits) → aprovado/recusado (o cartão vira token no campo seguro do gateway)
estornar(payment, valor_cents)             → ok
webhook(evento)                            → pago | recusado | estornado (idempotente)
```

### 9.3 `NotificationProvider` (push)
```
enviar(destino, titulo, texto, link) → ok
```

### 9.4 `ChatProvider` (IA)
```
responder(conversa, ultimas_mensagens) → texto, cards?, passar_para_loja?
```
Ferramentas que a IA pode chamar: `buscar_produto`, `ver_meu_pedido`, `info_da_loja`, `colocar_na_sacola`, `chamar_atendente`.

## 10. Dados de teste

Uma loja de exemplo, a mesma do protótipo, para os dois usarem:

- **Loja:** Pet Shop Amigo Fiel (`amigofiel`), segmento `racao_pet`, seg a sáb das 8h às 19h, pedido mínimo R$ 30,00, entrega fixa R$ 6,00, retirada ativa, Pix + cartão até 3x + pagar na loja.
- **Categorias:** Cães (Ração, Ração premium, Petiscos), Gatos (Ração, Ração premium, Areia), Saúde e higiene, Brinquedos, Roupas, Artigos p/ pet, Outras categorias.
- **Produtos:** os do protótipo (sacos de ração das Marcas A, B e C, areia, sachê, petisco, shampoo, coleira etc.), com alguns sem foto, um esgotado e dois "novos".
- **Cupons:** BEMVINDO (R$ 10, toda a loja), RACAO15 (15% em Ração, até 100 usos), FRETEZERO (frete grátis acima de R$ 80, desligado).
- **Pedidos:** um em cada etapa, incluindo um pago na loja pronto para retirar.

O Jonatan transforma isso em um arquivo de dados iniciais (seed) do banco.

## 11. Decisões do encontro (01/12/2026)

1. **Nomes no código em português**, sem acento, como neste documento, em todo o banco e no contrato. Palavras do próprio Next.js e do Supabase continuam em inglês.
2. **Gateway: Asaas.** O Jonatan confirma na tarefa #3 que o Asaas atende às duas exigências: a taxa de conveniência chega inteira para a Jotta e a taxa do cartão sai só da parte da loja. A conta da Jotta no Asaas fica no **CNPJ da Jotta, que os sócios vão abrir**. Até lá, o desenvolvimento usa o ambiente de testes (sandbox) do Asaas.
3. **Cliente: só nome e telefone dentro de cada pedido** (`orders.cliente_nome`, `orders.cliente_telefone`). A ficha de cliente separada (`customers`) fica para quando vierem o lembrete de recompra ou o login.
4. **Conectores:** construídos no próprio jotta-delivery, numa pasta separada e seguindo a interface `InventoryConnector`, para o Jotta Atende poder reaproveitar depois. Onde ficam no futuro se decide quando o Jotta Atende precisar; não trava o MVP.
5. **Dados de teste:** o Jonatan monta o arquivo de dados iniciais (seed) com a loja da seção 10, junto com a base do projeto (tarefa #6). Base e dados de teste ficam prontos juntos, e isso libera o GG para começar a vitrine (tarefa #9).
