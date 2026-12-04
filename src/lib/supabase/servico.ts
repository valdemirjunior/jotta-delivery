// Cliente com a chave secreta: passa por cima das regras de acesso (RLS).
// Use SÓ no servidor, e SÓ depois de conferir quem está pedindo.
import { createClient } from "@supabase/supabase-js";
import { chaveSecreta, urlSupabase } from "./env";
import type { Database } from "./tipos-banco";

export function criarClienteServico(url = urlSupabase(), chave = chaveSecreta()) {
  return createClient<Database>(url, chave, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

export type ClienteServico = ReturnType<typeof criarClienteServico>;
