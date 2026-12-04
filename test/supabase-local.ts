// Antes dos testes: pega a URL e as chaves do Supabase local (npm run db:start).
import { execSync } from "node:child_process";

export default function setup() {
  const saida = execSync("npx supabase status -o json", { encoding: "utf8" });
  const inicio = saida.indexOf("{");
  const status = JSON.parse(saida.slice(inicio));
  process.env.NEXT_PUBLIC_SUPABASE_URL = status.API_URL;
  process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY = status.PUBLISHABLE_KEY;
  process.env.SUPABASE_SECRET_KEY = status.SECRET_KEY;
}
