// Quem está logado e quais papéis tem.
import type { SupabaseClient } from "@supabase/supabase-js";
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
