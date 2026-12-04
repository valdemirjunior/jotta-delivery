// Tela de entrar (login) para o admin da Jotta e, depois, para o lojista.
// A parte que reage ao clique fica em formulario-entrar.tsx ("use client").
import type { Metadata } from "next";
import { FormularioEntrar } from "./formulario-entrar";

export const metadata: Metadata = {
  title: "Entrar",
};

export default function PaginaEntrar() {
  return (
    <main className="flex flex-1 flex-col items-center justify-center p-6">
      <div className="w-full max-w-sm">
        <h1 className="mb-1 text-center font-titulo text-4xl font-bold">
          jotta<span className="text-laranja">.</span>
        </h1>
        <p className="mb-6 text-center text-base">Entre para gerenciar sua loja.</p>
        <FormularioEntrar />
      </div>
    </main>
  );
}
