# API do backend

Rotas do Next.js em `src/app/api/`. Todas respondem JSON. Erros vêm como `{ "erro": "mensagem" }` (e `campos` quando é validação), com o código HTTP certo.

O login fica num **cookie**: depois de `POST /api/auth/entrar`, as outras chamadas do mesmo navegador já vão logadas (use `fetch` normal; o cookie vai sozinho).

## Login (M1)

| Rota | Corpo | Resposta |
|---|---|---|
| `POST /api/auth/entrar` | `{ "email", "senha" }` | 200 com o mesmo de `/api/eu`; 401 "E-mail ou senha errados" |
| `POST /api/auth/sair` | — | `{ "ok": true }` |
| `GET /api/eu` | — | `{ id, email, nome, papeis: [{ papel, store_id }], eh_admin }`; 401 sem login |

`papel` é `admin`, `dono` ou `equipe`. O painel usa `papeis` para saber de qual loja a pessoa é (`store_id`).

## Admin da Jotta (M1)

Só para quem tem papel `admin`: 401 sem login, 403 para os outros.

| Rota | Corpo | Resposta |
|---|---|---|
| `GET /api/admin/lojas` | — | `{ lojas: [{ id, slug, nome_fantasia, segment, status, delivery_aberto, criado_em }] }` |
| `POST /api/admin/lojas` | `{ slug, nome_fantasia, dono_email, dono_nome?, whatsapp?, segment? }` | 201 `{ loja, dono: { id, email, convidado, link_convite } }`; 400 dados inválidos; 409 slug já usado |

Ao criar a loja:

- a configuração da loja (`store_settings`) nasce com os valores padrão;
- se o dono **ainda não tem conta**, a resposta traz `link_convite`: o link para ele criar a senha. **Não vai e-mail.** O admin manda o link pelo WhatsApp. A tela deve mostrar o link com um botão "Copiar" e "Mandar no WhatsApp", e não guardar o link em lugar nenhum;
- se o dono **já tem conta** (dono de duas lojas), `convidado` é `false` e `link_convite` é `null`: ele já entra e vê a loja nova.

Exemplo:

```js
const r = await fetch("/api/admin/lojas", {
  method: "POST",
  headers: { "content-type": "application/json" },
  body: JSON.stringify({
    slug: "racao-do-ze",
    nome_fantasia: "Ração do Zé",
    dono_email: "ze@exemplo.com",
    dono_nome: "Zé",
  }),
});
const dados = await r.json(); // dados.dono.link_convite
```

## Leitura direta do banco

Para ler loja, configuração, categorias e produtos (vitrine e painel), as telas podem usar o cliente do Supabase direto, que já respeita as regras de acesso:

- em componente de servidor: `criarClienteServidor()` de `@/lib/supabase/servidor`;
- em componente `"use client"`: `criarClienteNavegador()` de `@/lib/supabase/navegador`.

`@/lib/supabase/servico` usa a chave secreta e **nunca** pode ser importado em tela.
