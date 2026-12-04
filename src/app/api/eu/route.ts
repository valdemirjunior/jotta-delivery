// GET /api/eu → quem está logado e os papéis (para o painel decidir o que mostrar).
// 401 se ninguém estiver logado.
import { NextResponse } from "next/server";
import { obterUsuario } from "@/lib/auth/sessao";
import { criarClienteServidor } from "@/lib/supabase/servidor";

export async function GET() {
  const usuario = await obterUsuario(await criarClienteServidor());
  if (!usuario) return NextResponse.json({ erro: "Faça login" }, { status: 401 });
  return NextResponse.json(usuario);
}
