// Cliente do Supabase para o servidor (páginas, rotas de API, server actions).
// Usa o login do cookie e respeita as regras de acesso (RLS).
import { createServerClient } from "@supabase/ssr";
import { cookies } from "next/headers";
import { chavePublica, urlSupabase } from "./env";
import type { Database } from "./tipos-banco";

export async function criarClienteServidor() {
  const cookieStore = await cookies();

  return createServerClient<Database>(urlSupabase(), chavePublica(), {
    cookies: {
      getAll() {
        return cookieStore.getAll();
      },
      setAll(cookiesToSet) {
        try {
          for (const { name, value, options } of cookiesToSet) {
            cookieStore.set(name, value, options);
          }
        } catch {
          // Chamado de um componente de servidor, onde não dá para gravar
          // cookie. Tudo bem: o proxy renova a sessão a cada navegação.
        }
      },
    },
  });
}
