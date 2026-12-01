# Plano de desenvolvimento do MVP: Jotta Delivery

**Data:** 26/11/2026 · **Sócios:** GG e Jonatan, em partes iguais
**Base:** ESPECIFICACAO-v2.md e MUDANCA-ATENDIMENTO-SITE.md (pasta Jotta Sistemas no Drive)
**Situação:** proposta para GG e Jonatan revisarem. Itens marcados **(proposta)** ainda não foram decididos. Fora a taxa de conveniência (seção 3.3, valor inicial R$ 1,99), nenhum preço, mensalidade ou taxa foi definido neste plano: esses valores continuam nas decisões em aberto (seção 15 da v2).

---

## 1. Resumo

O MVP é o menor sistema que permite **uma casa de ração / pet shop piloto** vender por delivery com **custo de operação perto de zero** para a loja e para a Jotta:

1. O cliente chega pelo **WhatsApp da loja** (saudação gratuita do WhatsApp Business com o link).
2. Abre a **vitrine da loja** no nosso site, com produtos, preços e estoque vindos do **sistema da loja** (por API, se o sistema permitir; senão planilha ou cadastro manual).
3. Paga por **Pix ou cartão**, com o dinheiro indo para a conta da loja.
4. A loja recebe o pedido no **painel em tempo real** e chama um dos **entregadores dela do jeito que já faz hoje** (WhatsApp, telefone), marcando no painel "saiu para entrega".
5. Na entrega, o cliente informa o **código de entrega** ao entregador, que repassa à loja; a loja digita o código no painel e o pedido é concluído. Se ninguém digitar, o próprio cliente pode finalizar o pedido na vitrine.
6. O cliente acompanha tudo pela **página do pedido** e por **push**, e pode tirar dúvidas no **chat do site** (IA primeiro, atendente da loja depois).

Sem WhatsApp pago, sem frota da Jotta, sem vendedores comissionados no sistema. Isso tira do caminho os pontos mais caros e mais difíceis da v2 (split do frete, despacho por raio, templates pagos) e deixa o MVP bem menor do que a Fase 1 original.

## 2. Premissas (decisões já tomadas)

| # | Decisão | Efeito no plano |
|---|---|---|
| 1 | Produto **exclusivamente delivery**, não é gestão de loja | Nada de estoque, caixa ou fiscal no Jotta. Só leitura do sistema da loja e devolução do pedido. |
| 2 | Integração em **3 níveis**: API, planilha exportada, cadastro manual mínimo | O MVP entrega o manual e o primeiro conector (o sistema da loja piloto ou planilha). O Jotta não depende de um sistema específico: integra com qualquer um que permita; se não permitir, os sócios buscam outra saída. |
| 3 | **Sistema único** com perfil de segmento | A estrutura de segmentos e ganchos nasce na fundação, mesmo com só um segmento ligado. |
| 4 | **Piloto em casa de ração / pet shop** | Só o módulo ração/pet entra no MVP. |
| 5 | **Custo baixo** para ganhar carteira grande | Atendimento fora do WhatsApp pago; avisos por push; planos gratuitos de infraestrutura enquanto der. |
| 6 | Plano básico: **loja usa os próprios entregadores** | Sem rede de entregadores, sem despacho por raio, sem split do frete. |
| 7 | **Frota/catálogo de entregadores Jotta** é plano mais caro e **não entra no começo** | Fica para depois do MVP. |
| 8 | Stack: **Next.js, Supabase, Vercel** | Mantida. |
| 9 | **Entrega só com Pix ou cartão online**, sem dinheiro | Mantida da v2. Na retirada, o pagamento pode ser combinado com a loja. |

## 3. Escopo do MVP (o que entra)

### 3.1 Núcleo
- Projeto base Next.js (PWA) + Supabase (Postgres + PostGIS, Auth, Realtime, Storage) + Vercel.
- Multi-tenant por `store_id` com RLS por papel. Tabela de papéis (`user_roles`), não campo único.
- Tabela `segments` e estrutura de ganchos (seção 10.1 da v2), com só `racao_pet` ativo.
- Interfaces trocáveis com versão de desenvolvimento: `PaymentProvider`, `InventoryConnector`, `NotificationProvider` (push) e `ChatProvider` (IA).
- Login de loja e entregador. **(proposta)** No MVP, por **e-mail** (link mágico ou senha) para não pagar código por WhatsApp/SMS; o login por telefone fica para depois. O consumidor não tem conta.

### 3.2 Integração com o sistema da loja
- **Nível manual**: cadastro simples de produto, preço e disponível/esgotado.
- **Primeiro conector** (definido na investigação da seção 5, etapa M0):
  - se o sistema da loja piloto tiver API: conector de API (ler produtos/estoque, enviar pedido, cancelar pedido);
  - se não tiver: **nível arquivo** com upload de planilha/CSV no painel e mapeamento de colunas, e o pedido devolvido como lista para a loja lançar no PDV.
- Escolha do que aparece no delivery, complemento de foto/descrição/ordem, margem de segurança de estoque, alerta de estoque velho, registro em `inventory_sync_log`.

### 3.3 Vitrine e checkout (consumidor)
- Vitrine `/{slug}`: aberto/fechado pelo horário, pedido mínimo, categorias, **busca por nome**, produto indisponível com "volta em".
- **Menu lateral de categorias** (decidido em 01/12/2026): categorias vêm do sistema de cada loja, agrupadas por bicho quando fizer sentido (Cães, Gatos, Mais categorias), com "Outras categorias" para o resto e "Ver tudo". Remédio veterinário não aparece (só "Saúde e higiene" de venda livre). Banho e tosa é serviço: item "Agendar banho e tosa" que abre o WhatsApp da loja. No fim do menu: Meus pedidos, Falar no WhatsApp, horário e endereço.
- Sacola com revalidação de estoque, entrega ou retirada, endereço geocodificado, **taxa de entrega definida pela própria loja** (forma e valor são decisão da loja, já que ela combina com os entregadores dela).
- Pagamento: entrega só Pix/cartão online; retirada também com maquininha no balcão.
- Confirmação com número do pedido, **código de entrega** e **página de acompanhamento** em tempo real.
- Pedir permissão de push depois do pagamento, explicando para que serve.
- **Sacola e checkout** (decidido em 01/12/2026, protótipo: https://claude.ai/artifact/EFjfAFg8xCtsVqqrNnBX9X):
  - **Taxa de conveniência** cobrada do cliente em cada pedido. É a receita da Jotta. Valor inicial R$ 1,99, configurável no admin porque pode mudar. Como o dinheiro do pedido vai para a conta da loja, o gateway precisa separar essa taxa para a Jotta (split) já no MVP.
  - **Cupom da loja:** cada lojista cria os próprios cupons no painel, de forma fácil e por cliques: nome digitado pelo lojista, tipo (% de desconto, R$ de desconto ou frete grátis), valor, onde vale (toda a loja, categorias ou produtos escolhidos), pedido mínimo, validade e quantidade de usos, com prévia de como o cliente vai ver. Liga e desliga cada cupom. O desconto sai do valor da loja. **Divulgar nas redes:** a Jotta gera a arte quadrada do cupom com o link da vitrine e o texto da postagem, para compartilhar no WhatsApp ou Instagram (pela janela de compartilhar do celular), baixar a imagem ou copiar o texto.
  - **O lojista assume o risco do cupom.** Por padrão, qualquer cliente usa e o limite é pela quantidade total de usos. Opção **"Só clientes cadastrados na loja"**, disponível quando a Jotta consegue ler o cadastro de clientes do sistema da loja: na sacola o cliente informa CPF ou telefone e a Jotta só confere se ele está no cadastro (sem mostrar nenhum dado); com isso também dá para limitar a "1 uso por cliente". Ler o cadastro de clientes exige o contrato com a loja previsto na LGPD.
  - **Cartão e parcelamento:** cada lojista decide no painel se oferece parcelamento e em até quantas vezes. As taxas do cartão e do parcelamento são da loja ou do cliente: o lojista escolhe se assume ou se repassa ao cliente (que então vê o acréscimo antes de pagar). **A Jotta nunca assume essas taxas**: a taxa de conveniência chega inteira para a Jotta no split. Os dados do cartão são digitados no campo seguro do gateway (tokenização) e nunca passam pelo servidor da Jotta.
  - **Retirada:** o cliente escolhe pagar no app ou combinar o pagamento com a loja. Pagando no app, a loja já deixa o pedido separado para entregar quando o cliente chegar.
  - **Pago na loja:** o lojista fecha o pedido no painel do Jotta quando o cliente paga. Isso gera a cobrança da taxa de conveniência para a loja, que se acumula e é paga junto com a mensalidade. Para não depender só do lojista, 24 horas depois do pedido o Jotta pergunta ao cliente (push e página do pedido) se ele retirou o pedido e pede uma avaliação; a confirmação do cliente também gera a cobrança. Vale o que acontecer primeiro (lojista fecha ou cliente confirma), e a taxa é registrada uma vez só. Sem confirmação do cliente e sem fechamento pelo lojista, **não há cobrança**, para evitar cobrança indevida. A avaliação é interna, não pública. No MVP basta o registro e o extrato dessas taxas por loja; a cobrança automática junto com a mensalidade entra com a assinatura recorrente (Fase 2).
- **Histórico de pedidos do cliente** na vitrine (com "Repetir pedido"), salvo **no armazenamento do navegador do celular**, sem conta. Decidido pelos sócios em 01/12/2026. Limites: vale só naquele aparelho e navegador, some se o cliente limpar os dados, e o Safari do iPhone pode apagar após cerca de 7 dias sem uso (exceto com o atalho na tela de início). Ler o cadastro de clientes da loja fica para depois, com confirmação por código e cuidado com a LGPD.

### 3.4 Painel da loja
- **Celular primeiro, mas também no computador** (decidido em 01/12/2026): o lojista deve usar mais pelo celular, mas o painel precisa funcionar bem no desktop (tela larga). Protótipo: https://claude.ai/artifact/EFjfAFg8xCtsVqqrNnBX9X#play-Painel
- **Botão "Atualizar"** no topo do painel: busca no sistema da loja as quantidades de estoque **e inclui na vitrine os produtos novos** que não existiam antes, **sem o lojista preencher nada** (nome, preço, estoque e categoria vêm do sistema dele). Mostra um resumo do que mudou. Foto e esconder produto continuam opcionais na tela de Produtos. Vale para os níveis API e planilha; no nível manual não há o que buscar.
- **Fotos dos produtos** (decidido em 01/12/2026): se o sistema da loja não tiver foto, o lojista pode enviar a dele. Com a **permissão do lojista** (interruptor na tela de Produtos), a Jotta busca a foto automaticamente pelo **código de barras (GTIN/EAN)** em bancos de produtos (a avaliar: Bluesoft Cosmos, API da GS1 Brasil) e mostra como sugestão; a foto só vai para a vitrine depois que o lojista confirma ("Usar esta foto" / "Não é esta"). Sem foto, o produto aparece com um ícone padrão.
- Pedidos do dia em tempo real com som, ações de status (regras da seção 6.4 da v2), impressão 80 mm pelo navegador.
- **Configurações** (protótipo em 01/12/2026), tudo por toque, em seções que abrem e fecham: dados da loja (logo, WhatsApp, link da vitrine e texto pronto para a saudação do WhatsApp Business); horário; entrega e retirada (liga/desliga, taxa fixa ou por bairro, entrega grátis acima de um valor); pedido mínimo; pagamentos (Pix, cartão, pagar na loja, parcelamento, quem assume a taxa do cartão); integração (frequência da atualização automática e margem de segurança do estoque); avisos (som, celular, atendimento); conta Jotta (plano, mensalidade e taxa de conveniência, só leitura).
- Produtos no delivery, disponibilidade manual com horário de volta, horários, pedido mínimo, endereço, **taxa de entrega** (forma e valor definidos pela loja), pausar loja.
- Tela de integração (nível, última sincronização, erros, "sincronizar agora", upload de planilha).
- **Entregadores próprios**: fora do MVP. **(decidido em 01/12/2026: no MVP a loja chama os entregadores dela do jeito que já faz hoje; não há tela nem cadastro de entregador no Jotta)**
Entrega sem tela de entregador (decidido em 01/12/2026):
  1. No painel, o botão **"Mandar para o entregador"** abre o WhatsApp da loja com uma mensagem pronta (número do pedido, itens, endereço, observação e valor a receber, se houver). A loja escolhe o entregador e envia, e o pedido vai para "saiu para entrega". **A mensagem nunca leva o código de entrega.**
  2. Na entrega, o **cliente informa o código ao entregador**, que repassa à loja (WhatsApp ou telefone). A loja digita o código no painel e o pedido fica **entregue**. O código não impede o entregador de entregar; ele serve para a loja fechar o pedido no sistema.
  3. Se o código não for digitado, quando o cliente voltar à vitrine aparece o aviso **"Você tem um pedido em aberto"**, com o botão **"Recebi meu pedido"** para ele mesmo finalizar. O pedido em aberto **não impede** o cliente de fazer um novo pedido.
- **Atendimento**: conversas do chat que a IA passou para humano, com aviso sonoro e push.
- **Falta produto** (seção 9.2 da v2), com estorno integral.
- Link da vitrine e texto sugerido para a saudação do WhatsApp Business.
- **Relatórios** (protótipo em 01/12/2026): período (hoje, 7 dias, 30 dias); vendido, pedidos, ticket médio e cancelados com comparação ao período anterior; gráfico de vendas por hora/dia/semana; mais vendidos; entrega x retirada e formas de pagamento; uso e desconto de cada cupom; extrato das taxas de conveniência (pagas no app, já descontadas, e pagas na loja, que vão para a mensalidade); baixar planilha e enviar resumo por WhatsApp. Só vendas feitas pela Jotta; as do balcão continuam no sistema da loja.

### 3.5 Tela do entregador próprio (PWA) — adiada

Fora do MVP. **(decidido em 01/12/2026: no MVP a loja chama os entregadores dela do jeito que já faz hoje; não há tela nem cadastro de entregador no Jotta)** O que segue fica registrado para quando ela voltar.

- Login, disponível/indisponível, aviso de corrida por **push**, aceitar corrida, ver loja e endereço, campo do **código de entrega**, histórico simples.
- Chamada de corrida **(proposta)**: a loja escolhe um entregador ou "chama todos os próprios"; o primeiro que aceitar leva (garantido no banco).
- Sem GPS contínuo no MVP **(proposta)**: só o mapa com loja e destino. O rastreio por localização só faz sentido com a rede de entregadores.

### 3.6 Avisos ao consumidor
- Push para cada evento da seção 6.5 da v2 (recebido, em preparo, entregador definido, saiu, entregue, cancelado).
- A página do pedido sempre mostra o status atual, para quem não aceitar push ou estiver no iPhone sem o app instalado.

### 3.7 Chat no site
- **Como a IA funciona** (definido em 01/12/2026): ela não sabe nada de cabeça; consulta os dados da loja na hora por ferramentas (buscar produto, ver o pedido do próprio cliente, informações da loja, colocar na sacola, chamar atendente) e responde só com o que encontrou. Respostas podem trazer cards de produto com botão "+".
- **Botões de resposta rápida** (horário, taxa de entrega, meu pedido) resolvem as dúvidas comuns sem chamar a IA, com custo zero. Para a IA vão só as últimas mensagens e os produtos encontrados, nunca o catálogo inteiro.
- **Nunca**: dar desconto, mudar pedido, prometer prazo não informado pela loja, mostrar dados de outro cliente ou indicar remédio (saúde do animal → veterinário + atendente).
- **Atendimento no painel**: lista de conversas (esperando você, resolvido pela IA, encerrado), motivo da passagem, respostas prontas, ver pedido, encerrar; e a lista de **perguntas que a IA não soube responder**, para o lojista completar.
- Protótipo: chat em https://claude.ai/artifact/EFjfAFg8xCtsVqqrNnBX9X#play-Main (botão "Dúvidas?") e Atendimento em #play-Painel.
- Janela de chat na vitrine, sacola e página do pedido.
- IA com modelo leve (ex.: Claude Haiku) respondendo **só com dados da loja**: catálogo, estoque, horário, frete, status do pedido do próprio cliente.
- Passagem para humano no painel da loja. Regras de passagem e de espera seguem como **(proposta)** do documento de mudança até os sócios decidirem.
- Limite de uso por loja e por conversa, para o custo de IA não fugir do controle.

### 3.8 Módulo ração/pet
- Bloqueio de `medicamento_veterinario` na vitrine.
- **Repetir pedido** (botão na confirmação e no histórico da vitrine).
- Lembrete de recompra **por push** **(proposta)**, só com opt-in, se os sócios decidirem que é só lembrete (decisão 24). Cobrança recorrente automática fica fora do MVP.
- "Entrega pesada" vira só um aviso ao entregador próprio **(proposta)**, já que não há despacho por veículo sem a rede.

### 3.9 Admin mínimo
- Criar loja à mão, com segmento e nível de integração.
- Configurações globais da plataforma (sem tabela de frete no MVP: a taxa de entrega é da loja).
- Visão de saúde das integrações e erros (Sentry ou similar).

## 4. O que fica fora do MVP

| Fica fora | Por quê | Quando entra |
|---|---|---|
| Tela e cadastro de entregadores, tela PWA do entregador, push de corrida e código digitado pelo entregador (M5) | Decidido em 01/12/2026: a loja continua chamando os entregadores do jeito de hoje | A definir |
| Rede / frota de entregadores Jotta (despacho por raio, GPS, disputa entre autônomos) | Decisão do GG: plano mais caro, não no começo | Plano superior, depois do piloto |
| Split do frete e retenção até o código de entrega | Só existe com entregador da rede | Junto com a rede |
| Frete calculado por distância (tabela de frete e limite de distância) | Só faz sentido com a logística da Jotta; no MVP a taxa é da loja | Junto com a rede |
| WhatsApp Cloud API (templates pagos, botão ACEITO) | Custo por mensagem | Se os sócios decidirem (decisão nova 4 e 5 do documento de mudança) |
| Vendedores, comissão, onboarding com contrato digital, agendamento de implantação | Fase 2 da v2; no piloto a Jotta implanta a loja à mão | Fase 2 |
| Assinatura recorrente da loja, inadimplência, cancelamento com retenção | Fase 2; no piloto a cobrança pode ser fora do sistema | Fase 2 |
| Relatórios automáticos no WhatsApp | Custo e Fase 2 | Fase 2, provavelmente por e-mail/push |
| Outros segmentos (bebidas, padaria, mercado, farmácia) | Ordem de lançamento definida | Fase 2b |
| Segundo conector de ERP | Só depois de o primeiro funcionar | Conforme as lojas vendidas |
| Cancelamento automático por tempo sem aceite | Regra pensada para a rede **(proposta: no MVP a loja decide)** | Com a rede |
| Cobrança recorrente do consumidor (recompra automática) | Depende do gateway e da decisão 24 | Depois do piloto |
| App nativo, encomendas, fidelidade, avaliações públicas, NFS-e automática | Fase 3 da v2 | Fase 3 |

## 5. Fases e marcos

Cada marco termina com algo que os sócios conseguem abrir e testar no ambiente de teste.

### M0. Preparação (decisões e contas)
- **Investigação do gateway** (simplificada): sem rede, **decidido em 01/12/2026: Asaas** (falta só confirmar os requisitos abaixo); o requisito do MVP é Pix + cartão com o dinheiro **na conta da loja**, **split da taxa de conveniência para a Jotta**, estorno total e webhook. Comparar Mercado Pago, Asaas e Pagar.me em: conta própria da loja ou subconta, facilidade de a loja abrir conta, estorno, e se dá para crescer depois para split (vendedor, frete da rede) e assinatura. Entregar recomendação com prós, contras e taxas. **Os sócios decidem.**
- **Investigação do sistema da loja piloto**: qual sistema ela usa e o que ele permite (API na nuvem, banco local, exportação de planilha, webhooks), quem fornece documentação e acesso de teste. **Os sócios decidem** o primeiro conector.
- GG cria o repositório no GitHub e as contas (seção 7).
- Escolher a loja piloto, de preferência com um sistema que permita integração.
- **Pronto quando:** gateway escolhido, conector escolhido, repositório e contas criados, loja piloto confirmada.

### M1. Fundação
- Projeto base, PWA, deploy automático no Vercel, banco no Supabase com migrações versionadas.
- Auth, papéis, RLS, tabela de segmentos e ganchos, tabela de lojas e configurações.
- Admin mínimo para criar loja.
- **Pronto quando:** o admin cria uma loja ração/pet e o dono dela entra no painel vazio.

### M2. Catálogo e integração
- Nível manual completo.
- Primeiro conector (API do sistema da loja piloto ou planilha), sincronização, mapeamento, margem de segurança, estoque velho, log.
- Produtos no delivery e disponibilidade manual no painel.
- **Pronto quando:** os produtos reais da loja piloto (ou de uma cópia da base dela) aparecem no painel com preço e estoque certos.

### M3. Vitrine e checkout com pagamento
- Vitrine, busca, sacola, revalidação de estoque, taxa de entrega da loja, geocodificação.
- Pagamento com o provider de desenvolvimento primeiro e depois o gateway escolhido em modo de teste (Pix + cartão + webhook idempotente).
- Página de confirmação e acompanhamento.
- **Pronto quando:** um pedido de teste é pago por Pix no ambiente de teste do gateway e aparece como pago.

### M4. Painel de pedidos, devolução ao sistema da loja e push
- Pedidos em tempo real, status, impressão.
- Devolução do pedido ao sistema da loja (API ou lista para lançar) e do cancelamento.
- Push para o consumidor e para a loja; página do pedido como alternativa.
- Falta produto com estorno.
- **Pronto quando:** a loja aceita e cancela pedidos de teste, o estorno sai, o cliente recebe os avisos e o pedido chega ao sistema da loja (ou à lista).

### M5. Entregador próprio — adiado (fora do MVP, decidido em 01/12/2026)
- Cadastro pela loja, login do entregador, tela PWA, push de corrida, aceite, código de entrega, tentativas limitadas, confirmação manual pela loja com justificativa.
- **Pronto quando:** um pedido de teste sai da loja e é concluído com o código digitado no celular do entregador.

### M6. Chat com IA e atendimento humano
- Chat na vitrine e no pedido, IA com dados da loja, passagem para humano, tela de atendimento no painel, avisos.
- Limites de custo e registro das conversas.
- **Pronto quando:** a IA responde perguntas sobre produto, frete e status, e uma conversa passada para humano é respondida pelo painel.

### M7. Módulo ração/pet e acabamento
- Bloqueio de remédio veterinário, repetir pedido, lembrete de recompra por push (se decidido), aviso de entrega pesada.
- Revisão de segurança (pagamento, webhooks, RLS, credenciais do conector), monitoramento de erros, textos legais provisórios trocados pelos definitivos.
- Revisão do protótipo para refletir integração, push e chat.
- **Pronto quando:** o fluxo completo roda de ponta a ponta no ambiente de teste sem ajuda do desenvolvedor.

### M8. Piloto
- Implantação na loja piloto: conectar o sistema, escolher produtos, configurar a saudação do WhatsApp Business, treinar a equipe.
- Gateway em produção com a conta da loja.
- Acompanhar as primeiras semanas e ajustar.
- **Critério de aceite do MVP** (adaptado da v2): um pedido real com entrega, com produto e estoque vindos do sistema da loja, pago por Pix, devolvido ao sistema da loja, entregue pelo entregador da loja e marcado como entregue no painel, cliente avisado por push e pela página do pedido em todas as etapas, uma dúvida resolvida no chat, e um pedido cancelado por falta de produto com estorno correto.

## 6. Ordem de construção e dependências

```
M0 Preparação ──► M1 Fundação ──► M2 Catálogo/integração ──► M3 Vitrine/checkout ──► M4 Painel/push ──► M7 Ração/pet + acabamento ──► M8 Piloto
                                                                       │
                                                                       └──► M6 Chat IA (pode correr em paralelo a M4/M5)
```

- M1 não espera M0 terminar: a fundação pode começar assim que houver repositório e contas de Supabase/Vercel. O gateway só bloqueia M3, e o conector só bloqueia a segunda metade de M2 (o nível manual pode ser feito antes).
- M3 depende de M2 (sem produto não há vitrine) e do gateway escolhido.
- M5 depende do push feito em M4.
- M6 depende só da vitrine (M3) e pode correr em paralelo.
- M8 depende de tudo e da loja piloto pronta para implantar.

## 7. O que depende dos sócios

| Item | O que os sócios precisam fazer ou decidir | Quando bloqueia |
|---|---|---|
| Repositório | Criar o repositório no GitHub e dar acesso ao Claude | Antes de M1 |
| Contas de infraestrutura | Supabase, Vercel, Google Cloud (Geocoding, exige cartão), conta de API de IA (Anthropic), Sentry. Idealmente no nome da empresa | Supabase/Vercel antes de M1; Google antes de M3; IA antes de M6 |
| Gateway de pagamento | Escolher depois da investigação (decisão 1) e abrir a conta da plataforma | Antes de M3 |
| Sistema da loja piloto | Descobrir qual sistema a loja usa e conseguir documentação técnica, contato do fabricante e um ambiente/base de teste (Jonatan) | Antes da segunda metade de M2 |
| Loja piloto | Escolher a casa de ração/pet shop (decisão 15), de preferência com um sistema integrável e entregadores próprios; combinar o teste com o dono | Antes de M8, mas quanto antes melhor para usar dados reais em M2 |
| Taxa de entrega | Decidido: no MVP a taxa é da loja, que define forma e valor. A tabela de frete por distância (decisão 3) só entra com a logística da Jotta | Não bloqueia o MVP |
| Margem de segurança e sincronização | Definir frequência, limite de estoque velho e margem padrão (decisões 17 e 18) | Durante M2 (com valores provisórios no teste) |
| Recompra | Só lembrete ou cobrança automática, e com quantos dias de antecedência (decisão 24) | Antes de M7 |
| Regras do chat | Quando a IA passa para humano, tempo de espera, o que fazer se ninguém responder (decisões novas 1 a 3 do documento de mudança) | Antes de M6 (usamos as propostas até lá) |
| Canal dos entregadores | Decidido em 01/12/2026: a loja chama os entregadores do jeito de hoje; sem push de corrida no MVP | — |
| Procedimento sem código de entrega | Confirmar a regra "loja confirma com justificativa" (decisão 10) | Antes de M5 |
| Textos legais | Termos de uso, política de privacidade (decisão 12), com advogado | Antes de M8 |
| CNPJ da Jotta | Abrir o CNPJ da Jotta (decidido em 01/12/2026), que será o titular da conta da Jotta no Asaas e recebe a taxa de conveniência. Confirmar com o contador o tipo de empresa | Antes de M8 (gateway em produção); o desenvolvimento usa o sandbox do Asaas |
| Nome e domínio | Nome final e domínio (decisão 13) | Antes de M8 (o teste usa o domínio do Vercel) |
| Cobrança da loja piloto | Como a loja piloto paga durante o teste (fora do sistema, gratuito etc.); valores continuam em aberto (decisões 6 e 19) | Antes de M8 |
| Jotta Atende | Dizer se os conectores do Jotta Atende (planejado pelo Jonatan) e os do Delivery devem ser o mesmo código | Antes de M2, para não fazer duas vezes |

### Decisões da seção 15 que podem esperar o MVP
Comissão e retenção (7, 8), inadimplência (9), taxa por pedido (11), dinheiro na entrega (14), loja com dois segmentos (20), farmácia (21, 22), bebidas (23), mercado (27, 28), padaria (29), raio e tempo de aceite da rede (4, 5), frete retido até o código (2), tabela de frete por segmento (26).

## 8. Riscos

| Risco | Impacto | Como reduzir |
|---|---|---|
| **Push no iPhone**: só funciona se o cliente **adicionar o site à tela de início** (iOS 16.4 ou mais novo). A maioria dos clientes não vai fazer isso | Cliente de iPhone fica sem aviso | A página do pedido é a fonte principal; pedir push só com explicação; avaliar depois um único aviso pago (SMS/WhatsApp) só para o código de entrega |
| **Push no entregador** pode atrasar ou não chegar (celular em economia de bateria, app fechado) | Corrida demora a ser aceita | Pedir ao entregador para instalar o PWA; a loja vê se ninguém aceitou e liga para ele; som e alerta no painel |
| **Sistema da loja sem API** ou com acesso difícil | Atraso em M2 ou conector só por planilha | Investigar no M0; ter o nível arquivo e o manual como plano B; se nada servir, os sócios buscam outra saída |
| **Estoque desatualizado** (vendeu no balcão e ainda aparece no site) | Cancelamentos e cliente insatisfeito | Margem de segurança, revalidação no checkout, alerta de estoque velho, "falta produto" rápido |
| **Gateway** não deixar o dinheiro cair direto na loja de forma simples, ou exigir que a loja abra conta própria | Atrito na implantação | Critério principal da investigação; testar a abertura de conta com a loja piloto |
| **Plano gratuito do Vercel (Hobby) não permite uso comercial**, e o projeto gratuito do Supabase é pausado após dias sem uso e tem limites de banco | Piloto real fora dos termos ou fora do ar | Usar os planos gratuitos no desenvolvimento e prever planos pagos antes do piloto real (valores a levantar pelos sócios) |
| **Custo da IA** subir com abuso do chat | Custo variável por loja | Limite por conversa e por loja, modelo leve, respostas só com dados da loja, monitoramento no admin |
| **IA responder errado** (preço, prazo, promessa) | Problema com cliente | IA só lê dados do sistema, não promete nada fora deles, passa para humano em reclamação/estorno |
| **Loja piloto não responder o chat** | Cliente sem atendimento | Fallback para o WhatsApp da loja depois do tempo de espera (proposta) |
| **Escopo crescer** (rede, vendedores, outros segmentos entrando cedo) | MVP atrasa | Seção 4 como lista do que fica fora; qualquer item novo passa pelos dois sócios |
| **Segurança** em pagamento, webhooks, RLS e credenciais do ERP | Prejuízo e vazamento de dados | Revisão por desenvolvedor experiente antes do piloto (seção 16 da v2) |
| **Divergência com o Jotta Atende** (outro público, outra stack proposta) | Trabalho duplicado | Alinhar com o Jonatan os conectores e o que é compartilhado |

## 9. Estimativa de esforço (qualitativa)

Tamanhos relativos: **P** = pequeno, **M** = médio, **G** = grande, **GG** = o maior bloco.

| Marco | Tamanho | Observação |
|---|---|---|
| M0 Preparação | P (dev) | O tempo depende mais das respostas dos sócios, do sistema da loja piloto e do gateway do que de código |
| M1 Fundação | M | RLS e papéis bem feitos poupam retrabalho |
| M2 Catálogo e integração | G | Maior incerteza do plano; depende do sistema da loja piloto |
| M3 Vitrine e checkout | G | Pagamento e webhooks exigem cuidado |
| M4 Painel, devolução e push | M | |
| M5 Entregador próprio | — | Adiado, fora do MVP |
| M6 Chat IA + humano | M | |
| M7 Ração/pet e acabamento | P a M | Inclui revisão de segurança |
| M8 Piloto | M (calendário) | Pouco código, muito acompanhamento |

**Ordem de grandeza (muito aproximada):** para uma pessoa desenvolvendo em tempo integral com apoio do Claude Code, algo como **3 meses** até o piloto, se o sistema da loja e o gateway não travarem. A margem de erro é grande e o maior fator é a integração com o sistema da loja piloto. Comparado com a Fase 1 da v2, o MVP ficou menor porque saíram a rede de entregadores, o split do frete e os templates de WhatsApp.

## 10. Próximos passos

1. GG e Jonatan revisam este plano e respondem os itens da seção 7 que bloqueiam o começo: repositório, contas de Supabase/Vercel, loja piloto e contato técnico do sistema que ela usa.
2. Em paralelo: fazer as duas investigações do M0 (gateway e sistema da loja piloto) e entregar cada uma como recomendação para os sócios decidirem.
3. Assim que houver repositório: começar o M1.
