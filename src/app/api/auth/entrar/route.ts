// POST /api/auth/entrar { email, senha } → grava o login no cookie e devolve
// o mesmo que /api/eu. A tela de login (GG) só precisa chamar esta rota.
import { NextResponse } from "next/server";
import { z } from "@/lib/validacao";
import { obterUsuario } from "@/lib/auth/sessao";
import { criarClienteServidor } from "@/lib/supabase/servidor";

const schema = z.object({ email: z.string().trim().toLowerCase().pipe(z.email()), senha: z.string().min(1) });

export async function POST(request: Request) {
  const dados = schema.safeParse(await request.json().catch(() => null));
  if (!dados.success) {
    return NextResponse.json({ erro: "Informe e-mail e senha" }, { status: 400 });
  }

  const supabase = await criarClienteServidor();
  const { error } = await supabase.auth.signInWithPassword({
    email: dados.data.email,
    password: dados.data.senha,
  });
  if (error) {
    return NextResponse.json({ erro: "E-mail ou senha errados" }, { status: 401 });
  }

  return NextResponse.json(await obterUsuario(supabase));
}
