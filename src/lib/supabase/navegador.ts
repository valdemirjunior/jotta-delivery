// Cliente do Supabase para componentes de tela ("use client").
// Respeita as regras de acesso (RLS) de quem está logado.
import { createBrowserClient } from "@supabase/ssr";
import type { Database } from "./tipos-banco";

export function criarClienteNavegador() {
  return createBrowserClient<Database>(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY!,
  );
}
