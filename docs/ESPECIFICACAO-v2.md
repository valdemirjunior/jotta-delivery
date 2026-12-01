# Especificação: Jotta, delivery para o comércio local

Versão 2.0 · novembro/2026 · sócios: GG e Jonatan, em partes iguais

> Documento de referência para o desenvolvimento. As regras de negócio aqui foram propostas pelo GG; daqui para frente, são decididas pelos sócios. Onde este documento e o [plano do MVP](PLANO-DESENVOLVIMENTO-MVP.md) divergirem sobre o MVP, vale o plano.
> O que ainda não foi decidido está na seção 15, "Decisões em aberto": **não invente valores para esses itens**.
> Onde o texto diz **(proposta)**, é uma sugestão ainda não validada pelos sócios.

---

## O que mudou em relação à v1

| # | Mudança | Onde |
|---|---|---|
| 1 | O produto deixou de ser "cardápio digital para padarias" e passou a ser **delivery para o comércio local em geral**. "Padaria" virou "loja" em todo o texto (`bakery_id` → `store_id`, `bakery_owner` → `store_owner` etc.). | Todo o documento |
| 2 | **Decisão do GG:** o produto é **exclusivamente delivery**. **Não é sistema de gestão de loja.** O catálogo e o estoque vêm do sistema que a loja já usa (ERP/PDV), por integração. | Seções 1 e 4 |
| 3 | Nova seção de **integração com o sistema da loja**, em três níveis: API, arquivo exportado e cadastro manual mínimo. | Seção 4 (nova) |
| 4 | **Um sistema só**, com **núcleo comum** para todos e **perfil de segmento** escolhido pela loja, que liga regras e telas próprias do tipo de comércio. | Seções 1 e 10 (nova) |
| 5 | Módulos de segmento: casa de ração/pet shop, depósito de bebidas, padaria, mercado de bairro e farmácia. **Material de construção foi descartado.** | Seção 10 (nova) |
| 6 | Ordem de lançamento dos segmentos: ração/pet shop, bebidas, padaria, mercado de bairro, farmácia. O piloto da Fase 1 deixa de ser obrigatoriamente uma padaria. | Seção 14 |
| 7 | Painel da loja: o CRUD de cardápio e a chave de disponibilidade passam a **complementar** o que vem da integração, em vez de serem a fonte principal. | Seção 7 |
| 8 | Modelo de dados: novas tabelas de integração, perfis de segmento, receitas, conferência de idade, pesagem, substituição e lembretes de recompra. | Seção 5 |
| 9 | Novos templates de WhatsApp para os módulos de segmento e para a integração. | Seção 13.2 |
| 10 | Decisões em aberto: as 14 originais foram mantidas sem valores inventados, e foram acrescentadas novas (itens 15 a 29). | Seção 15 |
| 11 | Removida a referência a `docs/demo-referencia.html`. O GG não precisa alinhar o visual com ele. | Cabeçalho |
| 12 | Numeração das seções mudou por causa das seções novas. | Todo o documento |

---

## 1. Visão geral

Plataforma SaaS de **delivery** vendida por assinatura mensal para comércios de bairro (casa de ração, depósito de bebidas, padaria, mercado, farmácia). Cada loja ganha:

- uma **vitrine de delivery** com link próprio, que ela envia aos clientes pelo WhatsApp, mostrando **o que ela tem em estoque no sistema dela**;
- uma **integração com o sistema da loja** (ERP/PDV), que traz produtos, preços e estoque e devolve os pedidos para baixa de estoque e nota fiscal (seção 4);
- um **painel de pedidos** em tempo real;
- **pagamento online** (Pix e cartão), com o dinheiro caindo direto na conta da loja (split);
- **entrega** feita por uma rede de entregadores avisados por WhatsApp conforme a localização, ou pelos entregadores próprios da loja;
- **avisos automáticos no WhatsApp** para o cliente final em cada etapa do pedido;
- as **regras do segmento** dela, ligadas pelo perfil escolhido no cadastro (seção 10).

**O que o produto não é:** não é sistema de gestão de loja. Não controla estoque, compras, caixa, fiscal ou financeiro da loja. Esses continuam no sistema que a loja já usa. O Jotta lê o estoque de lá e devolve os pedidos para lá.

**Um sistema só.** O núcleo (vitrine, checkout, pagamento com split, entregadores, WhatsApp, integração, vendas e assinaturas) é o mesmo para todos os segmentos. O perfil de segmento só liga módulos e ajusta textos e telas. Para o cliente final, cada segmento pode parecer um produto próprio, com nome e visual do segmento, sem duplicar código.

A plataforma é vendida por um **time de vendedores comissionados**, que ganham comissão recorrente enquanto o cliente continuar na carteira deles.

**Modelo de receita da plataforma:** taxa de adesão + mensalidade paga pela loja, mais uma **taxa de conveniência** cobrada do cliente em cada pedido (decidido em 01/12/2026; valor inicial R$ 1,99, configurável no admin). O valor dos produtos e a taxa de entrega vão para a loja; só a taxa de conveniência vai para a Jotta, separada pelo split do gateway. Em pedido pago na loja, a taxa é registrada para a loja pagar junto com a mensalidade (regras no plano do MVP, seção 3.3).

## 2. Atores e áreas do sistema

| Ator | Quem é | Área | Rota sugerida |
|---|---|---|---|
| **Consumidor** | Quem compra na loja | Vitrine e pedido (sem login obrigatório) | `/{slug-da-loja}` |
| **Loja** | Dono/equipe da loja (cliente da plataforma) | Painel da loja | `/painel` |
| **Farmacêutico** | Profissional da farmácia com perfil de farmacêutico (só no perfil farmácia) | Painel da loja, fila de receitas | `/painel/receitas` |
| **Entregador** | Motoboy autônomo da rede ou entregador próprio de uma loja | App do entregador (PWA) | `/entregador` |
| **Vendedor** | Comercial comissionado | Painel do vendedor | `/vendedor` |
| **Admin** | GG e Jonatan, sócios da plataforma | Painel administrativo | `/admin` |
| **Contratante** | Dono da loja durante o cadastro | Página de cadastro e contrato | `/c/{token}` |

Login: Supabase Auth. Loja, farmacêutico, vendedor, entregador e admin entram com **telefone (código por WhatsApp) ou e-mail**. O consumidor não precisa de conta: identifica-se por nome + WhatsApp no checkout.

Uma pessoa pode ter mais de um papel (ex.: dono de loja que também é entregador próprio). Use uma tabela de papéis, não um campo único.

## 3. Arquitetura

```
[Consumidor]   ─┐
[Loja]         ─┤                       ┌─ Supabase (Postgres + PostGIS, Auth, Realtime, Storage)
[Farmacêutico] ─┤                       │
[Entregador]   ─┼─► Next.js (Vercel) ───┼─ Edge Functions / pg_cron (jobs agendados, sincronização)
[Vendedor]     ─┤   PWA + API routes    ├─ Gateway de pagamento (Pix, cartão, split, assinatura) ◄─ webhooks
[Admin]        ─┘                       ├─ WhatsApp Cloud API (templates + respostas) ◄─ webhooks
                                        ├─ Conectores de ERP/PDV da loja (API, arquivo) ◄─ webhooks quando houver
                                        ├─ Google Geocoding (endereço → lat/lng)
                                        └─ BrasilAPI (dados por CNPJ)
```

- **Multi-tenant**: todas as tabelas de dados de loja têm `store_id`, com RLS por papel.
- **Realtime**: o painel da loja assina novos pedidos e mudanças de status; o app do entregador assina as próprias corridas.
- **Interfaces trocáveis**: `PaymentProvider`, `MessagingProvider` e **`InventoryConnector`** (seção 4.4), cada uma com uma implementação real e uma de desenvolvimento (fake/console).
- **Módulos de segmento**: código do núcleo chama "ganchos" (seção 10.1). Cada módulo implementa só os ganchos de que precisa. Nada de `if segmento == 'farmacia'` espalhado pelo código.

## 4. Integração com o sistema da loja (novo)

### 4.1 Princípio
A fonte da verdade do catálogo, do preço e do estoque é o **sistema da loja**. O Jotta guarda uma cópia sincronizada só para montar a vitrine e validar o checkout. Pedidos pagos são devolvidos ao sistema da loja para baixa de estoque e emissão de nota.

### 4.2 Três níveis de integração

| Nível | Para quem | Entrada (estoque/preço) | Saída (pedido) |
|---|---|---|---|
| **1. API** | Lojas com sistema na nuvem (ex.: Bling) | Leitura periódica e, quando o sistema oferecer, webhook de alteração | Pedido criado no sistema da loja via API, para baixa de estoque e nota |
| **2. Arquivo** | Lojas com PDV instalado no computador, sem API | Planilha/CSV exportada pelo PDV e enviada periodicamente (upload no painel ou pasta sincronizada) **(proposta: começar pelo upload no painel)** | Lista de pedidos para a loja lançar no PDV (tela + exportação) |
| **3. Manual mínimo** | Lojas sem sistema (cerca de 47% do comércio, Sebrae 2025) | Cadastro simples no painel: produto, preço e **disponível/esgotado** | Pedido fica só no Jotta; a loja dá baixa como quiser |

- O nível é escolhido na implantação e pode mudar depois.
- No MVP, integrar **primeiro o sistema que os pilotos usam** (decisão em aberto, seção 15) e oferecer o nível manual desde o início.

### 4.3 Regras de sincronização
- Cada produto tem `external_id` (id no sistema da loja) e `source` (`api` | `arquivo` | `manual`).
- **Frequência** de sincronização por API: decisão em aberto.
- **Margem de segurança de estoque** **(proposta)**: o produto aparece como esgotado na vitrine quando o estoque ficar abaixo de um mínimo configurável pela loja, para reduzir venda de item que acabou no balcão. Valor padrão: decisão em aberto.
- **Estoque velho**: se a última sincronização bem-sucedida passar de um limite (decisão em aberto), o painel da loja e o admin recebem alerta. Se a loja quiser, a vitrine pausa sozinha.
- **Revalidação no checkout**: antes de cobrar, o sistema confere a quantidade com a cópia local. Com integração por API, **(proposta)** consultar o estoque do item no sistema da loja nesse momento, quando a API permitir.
- **Mapeamento**: na primeira sincronização, a loja escolhe quais produtos e categorias aparecem no delivery (nem tudo que está no ERP deve ser vendido online). Fotos e descrições podem vir do ERP ou ser complementadas no painel.
- **Conflito**: preço e estoque sempre vêm do sistema da loja. Foto, descrição curta, ordem e "mostrar no delivery" são editados no Jotta e não são sobrescritos pela sincronização.
- **Falha ao devolver o pedido** (nível API): tentar de novo com backoff, registrar em `inventory_sync_log` e avisar a loja no painel. O pedido do cliente segue normalmente.

### 4.4 Interface `InventoryConnector`
```
listarProdutos(desde?)         → produtos, preços, estoque
consultarEstoque(external_ids) → quantidades atuais (se o sistema permitir)
enviarPedido(order)            → id do pedido no sistema da loja
cancelarPedido(order)          → estorno de estoque no sistema da loja
```
Implementações previstas: `FakeConnector` (desenvolvimento), `ArquivoConnector` (CSV/planilha com mapeamento de colunas), `ManualConnector` (sem sistema externo) e um conector de API por ERP, começando pelo que o piloto usa.

## 5. Modelo de dados (resumo)

> Para o MVP, os campos de loja, produto, pedido, pagamento, cupom e taxa de conveniência seguem o **contrato de dados** combinado pelos sócios (tarefa #4). Onde ele divergir deste resumo, vale o contrato.

Valores em centavos (`*_cents`). Datas em `timestamptz`. Coordenadas em `geography(Point)` (PostGIS). Pesos em gramas (`*_g`).

### 5.1 Núcleo
- **profiles**: id (= auth user), nome, telefone (verificado?), e-mail
- **user_roles**: user_id, role (`admin` | `store_owner` | `store_staff` | `pharmacist` | `courier` | `seller`), store_id (quando aplicável), registro_profissional (CRF, só para `pharmacist`)
- **stores**: id, slug, nome_fantasia, razao_social, cnpj, endereço, `location`, telefone, horário de funcionamento (json por dia), pedido_minimo_cents, status (`ativa` | `suspensa` | `cancelamento_agendado` | `cancelada`), seller_id, payment_account_id (conta/subconta no gateway), cor/tema, **segment** (ver 5.2), **segment_settings** (json com as configurações do módulo)
- **categories**: id, store_id, nome, ordem, external_id (opcional)
- **products**: id, store_id, category_id, nome, descrição, preço_cents, foto_url, ativo, **mostrar_no_delivery** (bool), **external_id**, **source** (`api` | `arquivo` | `manual`), **estoque_qtd** (numeric, nulo no nível manual), **estoque_atualizado_em**, **disponível** (bool, calculado do estoque ou definido à mão), **volta_em** (`timestamptz`, opcional), **volta_texto** (opcional, ex.: "amanhã às 6h"), ordem, **atributos_segmento** (json; ver 5.3)
- **customers**: id, nome, telefone (único), opt_in_whatsapp, criado_em
- **customer_addresses**: id, customer_id, rua_numero, complemento, bairro, cidade, `location`
- **orders**: id, número sequencial por loja, store_id, customer_id, tipo (`entrega` | `retirada`), endereço (cópia), `location` destino, distância_km, subtotal_cents, frete_cents, total_cents, forma_pagamento (`pix` | `cartao_online` | `maquininha_balcao`), status_pagamento (`pendente` | `pre_autorizado` | `pago` | `estornado` | `estorno_parcial`), status (ver 6.4), **bloqueio** (nulo ou motivo: `aguardando_receita`, `aguardando_pesagem` etc.), **delivery_code_hash**, courier_id, courier_tipo (`rede` | `proprio`), frete_combinado_cents (entregador próprio), motivo_cancelamento, frete_pago_pela_loja_cents, **external_order_id** (id no sistema da loja), **external_sync_status**, criado_em, entregue_em
- **order_items**: order_id, product_id, nome (cópia), quantidade, preço_unit_cents, total_cents, **peso_estimado_g**, **peso_final_g**, **preferencia_falta** (`substituir_similar` | `falar_comigo` | `remover`), **substituido_por_product_id**, **status_item** (`ok` | `removido` | `substituido`)
- **order_events**: order_id, tipo, dados (json), ator, criado_em
- **couriers**: user_id, nome, telefone, placa, cnh, **tipo_veiculo** (`moto` | `carro` | `outro`), opt_in_whatsapp, opt_in_localizacao, disponível (bool), `location`, location_updated_at, conta_recebimento_id (gateway), avaliação_média
- **store_own_couriers**: store_id, courier_id (ou nome + telefone, se ainda sem conta), valor_combinado_cents, ativo
- **dispatches**: id, order_id, rodada (`proprios` | `rede`), raio_km, enviado_em, expira_em, status (`aguardando` | `aceito` | `expirado` | `cancelado`), **requisitos** (json, ex.: veículo exigido)
- **dispatch_offers**: dispatch_id, courier_id, distância_km, enviado_em, resposta (`aceito` | `pegou_outro` | `encerrada` | null)
- **payments**: id, tipo (`pedido` | `adesao` | `mensalidade`), referência (order_id ou subscription_id), provider, provider_payment_id, valor_cents, status, splits (json com destinatário e valor), criado_em
- **refunds**: payment_id, valor_cents, motivo, status, provider_refund_id
- **subscriptions**: store_id, plano, mensalidade_cents, adesão_cents, status, próxima_cobrança, provider_subscription_id
- **subscription_cancellations**: subscription_id, motivo, solicitado_em, efetivo_em, status (`agendado` | `revertido` | `efetivado`), oferta_retencao (json)
- **sellers**: user_id, nome, telefone, percentual_comissao (padrão definido pelo admin), conta_recebimento_id, ativo
- **commissions**: seller_id, store_id, payment_id, valor_cents, tipo (`ato` | `recorrente`), status (`prevista` | `paga`), competência
- **onboarding_invites**: token, seller_id, nome_loja, **segmento**, nome_dono, telefone_dono, status, etapa_atual, criado_em, expira_em
- **contract_acceptances**: store_id, invite_token, versão_termos, hash_termos, aceito_por (nome), telefone_verificado, ip, user_agent, aceito_em, pdf_url
- **implementation_slots / implementations**: seller_id, store_id, data_hora, status
- **report_preferences**: user_id, role, frequência (`semanal` | `mensal` | `desligado`)
- **settings** (configuração global, editável pelo admin): tabela_frete (faixas), raio_busca_km, tempo_max_aceite_min, percentual_comissao_padrao, valor_adesão_cents, valor_mensalidade_cents, prazo_cancelamento_assinatura_dias
- **message_log**: destino, template, variáveis, status de envio, id do provedor, erro

### 5.2 Integração e segmento (novas)
- **segments**: código (`racao_pet` | `bebidas` | `padaria` | `mercado` | `farmacia`), nome, módulos ligados, textos padrão, tema visual padrão, ativo (o admin libera um segmento só quando ele estiver pronto)
- **store_integrations**: store_id, nível (`api` | `arquivo` | `manual`), provider (ex.: nome do ERP), referência às credenciais (guardadas no cofre de segredos, nunca em texto puro), mapeamento_colunas (json, nível arquivo), frequência, última_sincronização_em, status (`ok` | `atrasada` | `erro`), último_erro
- **inventory_sync_log**: store_id, direção (`entrada` | `saida`), iniciado_em, terminado_em, itens_lidos, itens_alterados, status, erro

### 5.3 Atributos de produto por segmento (`products.atributos_segmento`)
- Farmácia: `requer_receita` (bool), `tipo_receita` (ex.: antimicrobiano), `controlado_344` (bool; sempre bloqueado na vitrine)
- Bebidas: `restrito_18` (bool)
- Mercado: `vendido_por_peso` (bool), `peso_medio_g`, `preço_por_kg_cents`
- Ração/pet: `peso_embalagem_g`, `duração_estimada_dias` (para o lembrete de recompra), `medicamento_veterinario` (bool; bloqueado no MVP)

### 5.4 Tabelas dos módulos (novas)
- **prescriptions** (farmácia): order_id, arquivo_url (Storage privado), tipo (`digital_icp` | `fisica_balcao`), resultado_validacao_assinatura (json), status (`enviada` | `aprovada` | `recusada`), pharmacist_user_id, motivo_recusa, decidido_em, retenção_até
- **age_checks** (bebidas): order_id, declaração_maioridade_em (checkout), conferido_pelo_entregador (bool), resultado (`ok` | `recusado`), conferido_em. **Não guardar foto nem número do documento** **(proposta, por LGPD)**.
- **repurchase_reminders** (ração/pet): customer_id, store_id, product_id, previsto_para, status (`agendado` | `enviado` | `convertido` | `cancelado`), opt_in

## 6. Consumidor: vitrine e pedido

### 6.1 Chegada pelo WhatsApp
- A loja usa a **mensagem de saudação automática do WhatsApp Business** (configurada no próprio app dela, fora do sistema) com o link da vitrine. O sistema só fornece o link e um texto sugerido no painel, com redação de acordo com o segmento.

### 6.2 Vitrine
- Cabeçalho: nome, status aberto/fechado (pelo horário), tempo estimado, pedido mínimo.
- Categorias com rolagem e produtos com foto, descrição e preço. **Só aparecem produtos marcados "mostrar no delivery"** e com estoque acima da margem de segurança (seção 4.3).
- **Busca por nome**: obrigatória nos segmentos de catálogo grande (mercado, farmácia, ração/pet) **(proposta: ligada para todos)**.
- **Produto indisponível**: aparece acinzentado com "Indisponível" e, se houver, "volta às 14h" / "volta amanhã às 6h". **Não pode ser adicionado à sacola.** Se ficar indisponível enquanto está na sacola de alguém, o checkout bloqueia e avisa.
- Quando `volta_em` passar, o produto volta a ficar disponível automaticamente (job ou checagem na leitura), **se o estoque sincronizado permitir**.
- Loja fechada: vitrine visível, pedido bloqueado, mostra o próximo horário de abertura.
- Os módulos de segmento podem acrescentar selos e avisos (ex.: "Exige receita", "Proibido para menores de 18", "Preço final após pesagem").

### 6.3 Checkout
1. Sacola com itens e subtotal; valida o **pedido mínimo** e **revalida o estoque** (seção 4.3).
2. **Entrega ou retirada.**
   - Entrega: endereço (rua/número, complemento, bairro), geocodificado para lat/lng. **Taxa de entrega:** com entregadores próprios (plano básico e MVP), é **definida pela loja** (fixa, por bairro, ou grátis acima de um valor) e vai inteira para ela. Com a rede de entregadores Jotta (depois do MVP), vale a **tabela de frete por distância** (seção 11.1). Mostrar a taxa antes de pagar.
   - Retirada: frete zero; mostra endereço da loja.
   - **Cupom da loja** (opcional): o cliente digita o código; o desconto sai do valor da loja. Regras dos cupons no plano do MVP, seção 3.3.
   - O resumo mostra subtotal, taxa de entrega, desconto, **taxa de conveniência** e, se a loja repassar a taxa do cartão, o acréscimo do parcelamento.
3. Nome e WhatsApp do cliente (+ opt-in para receber atualizações).
4. **Etapas do segmento**, quando houver (seção 10): envio de receita, declaração de maioridade, preferência para item em falta etc.
5. **Pagamento:**
   - **Entrega: só Pix ou cartão online.** **Não aceitar dinheiro** (decisão do GG para o início). Mostrar o aviso: "Pedidos com entrega são pagos pelo app."
   - **Retirada:** Pix, cartão online **ou combinar o pagamento com a loja** (pagamento fora do sistema; a loja fecha o pedido no painel quando o cliente paga).
6. Pix: QR code + copia-e-cola; o pedido só vai para a loja **depois da confirmação do pagamento** (webhook). Cartão: aprovação online.
7. Tela de confirmação com número do pedido, acompanhamento por etapas e, se for entrega, o **código de entrega**.

### 6.4 Status do pedido

```
Entrega:  recebido → em_preparo → saiu_para_entrega → entregue
Retirada: recebido → em_preparo → pronto_para_retirar → retirado
Qualquer status antes de saiu_para_entrega/retirado → cancelado
```

- `recebido → em_preparo`: a loja clica em "Aceitar pedido". **Não é permitido enquanto o pedido tiver `bloqueio`** (ex.: receita ainda não aprovada).
- `em_preparo → saiu_para_entrega`: **só é permitido com entregador definido** (rede ou próprio) e, no mercado, com a pesagem concluída.
- `saiu_para_entrega → entregue`: **só pelo entregador, digitando o código de entrega do cliente** (seção 8.5). A loja **não** tem botão "Entregue". No perfil bebidas, a conferência de documento vem antes do código (seção 10.4).
- `pronto_para_retirar → retirado`: a loja confirma no balcão.
- Ao chegar em `recebido` (pago), o pedido é devolvido ao sistema da loja (seção 4.2). Ao ser cancelado, o cancelamento também é devolvido.

### 6.5 Avisos ao consumidor (WhatsApp)
Uma mensagem por evento, em ordem:
1. **Pedido recebido**: número, itens, total, situação do pagamento, endereço e **código de entrega** com o aviso: "Passe este código ao entregador só quando receber o pedido."
2. **Confirmado / em preparo.**
3. **Entregador definido**: "[nome] vai levar seu pedido."
4. **Saiu para entrega**: nome do entregador, previsão e **código de entrega novamente**. Na retirada, no lugar desta: **"Pronto para retirar"**.
5. **Entregue / retirado**, com pedido de avaliação de 1 a 5.
6. **Cancelado**, se ocorrer: motivo e estorno ("devolvido via Pix" / "estornado no cartão").

Os módulos de segmento acrescentam avisos próprios (seção 10), por exemplo receita aprovada/recusada, valor final após pesagem e item substituído.

## 7. Loja: painel

- **Pedidos do dia** em tempo real, com som e destaque para novos. Cada pedido mostra itens, total, tipo, endereço, pagamento, entregador, situação do frete, **situação da devolução ao sistema da loja** e ações:
  - Aceitar pedido / avançar status (respeitando 6.4)
  - **Chamar entregador** (seção 8)
  - **❌ Falta produto** (seção 9.2), disponível até antes de "saiu para entrega"
  - **Imprimir** cupom (layout 80 mm para impressora térmica; no MVP, impressão pelo navegador com CSS de impressão)
- Indicadores: pedidos em aberto, pedidos do dia, faturamento do dia (sem cancelados).
- **Integração** (novo): nível, sistema conectado, última sincronização, erros, botão "Sincronizar agora", upload de arquivo (nível 2) e mapeamento de colunas.
- **Produtos no delivery** (substitui o CRUD de cardápio da v1):
  - Níveis API e arquivo: escolher o que aparece no delivery, complementar foto, descrição curta, categoria e ordem. Preço e estoque não são editáveis aqui.
  - Nível manual: cadastro simples de produto, preço e disponível/esgotado.
- **Disponibilidade manual**: liga/desliga por produto, por cima do estoque sincronizado (para o caso de o item existir no sistema mas não poder ser vendido agora). Ao desligar, escolher quando volta: sem previsão, em 30 min, às 11h, às 14h, às 17h, amanhã às 6h (ou horário livre).
- **Configurações da loja**: horário de funcionamento, pedido mínimo, endereço (geocodificado), pausar loja, **configurações do segmento**.
- **Entregadores próprios**: cadastrar nome, WhatsApp e **valor combinado por entrega**; ativar/remover.
- **Assinatura**: plano, valor, consultor (vendedor) responsável, botão **Cancelar assinatura** (seção 12.3), oferta de retenção quando houver.
- **Relatório no WhatsApp**: frequência (seção 12.6).
- Telas extras ligadas pelo segmento: fila de receitas (farmácia), pesagem e substituição (mercado), lembretes de recompra (ração/pet).

> Observação: o protótipo navegável da Fase 1 ainda mostra o cadastro manual de cardápio como fonte principal. Ele precisa ser revisto para refletir a integração.

## 8. Entregadores

### 8.1 Cadastro
Nome, WhatsApp (verificado por código), placa, CNH, **tipo de veículo**, conta para receber (gateway), e dois consentimentos obrigatórios:
- "Aceito receber avisos de corridas pelo WhatsApp"
- "Aceito compartilhar minha localização enquanto estiver disponível"

### 8.2 Disponibilidade e localização
- Chave **Disponível / Indisponível** no app.
- Enquanto disponível e com o app aberto, a localização é enviada a cada ~30 s (Geolocation API do navegador). Guardar `location` + `location_updated_at`.
- Localização com mais de X minutos é considerada desatualizada e não entra no despacho (X: decisão técnica; sugerir 5 min).
- **Limitação conhecida:** como PWA, o GPS só é enviado com o app aberto. O rastreio em segundo plano exige app nativo (fase 3).

### 8.3 Despacho de corrida
Quando a loja clica em **Chamar entregador**:
1. **Rodada 1, entregadores próprios** (se a loja tiver e escolher chamá-los primeiro): mensagem para todos os próprios ativos, sem filtro de raio.
2. **Rodada 2, rede**: mensagem para entregadores **disponíveis**, com **localização válida**, a até **`raio_busca_km`** da **loja** (configuração do admin) e **que atendam aos requisitos do pedido** (ex.: veículo para entrega pesada, seção 10.3). A loja pode ampliar o raio uma vez, em `+N km` (N: decisão em aberto).
3. Mensagem (template WhatsApp com botão **ACEITO**): loja, distância até ela, destino (bairro), valor do frete, "pedido já pago" e, quando houver, avisos do segmento ("entrega pesada", "conferir documento do cliente").
4. **O primeiro que aceitar leva** (garantido no banco). Os demais que receberam o aviso recebem: "A corrida #N já foi pega por outro entregador."
5. O vencedor recebe: "A corrida #N é sua! Retire na [loja] e leve até [endereço]".
6. **Se ninguém aceitar em `tempo_max_aceite_min`** (configuração do admin), o pedido é **cancelado automaticamente** com **estorno integral** (seção 9). Quem recebeu o aviso é informado de que a corrida foi encerrada.

### 8.4 Valor da corrida
- **Entregador da rede**: recebe o **frete pago pelo cliente** (tabela de frete), via **split**.
- **Entregador próprio**: o frete pago pelo cliente fica **com a loja**; o valor combinado entre loja e entregador é acertado **entre eles** (o sistema só registra o valor combinado, para relatório).

### 8.5 Código de entrega
- Gerado na criação de todo pedido com entrega: **4 dígitos aleatórios**. Guardar **hash**; o texto puro só vai na mensagem ao cliente e na tela de confirmação dele.
- O app do entregador mostra a "corrida em andamento" e, a partir de "saiu para entrega", o campo para digitar o código.
- Código certo: status `entregue`, evento registrado, cliente avisado e **frete liberado** para o entregador da rede.
- Código errado: "Código errado. Confira com o cliente." Limitar tentativas (ex.: 5) e avisar a loja se estourar.
- Exceção (cliente não tem o código, celular sem bateria etc.): definir procedimento (seção 15). No MVP, a loja pode confirmar manualmente com justificativa registrada.

### 8.6 App do entregador
- Disponível/indisponível, mapa simples com a própria posição e a loja, corrida em andamento, histórico, ganhos e próximos repasses, relatório no WhatsApp (seção 12.6).
- Passos extras ligados pelo segmento do pedido, como a conferência de documento (bebidas).

## 9. Cancelamentos e estornos de pedido

### 9.1 Regras

| Situação | Cliente | Entregador | Loja |
|---|---|---|---|
| Ninguém aceitou a corrida no prazo | Estorno **integral** | Quem recebeu o aviso: "corrida encerrada" | Sem custo |
| Falta de produto **antes** de um entregador aceitar | Estorno **integral** | Chamada encerrada, se houver | Sem custo |
| Falta de produto **depois** que um entregador da **rede** aceitou (inclusive se ele já chegou à loja) | Estorno **integral** | **Recebe o frete mesmo assim** | **Paga o frete** do entregador |
| Falta de produto com entregador **próprio** já definido | Estorno **integral** | Acerto entre eles (valor combinado) | Acerta com o próprio entregador |
| Receita recusada pelo farmacêutico (farmácia) | Depende da decisão em aberto sobre pagar antes ou depois da aprovação (seção 15) | Sem corrida chamada | Sem custo |
| Cliente sem documento ou menor de 18 na entrega (bebidas) | Decisão em aberto (seção 15) | **Recebe o frete** **(proposta)** | Decisão em aberto |

- Estorno: Pix devolvido pelo gateway; cartão estornado. Registrar em `refunds`.
- O frete pago pela loja é cobrado dela (descontado do próximo repasse ou cobrado à parte, conforme o gateway permitir; ver seção 15).
- Todo cancelamento é devolvido ao sistema da loja, para desfazer a baixa de estoque (seção 4).

### 9.2 Fluxo "Falta produto" (painel da loja)
1. A loja marca **quais itens** estão faltando.
2. Escolhe quando o produto volta (opcional).
3. O sistema mostra o impacto (estorno ao cliente, e se a loja paga frete) e pede confirmação.
4. Ao confirmar: pedido `cancelado`, produtos marcados como **indisponíveis** com o horário de volta, estorno solicitado, cliente e entregador avisados.

No perfil **mercado de bairro**, a falta de um item não cancela o pedido inteiro: vale o fluxo de substituição da seção 10.5. A possibilidade de estender a substituição a outros segmentos é decisão em aberto.

## 10. Perfis de segmento (novo)

### 10.1 Como funciona
- No cadastro (seção 12.2), a loja escolhe **um segmento**. O admin libera os segmentos conforme ficam prontos (`segments.ativo`).
- O segmento define: módulos ligados, atributos de produto disponíveis (seção 5.3), etapas extras de checkout, bloqueios de status, passos extras do entregador, textos e templates, e o tema visual padrão.
- Ganchos que um módulo pode implementar **(proposta)**: `validarProduto`, `etapasCheckout`, `aoPagar`, `bloqueiosDeStatus`, `requisitosDespacho`, `passosEntregador`, `avisosCliente`, `jobsAgendados`.
- Uma loja que venda produtos de mais de um segmento (ex.: pet shop com ração e remédio veterinário): decisão em aberto.

### 10.2 Resumo dos módulos

| Segmento | Ordem de lançamento | Módulos ligados |
|---|---|---|
| Casa de ração / pet shop | 1º | Lembrete de recompra, entrega pesada, bloqueio de medicamento veterinário |
| Depósito de bebidas | 2º | Restrição de idade, conferência de documento pelo entregador |
| Padaria | 3º | Disponibilidade com horário de volta (produção própria), encomendas na Fase 3 |
| Mercado de bairro | 4º | Itens por peso, preço final após pesagem, substituição de item em falta |
| Farmácia | 5º | Receita digital, aprovação do farmacêutico, bloqueio de controlados |

### 10.3 Casa de ração / pet shop
- **Lembrete de recompra**: ao entregar um pedido com produto que tenha `duração_estimada_dias`, o sistema agenda um lembrete no WhatsApp alguns dias antes de acabar (antecedência: decisão em aberto), com link para repetir o pedido. Só com opt-in do cliente. Se é só lembrete ou também cobrança automática recorrente é decisão em aberto (afeta a escolha do gateway).
- **Entrega pesada**: pedidos acima de um peso total (decisão em aberto) só são oferecidos a entregadores com veículo compatível, e o aviso da corrida diz "entrega pesada". Se não houver entregador compatível no raio, a loja vê o aviso e pode usar entregador próprio.
- **Sem remédio veterinário no MVP**: produtos com `medicamento_veterinario = true` não aparecem na vitrine.
- **Repetir pedido**: botão na tela de confirmação e no lembrete, que monta a sacola com os mesmos itens disponíveis.

### 10.4 Depósito de bebidas
- Produtos alcoólicos marcados `restrito_18`. A venda a menores de 18 anos é proibida (ECA, art. 243).
- **Checkout**: se a sacola tiver item restrito, o cliente declara ter 18 anos ou mais (caixa obrigatória) e é avisado de que o entregador vai conferir um documento com foto.
- **Entregador**: antes de digitar o código de entrega, o app pede "Conferi o documento e o cliente tem 18 anos ou mais". Se não, o entregador marca "Entrega recusada", o pedido volta para a loja e segue a regra da seção 9.1.
- **Retirada no balcão**: a loja confere o documento.
- O aviso da corrida ao entregador diz "conferir documento do cliente".

### 10.5 Mercado de bairro
- **Itens por peso**: o cliente escolhe quantidade aproximada (ex.: 500 g ou "2 unidades de ~200 g"); a vitrine mostra preço por kg e valor estimado.
- **Preço final após pesagem**: a loja informa o peso real no painel antes de chamar o entregador. A forma de cobrar a diferença (pré-autorização com margem no cartão, cobrança do estimado e estorno parcial, limite máximo de variação) é decisão em aberto.
- **Troca de item em falta**: no checkout, o cliente escolhe por item ou para o pedido inteiro: "substituir por similar", "falar comigo pelo WhatsApp" ou "remover e devolver o valor". A loja registra a substituição no painel; o cliente é avisado. Diferença de preço: estorno parcial quando a troca for mais barata; troca mais cara só com aceite do cliente **(proposta)**.
- **Busca e catálogo grande**: busca por nome e por categoria obrigatórias.

### 10.6 Padaria
- O que estava na v1 continua valendo: disponibilidade com horário de volta ("volta às 14h", "amanhã às 6h").
- Produção própria (pão, salgados) costuma não estar no estoque do ERP. Esses itens podem ficar no nível manual mesmo quando o resto da loja estiver integrado **(proposta)**.
- Encomendas com data e assinatura de café da manhã seguem na Fase 3.

### 10.7 Farmácia
- **Medicamentos controlados (Portaria 344/98)**: bloqueados. Não aparecem na vitrine.
- **Antibióticos (antimicrobianos)**: só com **receita digital assinada com certificado ICP-Brasil** enviada no checkout, ou **retirada no balcão** com a receita física.
  - No checkout, o cliente envia o arquivo da receita. O sistema valida a assinatura digital e mostra o resultado ao farmacêutico.
  - O pedido fica com `bloqueio = aguardando_receita` até um usuário com papel **farmacêutico** (CRF cadastrado) aprovar. Só então a loja pode aceitar o pedido e chamar o entregador.
  - Recusa: o cliente é avisado com o motivo e o pedido é cancelado. O tratamento do pagamento depende da decisão em aberto sobre pagar antes ou depois da aprovação. O protótipo assumiu "paga antes, estorno integral se recusar".
  - Guarda da receita: arquivo em Storage privado, acesso só da loja e do farmacêutico, prazo de retenção a confirmar com consultor regulatório.
- Medicamentos isentos de prescrição: vendidos normalmente.
- Antes de lançar o segmento, validar todo o fluxo com advogado ou consultor regulatório de farmácia (RDC 44/2009, RDC 471/2021 e normas locais).

## 11. Frete e raio (admin)

### 11.1 Tabela de frete
> Vale só para a entrega pela **rede de entregadores Jotta**, que fica fora do MVP. Loja com entregadores próprios define a própria taxa de entrega (seção 6.3).

- Faixas por distância da loja até o cliente, editáveis pelo admin. Exemplo **provisório** (valores a definir pelos sócios):

| Distância | Frete |
|---|---|
| até 2 km | R$ 5,00 |
| de 2 a 4 km | R$ 7,00 |
| de 4 a 6 km | R$ 9,00 |
| acima de 6 km | R$ 12,00 |

- Distância: linha reta (PostGIS) no MVP; avaliar distância por rua (Distance Matrix) depois.
- Limite máximo de entrega: decisão em aberto.
- Tabela única ou por segmento (ex.: adicional para entrega pesada): decisão em aberto.

### 11.2 Busca de entregadores
- `raio_busca_km` (ex.: 3 km) e `tempo_max_aceite_min` (ex.: 10 min), editáveis pelo admin.

## 12. Vendedores, assinaturas e relatórios

### 12.1 Comissão
- O vendedor ganha **um percentual de cada pagamento** dos clientes da carteira dele (provisório: **20%**):
  - **No ato**: percentual sobre o pagamento inicial (adesão + 1ª mensalidade), recebido **na hora via split**.
  - **Recorrente**: percentual de cada mensalidade paga, **enquanto o cliente continuar na carteira**.
- Comissão só sobre **pagamento confirmado**. Inadimplência = sem comissão daquele mês.
- A manutenção do sistema é da plataforma; o vendedor não presta suporte técnico.
- Atenção jurídica: vendedores comissionados podem configurar **representação comercial (Lei 4.886/65)**. O contrato com o vendedor deve ser feito com advogado. O sistema só registra e calcula.

### 12.2 Fechamento de venda (onboarding com contrato digital)
1. No painel, o vendedor clica em **Fechar venda**, informa nome da loja, **segmento**, nome e WhatsApp do dono. O sistema cria um `onboarding_invite` com token e manda o link `/c/{token}` pelo WhatsApp do dono.
2. A página do contratante tem 6 etapas:
   1. **Dados**: CNPJ com busca automática (BrasilAPI) da razão social e do endereço; responsável; WhatsApp; e-mail; confirmação do segmento.
   2. **Sistema da loja** (novo): "Qual sistema você usa para estoque e caixa?" com lista dos sistemas suportados, "outro" e "não uso sistema". Define o nível de integração (seção 4.2) e o que a implantação vai preparar.
   3. **Termos de uso e contrato** (versão vigente), com a caixa "Li e aceito". O texto do contrato **será fornecido pelos sócios** (revisado por advogado); usar um texto de exemplo até lá.
   4. **Confirmação por código**: código de 6 dígitos enviado ao WhatsApp do responsável (template de autenticação).
   5. **Pagamento**: adesão + 1ª mensalidade por Pix ou cartão, com split da comissão do vendedor.
   6. **Agendamento da implantação**: o contratante escolhe dia útil e horário entre os horários livres do vendedor.
3. **Registro do aceite** (`contract_acceptances`): versão e hash dos termos, nome, telefone verificado, IP, user agent, data/hora, CNPJ, pagamento. Gerar **PDF do contrato** e enviar ao contratante por WhatsApp (e e-mail, se informado).
4. Avisos ao vendedor no WhatsApp em cada etapa: abriu e preencheu os dados, assinou, pagou (com a comissão), venda fechada (com a data da implantação).
5. A loja é criada com status `ativa`, ligada ao vendedor e ao segmento. Na implantação, a equipe conecta a integração e escolhe os produtos do delivery.

### 12.3 Cancelamento da assinatura e retenção
1. A loja pede o cancelamento no painel e escolhe o motivo.
2. O cancelamento fica **agendado**: vale em **7 dias** (configurável). O sistema continua funcionando até lá.
3. O **vendedor é avisado no WhatsApp**: loja, motivo, data efetiva, comissão em risco, com os botões "Ver contato do cliente" e "Oferecer desconto".
4. O vendedor pode enviar uma **oferta de retenção** (ex.: próximo mês com 50% de desconto; quem paga o desconto é decisão em aberto). A oferta aparece no painel da loja (e no WhatsApp do dono).
5. A loja pode **aceitar a oferta** ou **desistir do cancelamento**: status volta a `ativa`, e o vendedor recebe "Venda revertida! Comissão mantida."
6. Se o prazo passar: cancelamento efetivado, cliente sai da carteira, vendedor avisado, loja desativada, integração desligada.

### 12.4 Mensalidade e inadimplência
- Cobrança recorrente pelo gateway (cartão ou Pix), com lembrete de vencimento no WhatsApp.
- Sem pagamento após X dias, suspender a vitrine (X: decisão em aberto) e avisar o vendedor, como no cancelamento.
- Preço igual para todos os segmentos ou por segmento: decisão em aberto.

### 12.5 Painel do vendedor
Comissão recorrente do mês, clientes ativos, clientes em risco, carteira (loja, segmento, cliente desde, status, comissão), próximas implantações, botão "Fechar venda", histórico de avisos, preferência de relatório.

### 12.6 Relatórios automáticos no WhatsApp
Mesmo mecanismo para **vendedor, loja e entregador**. Cada um escolhe a frequência:
- **Semanal**: segunda-feira às 8h (semana anterior)
- **Mensal**: dia 1º às 8h (mês anterior)
- **Desligado**: só no painel

Conteúdo:
- **Vendedor**: comissão recorrente, clientes ativos, novas vendas, em risco, cancelados, pedidos feitos pelo app nos clientes dele, data de pagamento das comissões, link do painel.
- **Loja**: pedidos pelo app (com variação contra o período anterior), faturamento em produtos, ticket médio, entregas × retiradas, 3 mais vendidos, fretes repassados aos entregadores, horário de pico, link do painel. Itens do segmento quando houver (ex.: recompras geradas por lembrete, receitas aprovadas/recusadas, substituições).
- **Entregador**: corridas, total em fretes, distância aproximada, avaliação média, data do repasse, link do painel.

Implementação: job agendado (`pg_cron` → Edge Function) que monta os números e envia um template por usuário.

## 13. Integrações externas

### 13.1 Pagamentos (gateway com split)
- Requisitos do gateway escolhido: Pix (QR + copia-e-cola + webhook), cartão de crédito online, **split** entre várias contas (loja, entregador, vendedor, plataforma; no MVP, loja e Jotta para a taxa de conveniência), **estorno** total e **parcial**, **assinatura recorrente**, contas/subcontas para lojas, entregadores e vendedores.
- Requisitos novos vindos dos segmentos: **pré-autorização de cartão com captura de valor menor** (mercado, itens por peso) e, se for decidido, **cobrança recorrente para o consumidor final** (recompra da ração). Incluir na investigação 1.0.
- **Split de um pedido com entrega pela rede:** produtos → loja; frete → entregador. **O frete do entregador só deve ser liberado após o código de entrega.** Ver se o gateway permite reter/liberar parte do split; se não, definir alternativa (ex.: frete para a loja e repasse ao entregador após a confirmação). **Esta é a primeira investigação técnica (Fase 1, item 1.0).**
- **Split do pagamento de adesão/mensalidade:** percentual do vendedor → vendedor; restante → plataforma.
- Webhooks: confirmação de pagamento, falha, estorno, chargeback. Idempotentes e com assinatura validada.
- Cartão: o dinheiro do cartão cai depois (ex.: 30 dias) sem antecipação. Mostrar "previsto" × "recebido" nos painéis.

### 13.2 WhatsApp Cloud API
- Número dedicado da plataforma, empresa verificada na Meta, **templates aprovados** para mensagens iniciadas pelo sistema. Templates necessários (categoria entre parênteses):
  - `pedido_recebido`, `pedido_confirmado`, `entregador_definido`, `pedido_saiu_entrega`, `pedido_pronto_retirada`, `pedido_entregue`, `pedido_cancelado` (utilidade)
  - `nova_corrida` com botão ACEITO, `corrida_sua`, `corrida_pega_por_outro`, `corrida_encerrada`, `corrida_cancelada_frete_pago` (utilidade)
  - `codigo_verificacao` (autenticação)
  - `convite_cadastro`, `venda_etapa`, `venda_fechada`, `cancelamento_solicitado`, `venda_revertida`, `cancelamento_efetivado`, `oferta_retencao` (utilidade)
  - `relatorio_vendedor`, `relatorio_loja`, `relatorio_entregador`, `lembrete_mensalidade` (utilidade)
  - Novos dos segmentos e da integração: `receita_recebida`, `receita_aprovada`, `receita_recusada` (farmácia); `entrega_recusada_documento` (bebidas); `valor_final_pesagem`, `item_substituido`, `item_em_falta_pergunta` (mercado); `lembrete_recompra` (ração/pet; provavelmente categoria marketing, confirmar com a Meta); `alerta_codigo` (código de entrega errado repetidas vezes); `integracao_falhou` (loja) (utilidade)
- Webhook de entrada: respostas e botões (ACEITO), status de entrega das mensagens. Registrar tudo em `message_log`.
- Respeitar **opt-in** (consentimento) de cada destinatário.
- Custo por mensagem enviada: monitorar no admin.

### 13.3 Outras
- **Sistemas das lojas (ERP/PDV)**: conectores da seção 4. Começar pelo sistema dos pilotos.
- **Validação de assinatura ICP-Brasil** (farmácia): biblioteca ou serviço de verificação de assinatura digital em PDF. Escolha técnica na época do segmento.
- **Google Geocoding**: endereço → coordenadas (cliente e loja). Guardar em cache.
- **BrasilAPI**: dados por CNPJ no cadastro.
- **PDF**: contrato aceito e, depois, recibos.
- **Monitoramento de erros**: Sentry (ou similar).

## 14. Fases de desenvolvimento

### Fase 1, MVP (testar com UMA loja do segmento piloto)
O segmento recomendado para o piloto é **casa de ração / pet shop** (decisão em aberto, seção 15).
- **1.0 Investigação do gateway**: comparar Mercado Pago, Asaas e Pagar.me nos requisitos da seção 13.1. No MVP o ponto principal é o **split da taxa de conveniência** para a Jotta; reter/liberar o frete só importa com a rede. Apresentar aos sócios uma recomendação com prós e contras e taxas. **Os sócios decidem.**
- **1.0b Investigação da integração** (novo): levantar qual sistema a loja piloto usa e o que ele permite (API, exportação de arquivo, webhooks). Apresentar aos sócios. **Os sócios decidem** o primeiro conector.
- 1.1 Projeto base: Next.js + Supabase + Vercel, auth por telefone/e-mail, papéis, RLS, deploy de teste, **tabela de segmentos e estrutura de ganchos**.
- 1.2 Admin mínimo: criar loja manualmente com segmento; configurações globais (valor da taxa de conveniência). Tabela de frete, raio e tempo de aceite só com a rede.
- 1.3 **Integração**: nível manual + o primeiro conector (API ou arquivo); sincronização, margem de segurança, devolução do pedido.
- 1.4 Painel da loja: produtos no delivery, disponibilidade manual com horário de volta, horários, pedido mínimo.
- 1.5 Vitrine pública + checkout + taxa de entrega da loja + cupom + taxa de conveniência + Pix/cartão (split) + webhook.
- 1.6 Painel de pedidos em tempo real + status + impressão.
- 1.7 WhatsApp: avisos ao consumidor (seção 6.5), com provider de desenvolvimento primeiro e Cloud API depois.
- 1.8 Entregadores: cadastro, disponibilidade, localização, despacho por raio, ACEITO pelo WhatsApp, disputa, código de entrega, entregadores próprios.
- 1.9 Cancelamentos e estornos (seção 9), incluindo o cancelamento automático por tempo.
- 1.10 Módulo do segmento piloto (se ração/pet: lembrete de recompra, entrega pesada, bloqueio de medicamento veterinário).
- **Critério de aceite da Fase 1:** um pedido real com entrega, com **produto e estoque vindos do sistema da loja**, pago por Pix, **devolvido ao sistema da loja**, despachado pelo WhatsApp, entregue com código, com o cliente avisado em todas as etapas, e um pedido cancelado por falta de produto com estorno correto.

### Fase 2, Vendas
- Painel do vendedor, onboarding com contrato digital e código (com a etapa "sistema da loja"), pagamento com split de comissão, agendamento de implantação, assinatura recorrente, cancelamento com retenção, inadimplência, relatórios no WhatsApp para os três perfis, painel admin completo (vendedores, carteiras, comissões, receita recorrente, cancelamentos, saúde das integrações).

### Fase 2b, Novos segmentos (na ordem recomendada)
- Depósito de bebidas → padaria → mercado de bairro → farmácia. Cada um entra quando o módulo estiver pronto e for liberado no admin.
- Novos conectores de ERP/PDV conforme a demanda dos clientes vendidos.

### Fase 3, Crescimento (fora do MVP)
- Encomendas com data (bolos, cento de salgados) com sinal (padaria).
- Assinatura de café da manhã (entrega recorrente).
- Remédio veterinário no pet shop, se a regulação permitir.
- Fidelidade e campanhas (com opt-in).
- Avaliações públicas.
- App nativo do entregador (GPS em segundo plano).
- Emissão automática da NFS-e da plataforma (Focus NFe / NFE.io).

## 15. Decisões em aberto (decidir com os sócios antes de implementar)

**Mantidas da v1**
1. **Gateway de pagamento**: Mercado Pago, Asaas ou Pagar.me (após a investigação 1.0).
2. **Como liberar o frete só após o código de entrega** (depende do gateway). Só com a rede de entregadores, fora do MVP.
3. **Valores da tabela de frete** e limite máximo de distância de entrega. Só com a rede; no MVP a taxa é da loja.
4. **Raio de busca** inicial e quanto ampliar quando ninguém está no raio.
5. **Tempo máximo para aceite** antes do cancelamento automático.
6. **Valores de adesão e mensalidade**; existência de planos diferentes.
7. **Percentual de comissão** do vendedor (provisório: 20%) e se é igual no ato e no recorrente.
8. **Quem paga o desconto de retenção** (só a plataforma ou também a comissão do vendedor).
9. **Dias de atraso** até suspender uma loja inadimplente.
10. **Procedimento sem código de entrega** (cliente sem acesso ao código).
11. ~~**Taxa da plataforma por pedido**~~ **Decidido em 01/12/2026:** taxa de conveniência cobrada do cliente, valor inicial R$ 1,99, configurável no admin (seção 1).
12. **Texto do contrato e dos termos de uso** (com advogado) e da política de privacidade.
13. **Nome e domínio do produto** (o sistema usa `seuapp.com.br` como provisório; "Jotta" é o nome de trabalho).
14. Se o **dinheiro na entrega** voltará no futuro (hoje: não aceito).

**Novas na v2**

15. **Segmento do piloto** da Fase 1 (recomendado: casa de ração / pet shop) e qual loja será o piloto.
16. **Primeiro sistema (ERP/PDV) a integrar**, de acordo com o que o piloto usa (após a investigação 1.0b).
17. **Frequência de sincronização** do estoque por API e limite de tempo para considerar o estoque desatualizado.
18. **Margem de segurança de estoque** padrão (quantidade mínima para o produto aparecer).
19. **Preço da assinatura por segmento** ou igual para todos; preço diferente por nível de integração?
20. Loja com **mais de um segmento** (ex.: pet shop com farmácia veterinária): permitido? Como?
21. **Farmácia: pagar antes ou depois da aprovação do farmacêutico.** O protótipo assumiu pagar antes e estornar se recusar; a alternativa é aprovar antes de cobrar.
22. **Farmácia:** prazo de guarda da receita e validação final do fluxo com consultor regulatório.
23. **Bebidas:** o que acontece com o pagamento e o frete quando a entrega é recusada por falta de documento ou menor de idade (estorno integral, parcial, quem paga o frete).
24. **Ração/pet:** recompra é só lembrete ou também cobrança automática recorrente (afeta o gateway); com quantos dias de antecedência lembrar.
25. **Ração/pet:** peso a partir do qual o pedido é "entrega pesada" e quais veículos podem levar.
26. **Tabela de frete única ou por segmento** (ex.: adicional para entrega pesada). Só com a rede.
27. **Mercado:** como cobrar a diferença da pesagem (pré-autorização com margem, cobrança do estimado e estorno parcial) e a variação máxima aceita sem perguntar ao cliente.
28. **Substituição de item em falta** só no mercado ou também nos outros segmentos.
29. **Padaria:** itens de produção própria ficam no nível manual mesmo com a loja integrada?

## 16. Requisitos legais e de segurança (resumo)

- **LGPD**: política de privacidade; a loja é controladora dos dados dos clientes dela, a plataforma é operadora. Coletar o mínimo necessário. Consentimentos registrados (WhatsApp, localização, lembretes de recompra).
- **Dados sensíveis**: nunca armazenar dados de cartão (usar a tokenização do gateway). **Receitas médicas são dados de saúde** (dado sensível na LGPD): Storage privado, acesso restrito à loja e ao farmacêutico, registro de quem acessou. Na conferência de idade, não guardar foto nem número de documento.
- **Credenciais de integração**: tokens dos sistemas das lojas no cofre de segredos, nunca no banco em texto puro nem no navegador.
- **Segmentos regulados**: farmácia (Portaria 344/98, antimicrobianos, venda remota) e bebidas (ECA, art. 243) exigem revisão jurídica antes do lançamento do segmento.
- **Contrato digital**: guardar a prova do aceite (seção 12.2).
- **Notas fiscais**: a loja emite as notas das vendas dela (pelo próprio sistema, com o pedido devolvido pela integração); a plataforma emite NFS-e da mensalidade (padrão nacional).
- **Revisão**: pagamentos, split, webhooks, RLS e conectores de integração revisados por um desenvolvedor experiente antes da produção.

## Referências do projeto
- Análise por segmento: https://claude.ai/artifact/JhJc1Hu3jGxLxTh8hsjXsD
- Pesquisa sobre antibióticos na farmácia: https://claude.ai/artifact/L8yt3jhxBAekvEu3ekPjuP
- Protótipo navegável da Fase 1 (a revisar para a integração): https://claude.ai/artifact/Teh96fgvx7z5kXmzJEh2zL
