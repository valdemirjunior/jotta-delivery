# Jotta Delivery

Plataforma de **delivery para o comércio local**: casa de ração/pet shop, depósito de bebidas, padaria, mercado de bairro e farmácia.

## O que é

- **Exclusivamente delivery.** Não é sistema de gestão de loja: estoque, caixa, fiscal e financeiro continuam no sistema que a loja já usa.
- **Integrado ao ERP/PDV da loja.** O catálogo, os preços e o estoque vêm do sistema da loja, em três níveis: API, arquivo exportado ou cadastro manual mínimo. Os pedidos voltam para lá para baixa de estoque e nota.
- **Um sistema só, com perfil de segmento.** O núcleo (vitrine, checkout, pagamento, entregadores, integração) é o mesmo para todos. O perfil escolhido pela loja liga regras e telas próprias do segmento (por exemplo, receita na farmácia, pesagem no mercado, lembrete de recompra na ração).
- **Atendimento:** o cliente fala no WhatsApp da loja e recebe o link da vitrine. No site, um chat com IA atende primeiro e passa para um humano da loja quando precisa. Os avisos do pedido vão por push.

## Piloto

O MVP será validado com **uma casa de ração/pet shop**, com entregadores próprios da loja. Detalhes em [docs/PLANO-DESENVOLVIMENTO-MVP.md](docs/PLANO-DESENVOLVIMENTO-MVP.md).

## Stack prevista

Next.js (PWA), Supabase (Postgres + PostGIS, Auth, Realtime, Storage) e Vercel.

## Documentação

| Documento | Conteúdo |
|---|---|
| [docs/ESPECIFICACAO-v2.md](docs/ESPECIFICACAO-v2.md) | Especificação do produto (v2, multissegmento). A seção 15 lista as decisões em aberto. |
| [docs/MUDANCA-ATENDIMENTO-SITE.md](docs/MUDANCA-ATENDIMENTO-SITE.md) | Saída do atendimento automatizado do WhatsApp para chat no site + push. |
| [docs/PLANO-DESENVOLVIMENTO-MVP.md](docs/PLANO-DESENVOLVIMENTO-MVP.md) | Plano do MVP, marcos M0 a M8. |

## Status

Repositório inicial, só com documentação. O código do app começa na etapa M1 do plano.
