# Jotta Delivery — regras para o Claude Code

Este arquivo é lido pelo Claude Code toda vez que alguém abre o projeto. Vale para os dois sócios, GG e Jonatan.

## O projeto

Sistema de delivery para lojas de bairro (o piloto é uma pet shop). O cliente pede pela **vitrine** da loja, paga por Pix ou cartão, e o pedido chega no **painel da loja**. Produtos, preços e estoque vêm do **sistema da loja** (qualquer um que permita integração; senão planilha ou cadastro manual). A Jotta ganha uma **taxa de conveniência** por pedido.

## Leia antes de mexer

Nesta ordem. Quando dois documentos divergirem sobre o MVP, vale o primeiro da lista:

1. `docs/PLANO-DESENVOLVIMENTO-MVP.md` — o que entra no MVP, as decisões e as etapas (M0 a M8).
2. `docs/CONTRATO-DADOS.md` — nomes e formatos de loja, produto, pedido, pagamento, cupom e chat. **Não invente campos nem etapas fora dele**; se precisar de um novo, proponha a mudança no contrato por pull request.
3. `docs/DIVISAO-TRABALHO.md` — quem faz o quê.
4. `docs/ESPECIFICACAO-v2.md` — visão completa, incluindo fases futuras.

Protótipo das telas (referência visual e de comportamento): https://claude.ai/artifact/EFjfAFg8xCtsVqqrNnBX9X

## Quem faz o quê

- **GG — telas (frontend):** vitrine, sacola, pagamento, acompanhamento, chat do cliente e painel da loja.
- **Jonatan — parte de trás (backend):** banco, segurança (RLS), conectores dos sistemas das lojas, pagamento, push e a IA do chat.
- Quando uma funcionalidade tem os dois lados, as telas são do GG e as regras, o banco e as APIs são do Jonatan.
- O GG está aprendendo a programar. Com ele: **explique em português simples**, um passo de cada vez, diga o que vai mudar antes de mudar e como testar no navegador depois.

## Tecnologia

- **Next.js** (PWA, celular primeiro e funcionando bem no computador), **Supabase** (Postgres + PostGIS, Auth, Realtime, Storage) e **Vercel**.
- Integrações sempre atrás de interfaces trocáveis, com uma versão falsa para desenvolvimento: `InventoryConnector`, `PaymentProvider`, `NotificationProvider`, `ChatProvider` (contrato de dados, seção 9).
- Enquanto a parte de trás não existir, as telas usam os **dados de teste** do contrato (seção 10): a loja Pet Shop Amigo Fiel.

## Regras de dados

- Dinheiro sempre em **centavos** (inteiro), campos terminados em `_cents`.
- Datas com fuso (`timestamptz`), mostradas no horário de Brasília.
- Toda tabela de loja tem `store_id` e acesso limitado pela loja (RLS).
- O **código de entrega** nunca é guardado em texto puro e nunca vai na mensagem para o entregador.

## Visual (igual ao protótipo)

- Cores: laranja `#FF5A1F` (ação principal), grafite `#1A1D23` (topo, texto), creme `#F6F2EA` (fundo), branco `#FFFFFF` (cards). Verde `#1E8E5A` para "ligado/aberto"; vermelho `#B4400F` para avisos.
- Fontes: **Outfit** (títulos, números grandes) e **Inter** (texto).
- Botões e áreas de toque com pelo menos **44 px**. Cards com cantos arredondados (14–16 px).
- Na vitrine, o destaque é o **nome da loja**, com "por jotta." pequeno.
- Elementos de verdade: `<button>`, `<a href>`, `<input>` com `<label>`; ícones sem texto com `aria-label`.

## Segurança (nunca quebrar)

- Nenhuma chave, senha ou token no código ou no repositório: use variáveis de ambiente (`.env.local`, fora do git).
- Dados do cartão só no **campo seguro do gateway** (tokenização); nunca passam pelo nosso servidor.
- A taxa de conveniência chega **inteira** para a Jotta no split; taxas do cartão saem da parte da loja ou do cliente, nunca da Jotta.
- A IA do chat só responde com dados da loja; não dá desconto, não muda pedido, não indica remédio e não mostra dados de outro cliente.
- O cadastro de clientes de uma loja só é usado para conferir se a pessoa é cliente (sim/não), nunca exibido.

## Como trabalhar no repositório

- **Nunca** trabalhar direto na `main`. Uma branch por tarefa, com o número da tarefa no nome: `m3-vitrine-9`, `m2-conector-8`.
- Pull requests pequenos e frequentes; o outro sócio revisa antes de juntar.
- Mensagens de commit em português, curtas, no formato `tipo: o que mudou` (`feat:`, `fix:`, `docs:`).
- Antes de abrir o pull request: rodar o projeto, testar a tela no navegador (celular e computador) e conferir que nada quebrou.
- Mudança em regra de negócio ou no contrato de dados: só com os dois sócios de acordo.
