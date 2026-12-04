// Lê as variáveis do Supabase (ver .env.example). Falha cedo, com mensagem clara.

function obrigatoria(nome: string, valor: string | undefined): string {
  if (!valor) {
    throw new Error(`Variável de ambiente ${nome} não definida. Veja o .env.example.`);
  }
  return valor;
}

export function urlSupabase(): string {
  return obrigatoria("NEXT_PUBLIC_SUPABASE_URL", process.env.NEXT_PUBLIC_SUPABASE_URL);
}

export function chavePublica(): string {
  return obrigatoria(
    "NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY",
    process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY,
  );
}

/** Só no servidor. Nunca importar em componente de tela. */
export function chaveSecreta(): string {
  return obrigatoria("SUPABASE_SECRET_KEY", process.env.SUPABASE_SECRET_KEY);
}
