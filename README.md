# Jotta Delivery

Plataforma de **delivery para o comércio local**: casa de ração/pet shop, depósito de bebidas, padaria, mercado de bairro e farmácia.

## Meta do produto

> Um cardápio online para qualquer comércio local, independente do segmento: o cliente pede e paga pela vitrine da loja, o pedido chega no painel da loja, e o sistema fica pronto para receber a rede de entregadores da Jotta.

## O que é

- **Exclusivamente delivery.** Não é sistema de gestão de loja: estoque, caixa, fiscal e financeiro continuam no sistema que a loja já usa.
- **Integrado ao ERP/PDV da loja.** O catálogo, os preços e o estoque vêm do sistema da loja, em três níveis: API, arquivo exportado ou cadastro manual mínimo. Os pedidos voltam para lá para baixa de estoque e nota.
- **Um sistema só, com perfil de segmento.** O núcleo (vitrine, checkout, pagamento, entregadores, integração) é o mesmo para todos. O perfil escolhido pela loja liga regras e telas próprias do segmento (por exemplo, receita na farmácia, pesagem no mercado, lembrete de recompra na ração).
- **Atendimento:** o cliente fala no WhatsApp da loja e recebe o link da vitrine. No site, um chat com IA atende primeiro e passa para um humano da loja quando precisa. Os avisos do pedido vão por push.

## Piloto

O MVP será validado com **uma casa de ração/pet shop**, com entregadores próprios da loja. Detalhes em [docs/PLANO-DESENVOLVIMENTO-MVP.md](docs/PLANO-DESENVOLVIMENTO-MVP.md).

## Stack

Next.js 16 (App Router, PWA, TypeScript, Tailwind CSS), Supabase (Postgres + PostGIS, Auth, Realtime, Storage) e Vercel.

## Como rodar no seu computador

Precisa do Node.js 20.9 ou mais novo (recomendado: 22).

```bash
npm install        # só na primeira vez ou quando o package.json mudar
npm run dev        # abre em http://localhost:3000
```

Antes de abrir um pull request:

```bash
npm run check      # lint + verificação de tipos
npm run build      # confere se o app compila
```

O GitHub roda as mesmas verificações em cada pull request (`.github/workflows/verificacao.yml`).

### Banco local (Supabase)

Precisa do Docker rodando.

```bash
npm run db:start   # sobe o banco local; no fim mostra a URL e as chaves para o .env.local
npm run db:reset   # apaga o banco local e aplica as migrações (e os dados de teste) do zero
npm run db:test    # testes das regras de acesso (RLS)
npm test           # testes da API (precisa do banco local ligado)
npm run db:types   # atualiza os tipos do banco em src/lib/supabase/tipos-banco.ts
npm run db:stop    # desliga
```

Copie `.env.example` para `.env.local` e preencha com os valores do `db:start`. Migrações ficam em `supabase/migrations/` e os testes em `supabase/tests/database/`.

**Dados de teste:** o `db:reset` carrega a loja **Pet Shop Amigo Fiel** (`supabase/seed.sql`), com 11 categorias e 27 produtos do protótipo. Vitrine de teste: slug `amigofiel`. Logins (senha `jotta-teste-123`): `admin@jotta.local`, `dono@amigofiel.local` e `equipe@amigofiel.local`. As fotos de exemplo ficam em `public/dados-teste/produtos/`.

Na vitrine (visitante sem login), a tabela `stores` não libera a coluna `payment_account_id`. Por isso, peça as colunas pelo nome, por exemplo `select('id, slug, nome_fantasia, whatsapp, logo_url, delivery_aberto')`, e não `select('*')`.


### Banco no Supabase (projeto de teste)

O projeto de teste na nuvem é o `dhcpervfvbjldvdszjnl`. A cada merge na `main` que mexa em `supabase/migrations/`, o GitHub aplica as migrações novas lá (`.github/workflows/banco-deploy.yml`), desde que os segredos `SUPABASE_ACCESS_TOKEN` e `SUPABASE_DB_PASSWORD` estejam cadastrados no repositório (Settings › Secrets and variables › Actions). Os dados de teste não vão para a nuvem.

Para aplicar à mão, do seu computador: `npx supabase login` e depois `npm run db:push:teste` (pede a senha do banco).

## Documentação

| Documento | Conteúdo |
|---|---|
| [docs/ESPECIFICACAO-v2.md](docs/ESPECIFICACAO-v2.md) | Especificação do produto (v2, multissegmento). A seção 15 lista as decisões em aberto. |
| [docs/MUDANCA-ATENDIMENTO-SITE.md](docs/MUDANCA-ATENDIMENTO-SITE.md) | Saída do atendimento automatizado do WhatsApp para chat no site + push. |
| [docs/PLANO-DESENVOLVIMENTO-MVP.md](docs/PLANO-DESENVOLVIMENTO-MVP.md) | Plano do MVP, marcos M0 a M8. |
| [docs/DIVISAO-TRABALHO.md](docs/DIVISAO-TRABALHO.md) | Quem faz o quê entre GG e Jonatan em cada marco (proposta). |
| [docs/API.md](docs/API.md) | Rotas da API do backend (login, admin) e como as telas leem o banco. |
| [docs/CONTRATO-DADOS.md](docs/CONTRATO-DADOS.md) | Formato de loja, produto, pedido, pagamento, cupom e chat que liga as telas e a parte de trás (rascunho, tarefa #4). |

## Como colaborar

O repositório é compartilhado entre GG e Jonatan, e cada um trabalha em uma etapa do plano (M0 a M8).

- A branch `main` guarda a versão que está valendo.
- Cada etapa ganha a sua branch, com o código da etapa no nome. Exemplos: `m1-fundacao`, `m2-catalogo`.
- Quando a etapa (ou um pedaço dela) estiver pronta, abra um pull request para a `main` e peça para o outro revisar.
- Antes de abrir o pull request, traga as novidades da `main` para a sua branch para resolver conflitos cedo.
- Mudanças na especificação ou no plano entram em `docs/` pelo mesmo caminho, via pull request.

## Status

M1 (Fundação) em andamento: projeto base do app e núcleo do banco (lojas, configurações, papéis e RLS), catálogo e dados de teste. Login e API do admin para criar loja prontos (ver docs/API.md).
