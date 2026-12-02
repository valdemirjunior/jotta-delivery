// Página provisória. A vitrine (/{slug}) e o painel da loja vêm nas tarefas do GG (#5, #9).
export default function Home() {
  return (
    <main className="flex flex-1 flex-col items-center justify-center gap-3 p-6 text-center">
      <h1 className="font-titulo text-4xl font-bold">
        jotta<span className="text-laranja">.</span>
      </h1>
      <p className="max-w-xs text-base">Delivery das lojas do seu bairro.</p>
    </main>
  );
}
