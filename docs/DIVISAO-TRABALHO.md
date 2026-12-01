# Divisão do trabalho: GG e Jonatan

**Data:** 01/12/2026
**Base:** [PLANO-DESENVOLVIMENTO-MVP.md](PLANO-DESENVOLVIMENTO-MVP.md) (marcos M0 a M8)
**Situação:** proposta. GG e Jonatan revisam juntos e ajustam antes de começar o M1.

---

## 1. A ideia

GG e Jonatan são sócios em partes iguais do projeto. A divisão abaixo não é de propriedade: só diz quem é o responsável por desenvolver cada parte. Cada um fica com um lado do sistema: **GG no frontend, Jonatan no backend**. Quando uma funcionalidade tem os dois lados (por exemplo, cupons), as telas ficam com o GG e as regras, o banco e as APIs ficam com o Jonatan.

- **GG: idealizador, e o que as pessoas veem e usam.** Traz a visão do produto e cuida da vitrine, do checkout, do painel da loja, da tela do entregador, do chat e do piloto na loja.
- **Jonatan: o que fica por trás.** Banco de dados, segurança, integração com o sistema de cada loja, pagamento, push e revisão de segurança.

Os dois lados se encaixam por um **contrato de dados** (seção 3). Combinado o contrato, cada um trabalha na sua parte sem esperar o outro, usando dados de teste quando a parte do outro ainda não estiver pronta.

Os dois usam o Claude Code apontado para este repositório. As regras de branch e pull request estão no [README](../README.md#como-colaborar).

## 2. Quem faz o quê

| Marco | GG | Jonatan |
|---|---|---|
| **M0 Preparação** | Decisões (gateway, primeiro conector, loja piloto) e contas (Supabase, Vercel) | Investigação técnica do sistema que a loja piloto usa (API, exportação, ambiente de teste) e comparação dos gateways |
| **Contrato de dados** | **Os dois juntos, antes do M1** (seção 3) | |
| **M1 Fundação** | Admin mínimo: tela para criar loja | Projeto base, deploy, banco, migrações, login, papéis, RLS, segmentos |
| **M2 Catálogo e integração** | Cadastro manual de produtos, tela de Produtos (foto, esconder) e tela de integração no painel | `InventoryConnector`: conector do sistema da loja piloto (API) ou planilha, sincronização, margem de segurança, log; botão "Atualizar" (estoque e produtos novos); busca de foto por código de barras |
| **M3 Vitrine e checkout** | Vitrine, menu de categorias, busca, sacola (cupom, taxa de conveniência, parcelamento), endereço, taxa de entrega da loja, página do pedido, histórico no navegador | `PaymentProvider`: Pix, cartão, webhook, estorno, **split da taxa de conveniência**; revalidação de estoque e cálculo do total no servidor; regras de cupom (incluindo "só clientes cadastrados"); registro da taxa de conveniência |
| **M4 Painel e push** | Painel de pedidos em tempo real, impressão, fluxo "falta produto"; telas de cupons (com arte para as redes), relatórios e configurações | Devolução do pedido ao sistema da loja, `NotificationProvider` (push); fechamento do pedido pago na loja e confirmação do cliente em 24 h; dados dos relatórios e extrato das taxas de conveniência |
| **M5 Entregador** | Tela PWA do entregador, aceite, código de entrega | Regra "primeiro que aceitar leva" no banco, tentativas limitadas do código |
| **M6 Chat IA** | Janela de chat, tela de atendimento no painel | `ChatProvider`: IA com dados da loja e suas ferramentas (buscar produto, ver pedido, chamar atendente), limites de custo, registro das conversas |
| **M7 Ração/pet e acabamento** | Repetir pedido, lembrete de recompra, bloqueio de remédio, textos legais | Revisão de segurança (pagamento, webhooks, RLS, credenciais), monitoramento de erros |
| **M8 Piloto** | Implantação na loja, saudação do WhatsApp Business, treino da equipe | Gateway em produção, conexão com o sistema da loja, acompanhar erros |

### Por que essa divisão

- **Integração com o Jonatan:** o Jotta não depende de um sistema específico. Ele se conecta ao sistema de cada loja quando há API; quando não há, usa a planilha exportada ou o cadastro manual, e se nada disso servir os sócios buscam outra saída. Um conector por sistema, todos seguindo a mesma interface (`InventoryConnector`). Se o Jotta Atende também precisar de conectores, o código pode ser o mesmo, como pede a seção 7 do plano.
- **Segurança e pagamento num lado só:** RLS, webhooks e credenciais ficam com quem cuida da base, para não haver dois jeitos de fazer a mesma coisa.
- **GG perto da loja:** as telas são o que o GG mostra na venda e no piloto, e ele recebe o retorno do lojista primeiro.

## 3. Contrato de dados (fazer juntos antes do M1)

É o "formato padrão" que os dois lados usam. Depois de combinado, fica registrado em `docs/` e só muda por pull request revisado pelos dois.

| Item | O que definir |
|---|---|
| **Produto** | Identificador na loja, nome, preço, estoque, disponível/esgotado, categoria, foto, atributos do segmento |
| **Pedido** | Itens, valores, frete, endereço, forma de pagamento, status (seção 6.4 da v2) |
| **Pagamento** | Status (pendente, pago, estornado), identificador no gateway, valor do estorno |
| **Interfaces** | O que `InventoryConnector`, `PaymentProvider`, `NotificationProvider` e `ChatProvider` recebem e devolvem |
| **Dados de teste** | Uma loja ração/pet de exemplo com produtos, para o GG construir as telas antes do conector real |

## 4. Como trabalhar no dia a dia

- **Uma branch por marco e por responsável.** Exemplos: `m2-catalogo-painel` (GG) e `m2-catalogo-conector` (Jonatan).
- **Pull request pequeno e frequente.** O outro revisa antes de entrar na `main`.
- **Lista de tarefas no GitHub (Issues).** Uma tarefa por item da tabela da seção 2, com a etiqueta do responsável (`GG`, `Jonatan` ou `Juntos`) e a etapa como milestone.
- **Encontro curto por semana** para juntar as partes e testar o fluxo inteiro no ambiente de teste.
- **Regras de negócio são decididas pelos dois.** O GG, como idealizador, traz a proposta, e as decisões em aberto continuam na seção 15 da v2.
- **Dúvida técnica sobre o sistema de uma loja vai para o Jonatan.**

## 5. Para decidir juntos

1. Se a divisão da seção 2 está boa ou se alguma parte troca de responsável.
2. O dia e o horário do encontro semanal.
3. Se os conectores do Jotta Atende e os do Delivery serão o mesmo código (seção 7 do plano).
