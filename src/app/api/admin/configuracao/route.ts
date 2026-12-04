// Configuração global da Jotta (tabela settings). Só para o admin.
//   GET   /api/admin/configuracao                              → { taxa_conveniencia_cents, atualizado_em }
//   PATCH /api/admin/configuracao { taxa_conveniencia_cents }  → o mesmo, já atualizado
// A taxa vale para pedidos novos: cada pedido guarda a taxa do momento em que foi feito.
import { NextResponse } from "next/server";
import { exigirAdmin } from "@/lib/auth/sessao";
import { criarClienteServidor } from "@/lib/supabase/servidor";
import { z } from "@/lib/validacao";

const schema = z.object({
  // Até R$ 50,00, para evitar erro de digitação (ex.: 19900 em vez de 199).
  taxa_conveniencia_cents: z.number().int().min(0).max(5000),
});

export async function GET() {
  const negado = await exigirAdmin();
  if (negado) return negado;

  const supabase = await criarClienteServidor();
  const { data, error } = await supabase
    .from("settings")
    .select("taxa_conveniencia_cents, atualizado_em")
    .single();
  if (error) return NextResponse.json({ erro: error.message }, { status: 500 });
  return NextResponse.json(data);
}

export async function PATCH(request: Request) {
  const negado = await exigirAdmin();
  if (negado) return negado;

  const dados = schema.safeParse(await request.json().catch(() => null));
  if (!dados.success) {
    return NextResponse.json(
      { erro: "Dados inválidos", campos: dados.error.flatten().fieldErrors },
      { status: 400 },
    );
  }

  // Cliente com o login do admin: o RLS do banco também confere que é admin.
  const supabase = await criarClienteServidor();
  const { data, error } = await supabase
    .from("settings")
    .update({ taxa_conveniencia_cents: dados.data.taxa_conveniencia_cents })
    .eq("id", true)
    .select("taxa_conveniencia_cents, atualizado_em")
    .single();
  if (error) return NextResponse.json({ erro: error.message }, { status: 500 });
  return NextResponse.json(data);
}
