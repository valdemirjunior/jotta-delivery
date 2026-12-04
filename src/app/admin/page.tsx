// Admin mínimo da Jotta (tarefa #5): ver as lojas e criar uma loja nova.
// Só funciona para quem tem papel admin; a API devolve 401/403 para os outros.
import type { Metadata } from "next";
import { PainelAdmin } from "./painel-admin";

export const metadata: Metadata = {
  title: "Admin",
};

export default function PaginaAdmin() {
  return <PainelAdmin />;
}
