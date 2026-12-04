// API do admin da Jotta: listar e criar lojas.
//   GET  /api/admin/lojas  → { lojas: [...] }
//   POST /api/admin/lojas  { slug, nome_fantasia, dono_email, dono_nome?, whatsapp?, segment? }
//                          → 201 { loja, dono: { id, email, convidado, link_convite } }
// Só para quem tem papel admin. Se o dono ainda não tem conta, link_convite é o
// link para ele criar a senha: o admin manda pelo WhatsApp. Não vai e-mail.
import { NextResponse } from "next/server";
import { ErroLoja, criarLoja, listarLojas, novaLojaSchema } from "@/lib/admin/lojas";
import { obterUsuario } from "@/lib/auth/sessao";
import { criarClienteServidor } from "@/lib/supabase/servidor";
import { criarClienteServico } from "@/lib/supabase/servico";

async function exigirAdmin() {
  const usuario = await obterUsuario(await criarClienteServidor());
  if (!usuario) return NextResponse.json({ erro: "Faça login" }, { status: 401 });
  if (!usuario.eh_admin) return NextResponse.json({ erro: "Só para o admin da Jotta" }, { status: 403 });
  return null;
}

function responderErro(e: unknown) {
  if (e instanceof ErroLoja) return NextResponse.json({ erro: e.message }, { status: e.status });
  console.error(e);
  return NextResponse.json({ erro: "Erro inesperado" }, { status: 500 });
}

export async function GET() {
  const negado = await exigirAdmin();
  if (negado) return negado;
  try {
    return NextResponse.json({ lojas: await listarLojas(criarClienteServico()) });
  } catch (e) {
    return responderErro(e);
  }
}

export async function POST(request: Request) {
  const negado = await exigirAdmin();
  if (negado) return negado;

  const corpo = await request.json().catch(() => null);
  const dados = novaLojaSchema.safeParse(corpo);
  if (!dados.success) {
    return NextResponse.json(
      { erro: "Dados inválidos", campos: dados.error.flatten().fieldErrors },
      { status: 400 },
    );
  }

  try {
    const resultado = await criarLoja(criarClienteServico(), dados.data, {
      urlRetornoConvite: new URL("/", request.url).toString(),
    });
    return NextResponse.json(resultado, { status: 201 });
  } catch (e) {
    return responderErro(e);
  }
}
