// POST /api/auth/sair → apaga o login do cookie.
import { NextResponse } from "next/server";
import { criarClienteServidor } from "@/lib/supabase/servidor";

export async function POST() {
  const supabase = await criarClienteServidor();
  await supabase.auth.signOut();
  return NextResponse.json({ ok: true });
}
