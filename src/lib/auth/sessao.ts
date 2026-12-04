// Quem está logado e quais papéis tem.
import type { SupabaseClient } from "@supabase/supabase-js";
import { NextResponse } from "next/server";
import { criarClienteServidor } from "@/lib/supabase/servidor";
import type { Database } from "@/lib/supabase/tipos-banco";

type Papel = Database["public"]["Enums"]["papel"];

export type Usuario = {
  id: string;
  email: string | null;
  nome: string | null;
  papeis: { papel: Papel; store_id: string | null }[];
  eh_admin: boolean;
};

export async function obterUsuario(
  supabase: SupabaseClient<Database>,
): Promise<Usuario | null> {
  const { data, error } = await supabase.auth.getClaims();
  if (error || !data?.claims?.sub) return null;
  const id = data.claims.sub;

  const [{ data: perfil }, { data: papeis }] = await Promise.all([
    supabase.from("profiles").select("nome, email").eq("id", id).maybeSingle(),
    supabase.from("user_roles").select("papel, store_id").eq("user_id", id),
  ]);

  const lista = papeis ?? [];
  return {
    id,
    email: perfil?.email ?? (data.claims.email as string | undefined) ?? null,
    nome: perfil?.nome ?? null,
    papeis: lista,
    eh_admin: lista.some((p) => p.papel === "admin"),
  };
}

/** Para rotas do admin: devolve uma resposta 401/403 se quem chama não for admin, ou null se for. */
export async function exigirAdmin(): Promise<NextResponse | null> {
  const usuario = await obterUsuario(await criarClienteServidor());
  if (!usuario) return NextResponse.json({ erro: "Faça login" }, { status: 401 });
  if (!usuario.eh_admin) {
    return NextResponse.json({ erro: "Só para o admin da Jotta" }, { status: 403 });
  }
  return null;
}
